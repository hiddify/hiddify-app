import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/features/proxy/overview/proxies_overview_notifier.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';

OutboundInfo proxy(String tag, String type, int delay, {bool group = false}) =>
    OutboundInfo(tag: tag, type: type, urlTestDelay: delay, isGroup: group);

void main() {
  final items = [
    proxy('a', 'VLESS · TCP · REALITY', 120),
    proxy('b', 'VLESS · WS · TLS', 250),
    proxy('c', 'Trojan · TCP · TLS', 90),
    proxy('d', 'VLESS · XHTTP · REALITY', 400),
    proxy('e', 'VMess', 0),
    proxy('f', 'VLESS · TCP · REALITY', 65535),
    proxy('lowest', 'URLTest', 0, group: true),
  ];
  List<String> tags(ProxiesFilter f, {String? selected}) => f.apply(items, selectedTag: selected).map((e) => e.tag).toList();

  test('no filter keeps everything', () {
    expect(const ProxiesFilter().active, isFalse);
    expect(tags(const ProxiesFilter()), ['a', 'b', 'c', 'd', 'e', 'f', 'lowest']);
  });

  test('a highest ping drops slower and timed out proxies, keeps untested ones and groups', () {
    expect(tags(const ProxiesFilter(maxPing: 200)), ['a', 'c', 'e', 'lowest']);
  });

  test('the selected proxy stays', () {
    expect(tags(const ProxiesFilter(maxPing: 200), selected: 'd'), ['a', 'c', 'd', 'e', 'lowest']);
  });

  test('protocol and REALITY filters', () {
    expect(tags(const ProxiesFilter(protocol: 'VLESS')), ['a', 'b', 'd', 'f', 'lowest']);
    expect(tags(const ProxiesFilter(protocol: 'REALITY')), ['a', 'd', 'f', 'lowest']);
    expect(tags(const ProxiesFilter(protocol: 'REALITY', maxPing: 200)), ['a', 'lowest']);
  });

  test('hiding insecure and invalid proxies keeps groups and the selected one', () {
    final list = [
      proxy('ok', 'VLESS · TCP · REALITY', 100),
      OutboundInfo(tag: 'plain', type: 'VMess', insecureReason: 'no_cipher'),
      OutboundInfo(tag: 'bad', type: 'Invalid: bad uuid'),
      OutboundInfo(tag: 'bad2', type: 'Invalid: bad uuid'),
      proxy('lowest', 'URLTest', 0, group: true),
    ];
    List<String> kept(ProxiesFilter f, {String? selected}) =>
        f.apply(list, selectedTag: selected).map((e) => e.tag).toList();
    expect(const ProxiesFilter(hideInsecure: true).active, isTrue);
    expect(kept(const ProxiesFilter(hideInsecure: true)), ['ok', 'bad', 'bad2', 'lowest']);
    expect(kept(const ProxiesFilter(hideInvalid: true)), ['ok', 'plain', 'lowest']);
    expect(kept(const ProxiesFilter(hideInsecure: true, hideInvalid: true), selected: 'bad2'), ['ok', 'bad2', 'lowest']);
    expect(const ProxiesFilter(hideInvalid: true).copyWith(maxPing: 100).hideInvalid, isTrue);
  });

  test('protocols of a list', () {
    expect(proxyProtocols(items), ['VLESS', 'Trojan', 'VMess', 'REALITY']);
    expect(proxyIsReality('VLESS'), isFalse);
  });
}
