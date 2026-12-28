// The widget's taps that run without the app, in a Flutter engine of their own in the background:
// Android's is WidgetTapWorker's ([homeWidgetBackground]), iOS's is home_widget's.
//
// For now, and why: the profiles, the settings and the rules on what a change needs are Dart's
// (drift, shared preferences, the notifiers). So the widget asks Dart for them, and Dart sends
// the changed options to the core over gRPC.
//
// Once the core owns the data and the logic, and Flutter is a shell, the widget talks to the core
// alone: native code calls the core's gRPC, and this file, the
// engine and its hand-off to a running app ([homeWidgetAppPortName]) go. What to keep: the rules
// in home_widget_actions.dart (what needs the app: terms not agreed, the kill switch's warning, a
// change while connected that restarts the VPN service), which then belong to the core, and the
// snapshot's keys (home_widget_sync.dart), which the native widget reads.
//
// The engine is not destroyed after a tap: it is kept for the next one, which then needs no start.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:ui' show IsolateNameServer;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:grpc/grpc.dart';
import 'package:hiddify/core/app_info/app_info_provider.dart';
import 'package:hiddify/core/directories/directories_provider.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/model/environment.dart';
import 'package:hiddify/core/preferences/general_preferences.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/features/app_based_routing/overview/app_based_routing_notifier.dart';
import 'package:hiddify/features/chain/notifier/active_chain.dart';
import 'package:hiddify/features/home_widget/home_widget_actions.dart';
import 'package:hiddify/features/home_widget/home_widget_sync.dart';
import 'package:hiddify/features/profile/data/profile_data_providers.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/profile/notifier/active_profile_notifier.dart';
import 'package:hiddify/features/profile/overview/profiles_notifier.dart';
import 'package:hiddify/hiddifycore/core_interface/core_interface.dart';
import 'package:hiddify/hiddifycore/core_interface/core_ports.dart';
import 'package:hiddify/hiddifycore/core_interface/grpc_client_identity.dart';
import 'package:hiddify/hiddifycore/core_interface/mtls_channel_cred.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore_service.pbgrpc.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service_provider.dart';
import 'package:home_widget/home_widget.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:hooks_riverpod/misc.dart' show ProviderListenable;
import 'package:shared_preferences/shared_preferences.dart';

/// The key under which bootstrap saves the app's [Environment] for [homeWidgetBackgroundCallback].
const homeWidgetEnvKey = 'env';

/// The app's widget channel (android HomeWidgetHandler, ios WidgetMethodHandler).
const _widgetChannel = MethodChannel('com.hiddify.app/widget');

/// iOS: home_widget keeps its data and the background callback in the app group the widget
/// shares (FilePath.groupName). Android has none.
Future<void> useHomeWidgetAppGroup() async {
  if (!Platform.isIOS) return;
  final group = await _widgetChannel.invokeMethod<String>('appGroup');
  if (group != null) await HomeWidget.setAppGroupId(group);
}

/// The actions a widget tap runs without the app (see [runWidgetAction]), and [homeWidgetSwitched].
const _actions = {'toggle', 'update', 'profile', homeWidgetSwitched};

/// Where Android's engine for the taps starts (android WidgetTapWorker.kt), which waits for the
/// end of each.
@pragma('vm:entry-point')
void homeWidgetBackground() {
  WidgetsFlutterBinding.ensureInitialized();
  const taps = MethodChannel('com.hiddify.app/widget_tap');
  taps.setMethodCallHandler((call) => homeWidgetBackgroundCallback(Uri.tryParse(call.arguments as String)));
  unawaited(taps.invokeMethod<void>('ready'));
}

