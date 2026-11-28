import 'package:flutter_test/flutter_test.dart';
import 'package:grpc/grpc.dart';
import 'package:hiddify/hiddifycore/core_interface/core_interface.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore_service.pbgrpc.dart';

void main() {
  late Server server;
  late ClientChannel channel;
  late _Core core;

  setUp(() async {
    core = _Core();
    server = Server.create(services: [core]);
    await server.serve(address: '127.0.0.1', port: 0);
    channel = ClientChannel(
      '127.0.0.1',
      port: server.port!,
      options: const ChannelOptions(credentials: ChannelCredentials.insecure()),
    );
  });

  tearDown(() async {
    await channel.shutdown();
    await server.shutdown();
  });

  test('a background core of its own gives its diagnostics zip', () async {
    final interface = _Interface()
      ..fgClient = CoreClient(channel)
      ..bgClient = CoreClient(channel);
    expect(interface.isSingleChannel(), isFalse);
    final content = await interface.backgroundDiagnostics(ExportDiagnosticsRequest(inline: true, unencrypted: true));
    expect(content, [1, 2, 3]);
    expect(core.requests.single.inline, isTrue);
    expect(core.requests.single.unencrypted, isTrue);
  });

  test("no background core apart from the app's own core gives none", () async {
    final client = CoreClient(channel);
    final interface = _Interface()
      ..fgClient = client
      ..bgClient = client;
    expect(await interface.backgroundDiagnostics(ExportDiagnosticsRequest(inline: true)), isNull);
    expect(core.requests, isEmpty);
  });
}

class _Interface extends CoreInterface {}

class _Core extends CoreServiceBase {
  final requests = <ExportDiagnosticsRequest>[];

  @override
  Future<ExportDiagnosticsResponse> exportDiagnostics(ServiceCall call, ExportDiagnosticsRequest request) async {
    requests.add(request);
    return ExportDiagnosticsResponse(content: [1, 2, 3]);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError(invocation.memberName.toString());
}
