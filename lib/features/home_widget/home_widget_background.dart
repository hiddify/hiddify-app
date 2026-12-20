import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:ui' show IsolateNameServer;

import 'package:flutter/widgets.dart';
import 'package:grpc/grpc.dart';
import 'package:hiddify/core/app_info/app_info_provider.dart';
import 'package:hiddify/core/directories/directories_provider.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/model/environment.dart';
import 'package:hiddify/core/preferences/general_preferences.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/features/chain/model/chain_enum.dart';
import 'package:hiddify/features/home_widget/home_widget_sync.dart';
import 'package:hiddify/features/profile/data/profile_data_providers.dart';
import 'package:hiddify/features/profile/notifier/active_profile_notifier.dart';
import 'package:hiddify/features/settings/data/config_option_data_providers.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/hiddifycore/core_interface/core_ports.dart';
import 'package:hiddify/hiddifycore/core_interface/grpc_client_identity.dart';
import 'package:hiddify/hiddifycore/core_interface/mtls_channel_cred.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore_service.pbgrpc.dart';
import 'package:hiddify/singbox/model/singbox_config_enum.dart';
import 'package:home_widget/home_widget.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

/// The key under which bootstrap saves the app's [Environment] for [homeWidgetBackgroundCallback].
const homeWidgetEnvKey = 'env';

/// Android: the widget's extra security button, which home_widget runs in a Flutter engine without
/// UI, so the app does not open (android widget/HomeWidget.kt). While the app runs, the tap goes to
/// it ([homeWidgetAppPortName]) and the app turns the setting as its own button does. Otherwise the
/// setting is turned here, the widget redrawn at once, and a running core gets the new options
/// and reloads, as the app does when the setting changes.
@pragma('vm:entry-point')
Future<void> homeWidgetBackgroundCallback(Uri? uri) async {
  final segments = uri?.pathSegments ?? const [];
  if (uri == null || uri.host != 'widget' || segments.length != 3 || segments[0] != 'toggle' || segments[1] != 'extra') {
    return;
  }
  final turnOn = switch (segments[2]) {
    'on' => true,
    'off' => false,
    _ => null,
  };
  if (turnOn == null) return;
  WidgetsFlutterBinding.ensureInitialized();
  if (await _handToApp(uri)) return;

  final env = Environment.values.byName(
    await HomeWidget.getWidgetData<String>(homeWidgetEnvKey, defaultValue: Environment.prod.name) ??
        Environment.prod.name,
  );
  final container = ProviderContainer(overrides: [environmentProvider.overrideWithValue(env)]);
  try {
    debugPrint('widget extra=$turnOn: ${await _setExtraSecurity(container, turnOn)}');
  } catch (e) {
    debugPrint('widget extra=$turnOn failed: $e');
  } finally {
    container.dispose();
  }
}

/// Hands the tap to the app's own isolate when the app runs (home_widget_sync); false when no app
/// answers in time. An app that ended without taking its name back leaves a port nobody reads: its
/// name is dropped.
Future<bool> _handToApp(Uri uri) async {
  final app = IsolateNameServer.lookupPortByName(homeWidgetAppPortName);
  if (app == null) return false;
  final reply = ReceivePort();
  try {
    app.send([uri.toString(), reply.sendPort]);
    final taken = await reply.first.timeout(const Duration(seconds: 1), onTimeout: () => false) == true;
    if (!taken) IsolateNameServer.removePortNameMapping(homeWidgetAppPortName);
    return taken;
  } finally {
    reply.close();
  }
}

