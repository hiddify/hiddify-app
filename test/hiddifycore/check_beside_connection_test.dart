import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:grpc/grpc.dart';
import 'package:hiddify/core/directories/directories_provider.dart';
import 'package:hiddify/core/model/directories.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/features/route_rules/notifier/rules_notifier.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/hiddifycore/core_interface/core_interface.dart';
import 'package:hiddify/hiddifycore/generated/v2/config/route_rule.pb.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcommon/common.pb.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore_service.pbgrpc.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service.dart';
import 'package:hiddify/singbox/model/core_status.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'test_grpc_server.dart';

/// The check of a large profile takes up to a minute, and a connect waited for it.
void main() {
  test('a connection takes its options while a profile is checked, and keeps them after', () async {
    final dir = Directory.systemTemp.createTempSync('check-beside');
    addTearDown(() => dir.deleteSync(recursive: true));
    SharedPreferences.setMockInitialValues({});
    final core = _Core();
    addTearDown(core.shutdown);
    final service = Provider<HiddifyCoreService>((ref) => HiddifyCoreService(ref, core: core));
    final container = ProviderContainer(
      overrides: [
        appDirectoriesProvider.overrideWith(() => _Directories(dir)),
        rulesNotifierProvider.overrideWith(_NoRules.new),
      ],
    );
    addTearDown(container.dispose);
    await container.read(appDirectoriesProvider.future);
    await container.read(sharedPreferencesProvider.future);
    final options = container.read(ConfigOptions.singboxConfigOptions);

    final checks = [
      for (final (i, port) in [1111, 2222].indexed)
        container
            .read(service)
            .validateConfigByPath('$i.json', '$i.tmp', false, options: options.copyWith(mixedPort: port))
            .run(),
    ];
    await core.front.parsing.stream.first;
    final connected = await container
        .read(service)
        .changeOptions(options.copyWith(mixedPort: 3333))
        .run()
        .timeout(const Duration(seconds: 5));
    expect(connected.isRight(), isTrue);
    expect(core.front.parses, 1, reason: 'the core checks one profile at a time');
    expect(core.front.port, 3333);

    core.front.release.complete();
    expect((await Future.wait(checks)).every((c) => c.isRight()), isTrue);
    expect(core.front.parses, 2);
    expect(core.front.port, 3333, reason: 'the last options are those of the connection');
  });
}

class _NoRules extends RulesNotifier {
  @override
  List<Rule> build() => const [];
}

class _Directories extends AppDirectories {
  _Directories(this.dir);
  final Directory dir;

  @override
  Future<Directories> build() async => (baseDir: dir, workingDir: dir, tempDir: dir);
}

class _Core extends CoreInterface {
  final front = _Front();
  late final Server _server = Server.create(services: [front]);
  ClientChannel? _channel;

  @override
  Stream<CoreStatus>? get managedStatus => const Stream.empty();

  @override
  Future<String> setup(Directories directories, bool debug, int mode) async {
    await serveTestCore(_server);
    final channel = _channel = ClientChannel(
      '127.0.0.1',
      port: _server.port!,
      options: const ChannelOptions(credentials: ChannelCredentials.insecure()),
    );
    fgClient = bgClient = CoreClient(channel);
    return '';
  }

  @override
  Future<void> shutdown() async {
    await _channel?.shutdown();
    await _server.shutdown();
  }
}

class _Front extends Service {
  _Front() {
    $addMethod(
      ServiceMethod<ParseRequest, ParseResponse>(
        'Parse',
        (call, request) async {
          await request;
          parses++;
          parsing.add(null);
          await release.future;
          return ParseResponse(responseCode: ResponseCode.OK);
        },
        false,
        false,
        ParseRequest.fromBuffer,
        (response) => response.writeToBuffer(),
      ),
    );
    $addMethod(
      ServiceMethod<ChangeHiddifySettingsRequest, CoreInfoResponse>(
        'ChangeHiddifySettings',
        (ServiceCall call, Future<ChangeHiddifySettingsRequest> request) async {
          port = (jsonDecode((await request).hiddifySettingsJson) as Map)['mixed-port'] as int;
          return CoreInfoResponse();
        },
        false,
        false,
        ChangeHiddifySettingsRequest.fromBuffer,
        (response) => response.writeToBuffer(),
      ),
    );
  }

  final parsing = StreamController<void>.broadcast();
  final release = Completer<void>();
  int parses = 0;
  int? port;

  @override
  String get $name => 'hcore.Core';
}
