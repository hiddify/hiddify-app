import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/features/settings/data/app_proxy.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The app's own port in VPN mode (Android): a port another app took would fail every start, so a
/// free one takes its place before the connection starts.
void main() {
  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({'app_proxy_port': 28080, 'app_proxy_secret': 's'});
    prefs = await SharedPreferences.getInstance();
  });

  test('a free port is kept', () async {
    var moved = false;
    await moveAppProxyPortIfTaken(prefs, 28080, isFree: (_) async => true, onMoved: () => moved = true);
    expect(moved, isFalse);
    expect(prefs.getInt('app_proxy_port'), 28080);
  });

  test('a taken port moves to a free one; the secret stays', () async {
    final taken = {28080, 30000};
    final next = [30000, 31000].iterator;
    var moved = false;
    await moveAppProxyPortIfTaken(
      prefs,
      28080,
      isFree: (port) async => !taken.contains(port),
      onMoved: () => moved = true,
      nextPort: () => (next..moveNext()).current,
    );
    expect(moved, isTrue);
    expect(prefs.getInt('app_proxy_port'), 31000);
    expect(prefs.getString('app_proxy_secret'), 's');
  });

  test('no free port found: the port stays, for the core to report the failed bind', () async {
    var moved = false;
    await moveAppProxyPortIfTaken(
      prefs,
      28080,
      isFree: (_) async => false,
      onMoved: () => moved = true,
      nextPort: () => 30000,
    );
    expect(moved, isFalse);
    expect(prefs.getInt('app_proxy_port'), 28080);
  });
}
