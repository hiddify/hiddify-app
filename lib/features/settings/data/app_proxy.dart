import 'dart:async';
import 'dart:math';

import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/core/utils/proxy_secret.dart';
import 'package:hiddify/utils/platform_utils.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

/// The app's own port into the core in VPN mode (`app-proxy-port` and `app-proxy-secret`,
/// hiddify-core HiddifyOptions.AppProxyPort): a mixed port on loopback that always asks for its
/// secret. Android leaves the app outside its own VPN, so what the app checks itself (the leak test)
/// goes through the core by this port, without opening the user's local port to every other app.
typedef AppProxy = ({int port, String secret});

const _portKey = 'app_proxy_port';
const _secretKey = 'app_proxy_secret';

/// The [AppProxy], on Android only: made once and kept, so the options of a running connection do
/// not change when the app starts again. The port is out of the ranges the app's own ports use
/// (12334…, 16756, 17078…18021).
final appProxyProvider = Provider<AppProxy?>((ref) {
  if (!PlatformUtils.isAndroid) return null;
  final prefs = ref.watch(sharedPreferencesProvider).requireValue;
  final port = prefs.getInt(_portKey) ?? 0;
  final secret = prefs.getString(_secretKey) ?? '';
  if (port > 0 && secret.isNotEmpty) return (port: port, secret: secret);
  final made = (port: 20000 + Random.secure().nextInt(20000), secret: generateProxySecret(length: 24));
  // the cache holds them at once; they reach the disk a moment later
  unawaited(prefs.setInt(_portKey, made.port));
  unawaited(prefs.setString(_secretKey, made.secret));
  return made;
});
