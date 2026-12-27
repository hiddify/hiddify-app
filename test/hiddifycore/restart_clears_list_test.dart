import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/hiddifycore/core_interface/core_interface.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

/// The proxy list opens with the last one the core sent. After a restart that was the list of the run
/// before, with its errors: a VPN server's password or certificate was asked for again (#3102).
void main() {
  test('a restarted core does not begin with the list of the run before', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final core = _Core();
    final service = container.read(Provider((ref) => HiddifyCoreService(ref, core: core)));
    service.latest = OutboundGroupList(items: [OutboundGroup(tag: 'select')]);
    int? listed;
    core.onStart = () => listed = service.latest.items.length;
    await service.restart('config.json', 'Office', false).run();
    expect(listed, 0);
  });
}

class _Core extends CoreInterface {
  void Function()? onStart;

  @override
  bool get managesLifecycle => true;

  @override
  Future<void> startManaged(String path, String name, bool disableMemoryLimit) {
    onStart?.call();
    return Future.error('no engine in a test');
  }
}
