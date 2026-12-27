import 'dart:async';
import 'dart:math';

import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/core/utils/proxy_secret.dart';
import 'package:hiddify/hiddifycore/core_interface/core_ports.dart';
import 'package:hiddify/utils/custom_loggers.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The app's own port into the core in VPN mode (`app-proxy-port` and `app-proxy-secret`,
/// hiddify-core HiddifyOptions.AppProxyPort): a mixed port on loopback that always asks for its
/// secret. Android leaves the app outside its own VPN, so what the app checks itself (the leak test)
/// goes through the core by this port, without opening the user's local port to every other app.
/// Elsewhere the options have it only while "Other traffic" is Block (ConfigOptions.defaultOutbound):
/// the app is inside the VPN there, which would refuse its downloads as those of any app
/// (connectionRouteOf).
typedef AppProxy = ({int port, String secret});

const _portKey = 'app_proxy_port';
const _secretKey = 'app_proxy_secret';

final _logger = appLogger('AppProxy');

/// A new port for the [AppProxy], out of the ranges the app's own ports use (12334…, 16756,
/// 17078…18021).
int _randomPort() => 20000 + Random.secure().nextInt(20000);

/// The [AppProxy]: made once and kept, so the options of a running connection do
/// not change when the app starts again. [ensureAppProxyPortFree] moves it before a connection
/// when another app took its port.
final appProxyProvider = Provider<AppProxy>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider).requireValue;
  final port = prefs.getInt(_portKey) ?? 0;
  final secret = prefs.getString(_secretKey) ?? '';
  if (port > 0 && secret.isNotEmpty) return (port: port, secret: secret);
  final made = (port: _randomPort(), secret: generateProxySecret(length: 24));
  // the cache holds them at once; they reach the disk a moment later
  unawaited(prefs.setInt(_portKey, made.port));
  unawaited(prefs.setString(_secretKey, made.secret));
  return made;
});

/// Before a connection starts (the core is not running, so nothing of ours holds the port): when
/// another app listens on the [AppProxy]'s port, the core could not open it and the whole start
/// would fail, on every start, so a free port takes its place. The secret stays.
Future<void> ensureAppProxyPortFree(Ref ref) async {
  final appProxy = ref.read(appProxyProvider);
  await moveAppProxyPortIfTaken(
    ref.read(sharedPreferencesProvider).requireValue,
    appProxy.port,
    isFree: CorePorts.isFree,
    onMoved: () => ref.invalidate(appProxyProvider),
  );
}

/// [ensureAppProxyPortFree]'s work, apart for the tests: a few random ports are tried for a free one.
Future<void> moveAppProxyPortIfTaken(
  SharedPreferences prefs,
  int port, {
  required Future<bool> Function(int port) isFree,
  required void Function() onMoved,
  int Function() nextPort = _randomPort,
}) async {
  if (await isFree(port)) return;
  for (var i = 0; i < 8; i++) {
    final candidate = nextPort();
    if (candidate == port || !await isFree(candidate)) continue;
    _logger.info('the app port $port is taken by another app; using $candidate');
    await prefs.setInt(_portKey, candidate);
    onMoved();
    return;
  }
  // every port tried was taken: the core reports the failed bind
  _logger.warning('the app port $port is taken by another app, and no free port was found');
}
