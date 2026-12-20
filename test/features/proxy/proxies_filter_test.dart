import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/features/proxy/overview/proxies_overview_notifier.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';

// The list's own filter only hides the invalid configs: the ping limit, the protocols, REALITY
// and the insecure ones are the profile's keep top filter, which the core applies (keep_top_test).
void main() {
  final list = [
    OutboundInfo(tag: 'ok', type: 'VLESS · TCP · REALITY', urlTestDelay: 100),
    OutboundInfo(tag: 'plain', type: 'VMess', insecureReason: 'no_cipher'),
    OutboundInfo(tag: 'bad', type: 'Invalid: bad uuid'),
    OutboundInfo(tag: 'bad2', type: 'Invalid: bad uuid'),
    OutboundInfo(tag: 'lowest', type: 'URLTest', isGroup: true),
  ];
  List<String> kept(ProxiesFilter f, {String? selected}) => f.apply(list, selectedTag: selected).map((e) => e.tag).toList();

  test('no filter keeps everything', () {
    expect(const ProxiesFilter().active, isFalse);
    expect(kept(const ProxiesFilter()), ['ok', 'plain', 'bad', 'bad2', 'lowest']);
  });

  test('hiding the invalid ones keeps groups and the selected one', () {
    expect(const ProxiesFilter(hideInvalid: true).active, isTrue);
    expect(kept(const ProxiesFilter(hideInvalid: true)), ['ok', 'plain', 'lowest']);
    expect(kept(const ProxiesFilter(hideInvalid: true), selected: 'bad2'), ['ok', 'plain', 'bad2', 'lowest']);
  });
}