/// A widget tap that runs in a Flutter engine without UI, so the app does not open (android
/// widget/HomeWidget.kt; ios WidgetActionIntent, which iOS runs in the app's process): a setting's
/// button, a profile picked in the widget, or the subscription's update. While the app runs, the
/// tap goes to it ([homeWidgetAppPortName]) and the app does it as its own button does.
/// Otherwise it is done here, the widget redrawn at once, and a running core gets the new options
/// and reloads, as the app does when they change.
@pragma('vm:entry-point')
Future<void> homeWidgetBackgroundCallback(Uri? uri) async {
  if (uri == null || uri.scheme != 'hiddify' || uri.host != 'widget') return;
  if (!_actions.contains(uri.pathSegments.firstOrNull)) return;
  WidgetsFlutterBinding.ensureInitialized();
  await useHomeWidgetAppGroup();
  if (uri.pathSegments.first == homeWidgetSwitched) {
    // only the app follows the connection: iOS starts it with this engine, sometimes a moment later
    final waited = Stopwatch()..start();
    while (!await _handToApp(uri) && waited.elapsed < const Duration(seconds: 10)) {
      await Future<void>.delayed(const Duration(milliseconds: 200));
    }
    return;
  }
  if (await _handToApp(uri)) return;

  final env = Environment.values.byName(
    await HomeWidget.getWidgetData<String>(homeWidgetEnvKey, defaultValue: Environment.prod.name) ??
        Environment.prod.name,
  );
  final container = ProviderContainer(overrides: [environmentProvider.overrideWithValue(env)]);
  try {
    debugPrint('widget ${uri.path}: ${await _run(container, uri)}');
    // an app that started meanwhile read the settings from before this change: it does it too (the
    // tap says the state it asks for). An update it would only download again: it is told that the
    // tap is done, and closes its own core, which it set up as it started (home_widget_sync)
    await _handToApp(uri.pathSegments.first == 'update' ? Uri.parse('hiddify://widget/done') : uri);
  } catch (e) {
    debugPrint('widget ${uri.path} failed: $e');
  } finally {
    container.dispose();
  }
  if (uri.pathSegments.first == 'update' && Platform.isAndroid) {
    // the outcome shows as long as in the app (UpdateProfileNotifier). iOS ends it in its timeline
    await Future<void>.delayed(const Duration(seconds: 2));
    await _redraw({'updateResult': null});
  }
}

/// Hands the tap to the app's own isolate when the app runs (home_widget_sync); false when it does
/// not, and the tap is done here. Whether the app runs is told by the native side
/// ([homeWidgetAppEngineKey], set while the app's Flutter engine is attached), not guessed from how
/// soon its isolate answers: a busy UI isolate (a test of hundreds of proxies) took more than the
/// second this waited, its name was dropped for good, and every later tap ran here too, beside the
/// running app (two database writers, two reloads of the core).
///
/// It waits until the app says the tap is done, as the system keeps the app awake only for that long:
/// iOS suspends it as soon as the intent returns, within its half minute, and Android cuts an app in
/// the background off the network after 5 s, so a subscription's update left servers out. Work that
/// takes longer goes on in the app after that: the tap is the app's either way, never run twice.
Future<bool> _handToApp(Uri uri) => handToApp(
  uri,
  timeout: Duration(seconds: Platform.isIOS ? 25 : 120),
  // iOS starts the app itself, in the background, with the process it starts for the tap: a moment
  // later the app takes its name. Android's mark can be left from a process that is gone
  starting: Duration(seconds: Platform.isIOS ? 3 : 0),
  appEngineRuns: _appEngineRuns,
);

Future<bool> _appEngineRuns() async =>
    await HomeWidget.getWidgetData<bool>(homeWidgetAppEngineKey, defaultValue: false) == true;

@visibleForTesting
Future<bool> handToApp(
  Uri uri, {
  required Future<bool> Function() appEngineRuns,
  required Duration timeout,
  Duration starting = Duration.zero,
}) async {
  var app = IsolateNameServer.lookupPortByName(homeWidgetAppPortName);
  final waited = Stopwatch()..start();
  while (app == null && waited.elapsed < starting && await appEngineRuns()) {
    await Future<void>.delayed(const Duration(milliseconds: 50));
    app = IsolateNameServer.lookupPortByName(homeWidgetAppPortName);
  }
  if (app == null) return false;
  if (!await appEngineRuns()) {
    // the app's engine went (Android with its activity, iOS with its scene) and the process lives
    // on: the isolate ended without taking its name back, and nobody reads that port
    if (IsolateNameServer.lookupPortByName(homeWidgetAppPortName) == app) {
      IsolateNameServer.removePortNameMapping(homeWidgetAppPortName);
    }
    return false;
  }
  // the app's isolate does it when it gets to it, however busy it is now
  final done = ReceivePort();
  try {
    app.send([uri.toString(), done.sendPort]);
    await done.first.timeout(timeout, onTimeout: () => null);
  } finally {
    done.close();
  }
  return true;
}

Future<void> _queue = Future.value();

/// A tap starts while an earlier one still runs. Two at once each sent the core the
/// options as they had read them, and the later one undid the other's change: one at a time.
@visibleForTesting
Future<T> oneAtATime<T>(Future<T> Function() change) {
  final done = _queue.then((_) => change());
  _queue = done.then((_) {}, onError: (_) {});
  return done;
}

