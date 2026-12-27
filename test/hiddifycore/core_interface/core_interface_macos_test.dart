import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grpc/grpc.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/features/route_rules/notifier/rules_notifier.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/hiddifycore/core_interface/core_interface_macos.dart';
import 'package:hiddify/hiddifycore/generated/v2/config/route_rule.pb.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcommon/common.pb.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/adminbgservice/admin_bg.pb.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/adminbgservice/admin_bg_service.pbgrpc.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore_service.pbgrpc.dart';
import 'package:hiddify/singbox/model/core_status.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const methods = MethodChannel('com.hiddify.app/macos-vpn');
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late List<String> operations;
  late Server server;
  late ClientChannel channel;
  CoreInterfaceMacOS? core;

  setUp(() async {
    operations = [];
    server = Server.create(services: [_ForegroundService(operations)]);
    await server.serve(address: '127.0.0.1', port: 0);
    channel = ClientChannel(
      '127.0.0.1',
      port: server.port!,
      options: const ChannelOptions(credentials: ChannelCredentials.insecure()),
    );
    messenger.setMockMethodCallHandler(methods, (call) {
      operations.add('native.${call.method}');
      return Future<Object?>.value({'available': true, 'status': 'disconnected'});
    });
  });

  tearDown(() async {
    messenger.setMockMethodCallHandler(methods, null);
    await core?.dispose();
    core = null;
    await channel.shutdown();
    await server.shutdown();
  });

  // "Reset VPN profile" is for a VPN that hangs: it ended with the error of a core that did not answer, and nothing was reset
  test('a core that does not stop does not keep the VPN profile from its reset', () async {
    core = CoreInterfaceMacOS.withForegroundClient(CoreClient(channel), {'available': true, 'status': 'connected'});
    await server.shutdown();
    await expectLater(core!.stop(byUser: true), throwsA(anything));
    operations.clear();

    expect(await core!.resetTunnel(), isTrue);

    expect(operations.last, 'native.reset');
    expect(await core!.managedStatus.first, const CoreStatus.stopped(), reason: 'not left on "disconnecting"');
  });

  test('stop disables a saved disconnected VPN before stopping the foreground core', () async {
    core = CoreInterfaceMacOS.withForegroundClient(CoreClient(channel), {'available': true, 'status': 'disconnected'});
    expect(core!.persistsAfterAppExit, isFalse);

    expect(await core!.stop(byUser: true), isTrue);

    expect(operations, ['native.stop', 'foreground.stop']);
    expect(await core!.managedStatus.first, const CoreStatus.stopped());
  });

  test('quiet stop skips native stop when already disconnected', () async {
    core = CoreInterfaceMacOS.withForegroundClient(CoreClient(channel), {
      'available': true,
      'tunnelService': true,
      'status': 'disconnected',
    });

    expect(await core!.stop(byUser: false, quiet: true), isTrue);

    expect(operations, ['foreground.stop']);
    expect(await core!.managedStatus.first, const CoreStatus.stopped());
  });

  test('the tunnel service hears whether the user stops, or the app by itself', () async {
    final service = _ExtensionControl(operations);
    final control = Server.create(services: [service]);
    await control.serve(address: '127.0.0.1', port: 0);
    addTearDown(control.shutdown);
    final nativeStops = <Object?>[];
    messenger.setMockMethodCallHandler(methods, (call) {
      if (call.method == 'stop') nativeStops.add((call.arguments as Map)['keepKillSwitch']);
      return Future<Object?>.value({'available': true, 'status': 'disconnected'});
    });
    for (final byUser in [true, false]) {
      core = CoreInterfaceMacOS.withForegroundClient(CoreClient(channel), {
        'available': true,
        'tunnelService': true,
        'status': 'connected',
        'port': control.port,
        'secret': 'secret',
      });
      await core!.stop(byUser: byUser);
      await core!.dispose();
    }
    expect(service.keepsKillSwitch, [false, true]);
    // the stop before a start goes to the service through its command line alone
    core = CoreInterfaceMacOS.withForegroundClient(CoreClient(channel), {
      'available': true,
      'tunnelService': true,
      'status': 'connected',
    });
    await core!.stop(byUser: false, quiet: true);
    expect(nativeStops, [null, true, true]);
  });

  // the VPN came up after the user had disconnected
  test('a disconnect during the stop before a start: nothing starts', () async {
    final directory = await Directory.systemTemp.createTemp('hiddify-mac-start-');
    addTearDown(() => directory.delete(recursive: true));
    final profile = File(p.join(directory.path, 'profile.json'));
    await profile.writeAsString('{}');
    final macos = CoreInterfaceMacOS.withForegroundClient(CoreClient(channel), {
      'available': true,
      'status': 'connected',
    }, workingDirectory: directory);
    core = macos;
    SharedPreferences.setMockInitialValues({});
    final container = ProviderContainer(overrides: [rulesNotifierProvider.overrideWith(_NoRules.new)]);
    addTearDown(container.dispose);
    await container.read(sharedPreferencesProvider.future);
    await macos.setOptions(container.read(ConfigOptions.singboxConfigOptions).copyWith(enableTun: true));

    final started = expectLater(macos.startManaged(profile.path, 'name', false), throwsA(isA<StateError>()));
    await macos.stop(byUser: true);
    await started;
    expect(operations, isNot(contains('native.start')));
    expect(await macos.managedStatus.first, const CoreStatus.stopped(), reason: 'and no error');
  });

  test('stop remains available in Debug builds without the VPN extension', () async {
    core = CoreInterfaceMacOS.withForegroundClient(CoreClient(channel), {'available': false, 'status': 'disconnected'});

    expect(await core!.stop(byUser: true), isTrue);

    expect(operations, ['foreground.stop']);
  });

  test('a native stop failure is propagated before stopping the foreground core', () async {
    core = CoreInterfaceMacOS.withForegroundClient(CoreClient(channel), {'available': true, 'status': 'disconnected'});
    messenger.setMockMethodCallHandler(methods, (call) {
      operations.add('native.${call.method}');
      return Future<Object?>.error(PlatformException(code: 'MACOS_VPN', message: 'Unable to save VPN preferences.'));
    });

    await expectLater(core!.stop(byUser: true), throwsA(isA<PlatformException>()));

    expect(operations, ['native.stop']);
  });

  group('kill switch firewall before setup (#2945)', () {
    late Directory bundle;

    setUp(() async => bundle = await Directory.systemTemp.createTemp('hiddify-app-bundle'));
    tearDown(() => bundle.delete(recursive: true));

    String executable() => p.join(bundle.path, 'Hiddify.app', 'Contents', 'MacOS', 'Hiddify');

    test('a tunnel service build has the firewall even when the app core never set up', () async {
      final script = File(
        p.join(bundle.path, 'Hiddify.app', 'Contents', 'Resources', 'TunnelService', 'install-tunnel-service.sh'),
      );
      await script.create(recursive: true);
      // no setup: the app's own core failed to start, so the native state was never read
      final macos = CoreInterfaceMacOS(executable: executable());
      core = macos;

      expect(macos.tunnelServiceAvailable, isTrue);
      expect(macos.hasKillSwitchFirewall, isTrue);
    });

    test('a Network Extension build has no firewall', () {
      final macos = CoreInterfaceMacOS(executable: executable());
      core = macos;

      expect(macos.tunnelServiceAvailable, isFalse);
      expect(macos.hasKillSwitchFirewall, isFalse);
    });
  });

  test('a Network Extension reloads over its control port and saves the config for on demand', () async {
    final directory = await Directory.systemTemp.createTemp('hiddify-vpn-reload-');
    addTearDown(() => directory.delete(recursive: true));
    final profile = File(p.join(directory.path, 'profile.json'));
    await profile.writeAsString('{}');
    final extension = _ExtensionControl(operations);
    final control = Server.create(services: [extension]);
    await control.serve(address: '127.0.0.1', port: 0);
    addTearDown(control.shutdown);
    final macos = CoreInterfaceMacOS.withForegroundClient(
      CoreClient(channel),
      {'available': true, 'status': 'connected', 'port': control.port, 'secret': 'secret'},
      workingDirectory: directory,
    );
    core = macos;
    SharedPreferences.setMockInitialValues({});
    final container = ProviderContainer(overrides: [rulesNotifierProvider.overrideWith(_NoRules.new)]);
    addTearDown(container.dispose);
    await container.read(sharedPreferencesProvider.future);
    await macos.setOptions(container.read(ConfigOptions.singboxConfigOptions).copyWith(enableTun: true));

    expect(await macos.reloadManaged(profile.path, 'name', false), isTrue);

    expect(extension.reloaded!.configName, 'name');
    expect(operations, containsAllInOrder(['extension.reload', 'native.save']));
  });

  group('VPN resource snapshots', () {
    late Directory workingDirectory;
    late File profile;

    setUp(() async {
      workingDirectory = await Directory.systemTemp.createTemp('hiddify-vpn-resources-');
      profile = File(p.join(workingDirectory.path, 'configs', 'profile.json'));
      await profile.parent.create(recursive: true);
      core = CoreInterfaceMacOS.withForegroundClient(CoreClient(channel), {
        'available': true,
        'status': 'disconnected',
      }, workingDirectory: workingDirectory);
    });

    tearDown(() async {
      await workingDirectory.delete(recursive: true);
    });

    for (final hasProfileRelativeCopy in [false, true]) {
      test('relative certificates use the core working directory (duplicate: $hasProfileRelativeCopy)', () async {
        final certificate = File(p.join(workingDirectory.path, 'certs', 'ca.pem'));
        await certificate.parent.create(recursive: true);
        await certificate.writeAsString('working directory certificate');
        if (hasProfileRelativeCopy) {
          final duplicate = File(p.join(profile.parent.path, 'certs', 'ca.pem'));
          await duplicate.parent.create(recursive: true);
          await duplicate.writeAsString('wrong profile directory certificate');
        }
        await profile.writeAsString(
          jsonEncode({
            'tls': {'certificate_path': 'certs/ca.pem'},
          }),
        );

        final (content, resources) = await core!.snapshotConfiguration(profile.path);
        final document = jsonDecode(content) as Map<String, dynamic>;

        expect(document['tls'], {'certificate_path': 'resources/0-ca.pem'});
        expect(utf8.decode(resources['0-ca.pem']!), 'working directory certificate');
      });
    }

    test('local rule sets and absolute resources retain their path semantics', () async {
      final ruleSet = File(p.join(workingDirectory.path, 'rules', 'local.srs'));
      await ruleSet.parent.create(recursive: true);
      await ruleSet.writeAsBytes([0, 1, 255]);
      final key = File(p.join(workingDirectory.path, 'client.key'));
      await key.writeAsString('absolute client key');
      await profile.writeAsString(
        jsonEncode({
          'route': {
            'rule_set': [
              {'type': 'local', 'path': './rules/local.srs'},
            ],
          },
          'tls': {'key_path': key.path},
        }),
      );

      final (content, resources) = await core!.snapshotConfiguration(profile.path);
      final document = jsonDecode(content) as Map<String, dynamic>;

      expect(document['route'], {
        'rule_set': [
          {'type': 'local', 'path': 'resources/0-local.srs'},
        ],
      });
      expect(document['tls'], {'key_path': 'resources/1-client.key'});
      expect(resources['0-local.srs'], [0, 1, 255]);
      expect(utf8.decode(resources['1-client.key']!), 'absolute client key');
    });

    test('a profile-relative resource cannot substitute for a missing working-directory resource', () async {
      final duplicate = File(p.join(profile.parent.path, 'certs', 'ca.pem'));
      await duplicate.parent.create(recursive: true);
      await duplicate.writeAsString('wrong profile directory certificate');
      await profile.writeAsString(
        jsonEncode({
          'tls': {'certificate_path': 'certs/ca.pem'},
        }),
      );

      await expectLater(
        core!.snapshotConfiguration(profile.path),
        throwsA(
          isA<FileSystemException>().having(
            (error) => error.path,
            'path',
            p.join(workingDirectory.path, 'certs', 'ca.pem'),
          ),
        ),
      );
    });
  });
}

