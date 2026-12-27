import 'package:hiddify/features/profile/firefox/unsupported.dart'
    if (dart.library.ffi) 'package:hiddify/features/profile/firefox/native.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/utils/utils.dart';

abstract final class FirefoxVpn {
  static const subscription = 'firefox://subscription';
  static bool get supported => PlatformUtils.isAndroid || PlatformUtils.isMacOS;
  static bool matches(ProfileEntity profile) => profile is RemoteProfileEntity && profile.url == subscription;

  static Future<Map<String, dynamic>> call(String action, [Map<String, dynamic> args = const {}]) async {
    if (!supported) throw UnsupportedError('Firefox VPN');
    final response = await firefoxCall(action, args);
    if (response['error'] case final String code) throw StateError(code);
    return response;
  }

  static Future<String> download() async {
    final response = await call('subscribe');
    return response['body'] as String;
  }

  static Future<void>? _stopping;
  static bool _running = false;
  static bool get running => _running;

  static Future<void> start({required bool tunnel}) async {
    await _stopping;
    await call('start', {'Tunnel': tunnel});
    _running = true;
  }

  static Future<void> stop() {
    if (!_running) return Future.value();
    return _stopping ??= call('stop').then<void>((_) => _running = false).whenComplete(() => _stopping = null);
  }
}