/// Does what [uri] asks and says what was done. Riverpod pauses a provider nobody listens to, so
/// each one is read through a listener, as bootstrap does.
Future<String> _run(ProviderContainer container, Uri uri) async {
  Future<T> listened<T>(ProviderListenable<Future<T>> provider) => container.listen(provider, (_, _) {}).read();

  final dirs = await listened(appDirectoriesProvider.future);
  final prefs = await listened(sharedPreferencesProvider.future);
  // the options and the profiles read it as a value
  await listened(appInfoProvider.future);
  final t = await listened(translationsProvider.future);
  final action = uri.pathSegments.first;
  // as in [_change]: the settings as they are now
  if (action == 'update') await prefs.reload();
  // the download can take long, and holds no other tap up
  if (action == 'update' && !await _updateSubscription(container, listened, dirs.baseDir, t)) return 'not updated';
  return oneAtATime(() => _change(container, listened, dirs.baseDir, prefs, t, uri));
}

/// Downloads the active profile's subscription, the widget showing it turn and then how it went;
/// whether there is something new for the core.
Future<bool> _updateSubscription(
  ProviderContainer container,
  Future<T> Function<T>(ProviderListenable<Future<T>>) listened,
  Directory baseDir,
  TranslationsEn t,
) async {
  final profile = await listened(activeProfileProvider.future);
  if (profile is! RemoteProfileEntity) return false;
  await _redraw({'updating': true, 'updateResult': null});
  final core = container.read(hiddifyCoreServiceProvider);
  var updated = false;
  try {
    // through the connection when there is one, as in the app: the server may be blocked without it
    final ports = await MobileCorePorts.load(baseDir);
    core.followed = await _isPortOpen(ports.back) ? await coreOptions(container.read, profile) : null;
    final repo = await listened(profileRepositoryProvider.future);
    // unattended, as a bulk update: a server that asks for a password is answered in the app
    final result = await repo.upsertRemote(profile.url, profileId: profile.id).run();
    if (result.getLeft().toNullable() case final failure?) debugPrint('widget update failed: $failure');
    updated = result.isRight();
    final now = (await repo.getById(profile.id).run()).toNullable() ?? profile;
    await _redraw({
      ...widgetProfileKeys(t, _profileOf(now)),
      'profiles': widgetProfileList(t, await listened(profilesNotifierProvider.future)),
    });
  } finally {
    // whatever went wrong, the button does not turn for ever
    await _redraw({'updating': null, 'updateResult': updated ? 'ok' : 'failed'});
    // the app's own core ran for the download alone, unless the app started meanwhile and uses it:
    // its engine is there before it sets the core up, its port only after
    if (!await _appEngineRuns()) await core.closeFront();
  }
  return updated;
}

/// Makes the change [uri] asks for, redraws the widget, and gives a running core the new options.
Future<String> _change(
  ProviderContainer container,
  Future<T> Function<T>(ProviderListenable<Future<T>>) listened,
  Directory baseDir,
  SharedPreferences prefs,
  TranslationsEn t,
  Uri uri,
) async {
  // SharedPreferences keeps the values in memory, once per isolate, and this engine lives on after
  // a tap: the app may have changed them since the last one. Read as they are now, or a tap acts
  // on old settings and sends them to a running core, undoing the user's change.
  await prefs.reload();
  final ports = await MobileCorePorts.load(baseDir);
  final running = await _isPortOpen(ports.back);
  // what a change sends to the running core with: when it can not be had, nothing is changed, so
  // the widget never shows a change the connection did not get (the widget sends such taps to the
  // app: android HomeWidget.coreReachable)
  final credentials = running ? await _credentials(baseDir) : null;

  switch (uri.pathSegments.first) {
    case 'toggle':
      final toggle = QuickToggle.fromKey(uri.pathSegments.elementAtOrNull(1) ?? '');
      if (toggle == null) return 'unknown setting';
      // the chain is the active profile's, and its switch may save in the profile
      await listened(activeProfileProvider.future);
      await listened(profileRepositoryProvider.future);
      // a widget drawn before the app last ran may still offer it
      if (widgetTogglesNeedingApp(container.read).contains(toggle)) return 'needs the app';
      // App-based routing makes its list as it turns on: kept alive until it is done
      if (toggle == QuickToggle.bypassApps) await listened(appBasedRoutingProvider.future);
      await applyToggleLink(container.read, uri);
      final chain = widgetChainKeys(t, container.read(activeChainProvider), running: running);
      await _redraw({...widgetToggleKeys(container.read), ...chain});
    case 'profile':
      final id = uri.pathSegments.elementAtOrNull(1);
      if (id == null || id.isEmpty) return 'no profile';
      final repo = await listened(profileRepositoryProvider.future);
      // first: picking one deleted since would leave no profile active
      final profile = (await repo.getById(id).run()).toNullable();
      if (profile == null) return 'no such profile';
      await selectProfile(container.read, id);
      // first read here, so it tells of the picked one
      await listened(activeProfileProvider.future);
      await _redraw({
        ...widgetProfileKeys(t, _profileOf(profile)),
        'profiles': widgetProfileList(t, await listened(profilesNotifierProvider.future)),
        // each profile may have its own chain, which also lights its buttons
        ...widgetToggleKeys(container.read),
        ...widgetChainKeys(t, container.read(activeChainProvider), running: running),
        // the proxy was the last profile's
        for (final key in const ['proxy', 'group', 'type', 'flag', 'insecure']) key: null,
      });
  }
  final profile = await container
      .listen(activeProfileProvider.future, (_, _) {})
      .read()
      .timeout(const Duration(seconds: 8));
  if (profile == null) return 'saved, no active profile';
  final options = await coreOptionsJson(container.read, profile);
  // the widget's connect starts the core without the app: Android's service sends it these first
  if (Platform.isAndroid) await writeCoreStartOptions(baseDir, options);
  if (!running) return 'saved, the next connection takes it';
  final toggle = QuickToggle.fromKey(uri.pathSegments.elementAtOrNull(1) ?? '');
  // Android: VPN and proxy only are two services: the running one moves the connection itself,
  // with the options just written (android BoxService.move). iOS has one tunnel: it restarts
  if (toggle == QuickToggle.mode && Platform.isAndroid) return 'the service moves to the mode';
  // the apps the VPN routes are set as it opens (VPNService.openTun): a reload keeps the old ones
  final restart = toggle == QuickToggle.bypassApps || toggle == QuickToggle.mode;
  return _reloadCore(container, credentials!, ports.back, profile, options, restart: restart);
}

