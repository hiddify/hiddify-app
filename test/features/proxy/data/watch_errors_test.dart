import 'package:flutter_test/flutter_test.dart';
import 'package:grpc/grpc.dart';
import 'package:hiddify/features/proxy/data/proxy_repository.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service.dart';
import 'package:logging/logging.dart';

// #3187: iOS suspends the app and closes its connection to the core with it. The lists are opened
// again when it comes back, yet every time was logged as an error.
void main() {
  late List<LogRecord> records;

  setUp(() {
    records = [];
    final level = Logger.root.level;
    Logger.root.level = Level.ALL;
    final subscription = Logger.root.onRecord.listen(records.add);
    addTearDown(() async {
      Logger.root.level = level;
      await subscription.cancel();
    });
  });

  Iterable<LogRecord> errors() => records.where((r) => r.level >= Level.SEVERE);

  Future<void> watchBoth(GrpcError error) async {
    final repo = ProxyRepositoryImpl(singbox: _Core(error), rememberPick: (_, _) async {});
    // the failure still reaches the listener, whatever is logged
    expect((await repo.watchActiveProxies().toList()).single.isLeft(), isTrue);
    expect((await repo.watchProxies().toList()).single.isLeft(), isTrue);
  }

  test('a core that went away under the lists is not logged as an error', () async {
    await watchBoth(
      const GrpcError.unknown(
        'HTTP/2 error: Connection error: Connection is being forcefully terminated. (errorCode: 10)',
      ),
    );
    await watchBoth(const GrpcError.unavailable('Error connecting: Connection refused'));
    expect(errors(), isEmpty);
    expect(records, hasLength(4));
  });

  test('an error of the core itself is logged as one', () async {
    await watchBoth(const GrpcError.unknown('hiddify service not found'));
    expect(errors(), hasLength(2));
  });
}

class _Core implements HiddifyCoreService {
  _Core(this.error);

  final GrpcError error;

  @override
  Stream<OutboundGroupList> watchActiveGroups() => Stream.error(error);

  @override
  Stream<OutboundGroupList> watchGroups() => Stream.error(error);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