/// Turns extra security on or off and says what was done. Riverpod pauses a provider nobody
/// listens to, so each one is read through a listener, as bootstrap does.
Future<String> _setExtraSecurity(ProviderContainer container, bool turnOn) async {
  final dirs = await container.listen(appDirectoriesProvider.future, (_, _) {}).read();
  await container.listen(sharedPreferencesProvider.future, (_, _) {}).read();
  // the options and the profiles read it as a value
  await container.listen(appInfoProvider.future, (_, _) {}).read();

  final mode = container.read(ConfigOptions.extraSecurityMode);
  final consent = switch (mode) {
    ChainMode.warp => Preferences.warpConsentGiven,
    ChainMode.psiphon => Preferences.psiphonConsentGiven,
    ChainMode.profile => null,
  };
  // the widget opens the app for terms not agreed to yet (the snapshot's extraNeedsApp); this is a
  // tap from a widget drawn before the app last ran
  if (turnOn && consent != null && !container.read(consent)) return 'terms not agreed to';

  await container.read(ConfigOptions.chainStatus.notifier).update(turnOn ? ChainStatus.extraSecurity : ChainStatus.off);
  final ports = await MobileCorePorts.load(dirs.baseDir);
  final running = await _isPortOpen(ports.back);
  final t = await container.listen(translationsProvider.future, (_, _) {}).read();
  final name = ChainType.extraSecurity.present(t);
  await _redrawWidget(turnOn ? (name: name, text: '$name · ${mode.present(t)}') : null, running: running);
  if (!running) return 'saved, the next connection takes it';

  final profile = await container
      .listen(activeProfileProvider.future, (_, _) {})
      .read()
      .timeout(const Duration(seconds: 8));
  if (profile == null) return 'saved, no active profile';
  final options = container
      .read(configOptionRepositoryProvider)
      .fullOptionsOverrided(profile.profileOverride())
      .getOrElse((l) => throw StateError('options: $l'));
  final path = container.read(profilePathResolverProvider).file(profile.id).path;

  final channel = ClientChannel(
    '127.0.0.1',
    port: ports.back,
    options: ChannelOptions(credentials: await _credentials(dirs.baseDir)),
  );
  try {
    final client = CoreClient(channel);
    final changed = await client.changeHiddifySettings(
      ChangeHiddifySettingsRequest(hiddifySettingsJson: jsonEncode(options.toJson())),
    );
    if (changed.messageType != MessageType.EMPTY) {
      throw StateError('options: ${changed.messageType} ${changed.message}');
    }
    // as HiddifyCoreService.reload: a restart when the core can not reload
    final reloaded = await client.hotReload(StartRequest(configPath: path, configName: profile.name));
    if (reloaded.messageType == MessageType.EMPTY) return 'reloaded';
    await client.restart(StartRequest(configPath: path, configName: profile.name, delayStart: true));
    return 'restarted';
  } finally {
    await channel.shutdown();
  }
}

/// Redraws the widget with extra security on, under its [chain] name and text (with its mode, as
/// the app's snapshot says them), or off when null, before the core follows: the native side merges these
/// keys into its snapshot (HomeWidget.applyPatch) when home_widget asks the widget to update. The
/// app sends its whole snapshot again when it next runs.
Future<void> _redrawWidget(({String name, String text})? chain, {required bool running}) async {
  final on = chain != null;
  final patch = <String, Object?>{
    'toggles.extra': on,
    // the chain has one status: extra security on turns the unblocker off
    if (on) 'toggles.unblocker': false,
    'chain': on ? 'extra' : null,
    'chainName': chain?.name,
    'chainText': chain?.text,
    // the hop of the last connection, if any, is not this one
    'chainIp': null,
    'chainFlag': null,
    'chainState': on && running ? 'connecting' : 'off',
  };
  await HomeWidget.saveWidgetData<String>('snapshotPatch', jsonEncode(patch));
  await HomeWidget.updateWidget(qualifiedAndroidName: 'com.hiddify.hiddify.widget.HiddifyWidgetProvider');
}

/// As the app's own client (core_interface_mobile): mutual TLS when the core asks for it, with the
/// server certificate BoxService leaves beside the client identity, since this engine has no
/// method channel to ask for it.
Future<ChannelCredentials> _credentials(Directory baseDir) async {
  final identityDir = Directory('${baseDir.path}/grpc');
  if (!await identityDir.exists()) return const ChannelCredentials.insecure();
  final identity = await GrpcClientIdentity.loadOrCreate(identityDir);
  final serverCert = await File('${identityDir.path}/server.pem').readAsBytes();
  return MTLSChannelCredentials.fromPem(
    serverCertificatePem: serverCert,
    clientCertificatePem: identity.certificatePem,
    clientPrivateKeyPem: identity.privateKeyPem,
  );
}

Future<bool> _isPortOpen(int port) async {
  try {
    final socket = await Socket.connect('127.0.0.1', port, timeout: const Duration(milliseconds: 300));
    socket.destroy();
    return true;
  } catch (_) {
    return false;
  }
}