({String id, String name, bool remote, SubscriptionInfo? sub}) _profileOf(ProfileEntity p) =>
    (id: p.id, name: p.name, remote: p is RemoteProfileEntity, sub: p is RemoteProfileEntity ? p.subInfo : null);

/// Sends the running core the [options] and [profile], then reloads it as the app does
/// (HiddifyCoreService.reload, with the same request and [hotReloadCore]): a restart when it can
/// not reload, or when [restart], waited for on the core's status ([restartAndConfirm]). The options go to the VPN service's core alone: the app's own
/// core, which the app also sends them to, runs only with the app.
Future<String> _reloadCore(
  ProviderContainer container,
  ChannelCredentials credentials,
  int port,
  ProfileEntity profile,
  String options, {
  bool restart = false,
}) async {
  final path = container.read(profilePathResolverProvider).file(profile.id).path;
  final disableMemoryLimit = container.read(Preferences.disableMemoryLimit);

  final channel = ClientChannel(
    '127.0.0.1',
    port: port,
    options: ChannelOptions(credentials: credentials),
  );
  try {
    // a core that does not answer holds up the taps after this one no longer than this
    final client = CoreClient(channel, options: CallOptions(timeout: const Duration(seconds: 20)));
    final changed = await client.changeHiddifySettings(ChangeHiddifySettingsRequest(hiddifySettingsJson: options));
    if (changed.messageType != MessageType.EMPTY) {
      throw StateError('options: ${changed.messageType} ${changed.message}');
    }
    if (!restart && await hotReloadCore(client, coreStartRequest(path, profile.name, disableMemoryLimit))) {
      return 'reloaded';
    }
    // the answer is not the outcome: the restart's start can still fail, reported on the status
    // (it has a limit of its own: a large profile starts slower than the calls above answer)
    final restarted = await restartAndConfirm(
      CoreClient(channel),
      coreStartRequest(path, profile.name, disableMemoryLimit, delayStart: true),
    );
    if (restarted.coreState == CoreStates.STOPPED || restarted.messageType != MessageType.EMPTY) {
      throw StateError('restart: ${restarted.messageType} ${restarted.message}');
    }
    return 'restarted';
  } finally {
    await channel.shutdown();
  }
}

/// Redraws the widget at once with [keys] of its snapshot, before the core follows: the native
/// side merges them in (patchSnapshot in android HomeWidget and ios WidgetShared; a null removes a
/// key). The app sends its whole snapshot again when it next runs.
Future<void> _redraw(Map<String, Object?> keys) => _widgetChannel.invokeMethod<void>('patch', jsonEncode(keys));

/// As the app's own client (core_interface_mobile): mutual TLS when the core asks for it, with the
/// server certificate the VPN service leaves beside the client identity (android BoxService, ios
/// ExtensionProvider): this engine can not ask the core that runs in the service for it.
Future<ChannelCredentials> _credentials(Directory baseDir) async {
  final identityDir = Directory('${baseDir.path}/grpc');
  if (!await identityDir.exists()) return const ChannelCredentials.insecure();
  final identity = await GrpcClientIdentity.loadOrCreate(identityDir);
  final serverCert = File('${identityDir.path}/server.pem');
  if (!await serverCert.exists()) throw StateError('the running core left no server certificate');
  return MTLSChannelCredentials.fromPem(
    serverCertificatePem: await serverCert.readAsBytes(),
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
