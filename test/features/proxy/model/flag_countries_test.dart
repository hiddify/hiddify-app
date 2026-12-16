import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/features/proxy/model/proxy_entity.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';

// A relay or a tunnel through a CDN enters in one country and exits in another; the user knows the
// proxy by its server's country (#2837: a proxy named for Sweden showed only its Dutch exit).
void main() {
  final exitNl = IpInfo(ip: '198.51.100.7', countryCode: 'NL', org: 'Example BV');
  final serverSe = IpInfo(ip: '203.0.113.5', countryCode: 'SE', org: 'Example AB');

  test('both: a server in another country than the exit splits the flag', () {
    final proxy = OutboundInfo(tag: 'a', ipinfo: exitNl, serverIpinfo: serverSe);
    final flag = proxy.flagCountries(ProxyFlag.both);
    expect(flag.main.countryCode, 'NL');
    expect(flag.server?.countryCode, 'SE');
  });

  test('both splits, bubble puts the server in a bubble over the exit', () {
    final proxy = OutboundInfo(tag: 'a', ipinfo: exitNl, serverIpinfo: serverSe);
    expect(proxy.flagCountries(ProxyFlag.both).look, ProxyFlagLook.split);
    final bubble = proxy.flagCountries(ProxyFlag.bubble);
    expect(bubble.look, ProxyFlagLook.bubble);
    expect(bubble.main.countryCode, 'NL');
    expect(bubble.server?.countryCode, 'SE');
  });

  test('bubble: one country, or no server yet, is one flag; no exit yet shows the server', () {
    final same = OutboundInfo(tag: 'a', ipinfo: exitNl, serverIpinfo: IpInfo(ip: '203.0.113.9', countryCode: 'nl'));
    expect(same.flagCountries(ProxyFlag.bubble).server, isNull);
    expect(OutboundInfo(tag: 'a', ipinfo: exitNl).flagCountries(ProxyFlag.bubble).server, isNull);
    final noExit = OutboundInfo(tag: 'a', serverIpinfo: serverSe).flagCountries(ProxyFlag.bubble);
    expect(noExit.main.countryCode, 'SE');
    expect(noExit.server, isNull);
  });

  test('both: the same country on both sides is one flag', () {
    final proxy = OutboundInfo(tag: 'a', ipinfo: exitNl, serverIpinfo: IpInfo(ip: '203.0.113.9', countryCode: 'nl'));
    final flag = proxy.flagCountries(ProxyFlag.both);
    expect(flag.main.countryCode, 'NL');
    expect(flag.server, isNull);
  });

  test('both: a server not looked up yet leaves the exit alone', () {
    final proxy = OutboundInfo(tag: 'a', ipinfo: exitNl);
    final flag = proxy.flagCountries(ProxyFlag.both);
    expect(flag.main.countryCode, 'NL');
    expect(flag.server, isNull);
  });

  test('both: no exit yet shows the server', () {
    final proxy = OutboundInfo(tag: 'a', serverIpinfo: serverSe);
    expect(proxy.flagCountries(ProxyFlag.both).main.countryCode, 'SE');
  });

  test('server and exit show only theirs', () {
    final proxy = OutboundInfo(tag: 'a', ipinfo: exitNl, serverIpinfo: serverSe);
    expect(proxy.flagCountries(ProxyFlag.server).main.countryCode, 'SE');
    expect(proxy.flagCountries(ProxyFlag.server).server, isNull);
    expect(proxy.flagCountries(ProxyFlag.exit).main.countryCode, 'NL');
    expect(proxy.flagCountries(ProxyFlag.exit).server, isNull);
    // the server not known yet: the exit stands for it
    expect(OutboundInfo(tag: 'b', ipinfo: exitNl).flagCountries(ProxyFlag.server).main.countryCode, 'NL');
  });
}
