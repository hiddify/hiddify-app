import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/features/panel/data/trusted_servers.dart';
import 'package:hiddify/features/panel/widget/person_dialogs.dart';
import 'package:hiddify/singbox/model/singbox_config_option.dart';

void main() {
  test('the panel options carry the keys the core reads', () {
    const panel = SingboxPanelOption(
      noProxy: true,
      hysteria2Port: 1,
      vlessPort: 2,
      shadowsocksPort: 3,
      ikev2: true,
      internet: true,
      host: 'h',
      pagePort: 4,
      keys: 'k',
      users: [SingboxPanelUser(id: 'i', name: 'n', password: 'p')],
    );
    expect(panel.toJson().keys, [
      'no-proxy',
      'hysteria2-port',
      'vless-port',
      'shadowsocks-port',
      'ikev2',
      'internet',
      'host',
      'page-port',
      'keys',
      'users',
    ]);
    expect(SingboxPanelOption.fromJson(panel.toJson()), panel);
  });

  test("only a person's share link may have a certificate nobody signed", () {
    const token = 'abcdefghij_lmnopqrst-v';
    expect(TrustedServers.serverOf('https://192.168.1.2:12342/share/$token'), '192.168.1.2:12342');
    expect(TrustedServers.serverOf('https://home.example.com/share/$token#ali'), 'home.example.com:443');
    expect(TrustedServers.serverOf('http://192.168.1.2:12342/share/$token'), null);
    expect(TrustedServers.serverOf('https://provider.example.com/sub/$token'), null);
    expect(TrustedServers.serverOf('https://provider.example.com/share/short'), null);
    expect(TrustedServers.code('ab12cd34ef567890ffff'), 'AB12 CD34 EF56 7890');
  });

  test('the address for the internet is a public address or a name', () {
    expect(InternetAddressDialog.read(' https://home.example.com:8443/x '), 'home.example.com');
    expect(InternetAddressDialog.read('203.0.113.5'), '203.0.113.5');
    expect(InternetAddressDialog.read('not a host'), null);
    expect(InternetAddressDialog.read(''), null);
  });
}