class _ForegroundService extends Service {
  _ForegroundService(this.operations) {
    $addMethod(
      ServiceMethod<ChangeHiddifySettingsRequest, CoreInfoResponse>(
        'ChangeHiddifySettings',
        (call, request) async {
          await request;
          return CoreInfoResponse();
        },
        false,
        false,
        ChangeHiddifySettingsRequest.fromBuffer,
        (response) => response.writeToBuffer(),
      ),
    );
    $addMethod(
      ServiceMethod<Empty, CoreInfoResponse>(
        'Stop',
        _stop,
        false,
        false,
        Empty.fromBuffer,
        (response) => response.writeToBuffer(),
      ),
    );
  }

  final List<String> operations;

  @override
  String get $name => 'hcore.Core';

  Future<CoreInfoResponse> _stop(ServiceCall call, Future<Empty> request) async {
    await request;
    operations.add('foreground.stop');
    return CoreInfoResponse(messageType: MessageType.ALREADY_STOPPED);
  }
}

/// The control port of a running Network Extension: its reload, and the status it streams.
class _ExtensionControl extends HiddifyAdminBGServiceBase {
  _ExtensionControl(this.operations);

  final List<String> operations;
  AdminBgStartRequest? reloaded;
  final keepsKillSwitch = <bool>[];

  @override
  Future<AdminBgResponse> stop(ServiceCall call, AdminBgStopRequest request) async {
    keepsKillSwitch.add(request.keepKillSwitch);
    return AdminBgResponse(message: 'OK');
  }

  @override
  Future<AdminBgResponse> reload(ServiceCall call, AdminBgStartRequest request) async {
    operations.add('extension.reload');
    reloaded = request;
    return AdminBgResponse(message: 'OK');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw const GrpcError.unimplemented();
}
class _NoRules extends RulesNotifier {
  @override
  List<Rule> build() => [];
}
