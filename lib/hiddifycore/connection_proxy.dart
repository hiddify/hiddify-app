import 'package:hiddify/singbox/model/singbox_config_enum.dart';
import 'package:hiddify/singbox/model/singbox_config_option.dart';
import 'package:hiddify/utils/platform_utils.dart';

/// The user the core's local ports ask for (hiddify-core config.ProxyUser).
const _proxyUser = 'hiddify';

/// How the core's downloads reach the running connection (FetchUrlRequest.proxy and .vpn), which
/// they try first, so they go where the user's other apps go (#2905).
typedef ConnectionRoute = ({String proxy, bool vpn});

/// Not connected: the core downloads on the device's own ways.
const ConnectionRoute noConnectionRoute = (proxy: '', vpn: false);

/// The [ConnectionRoute] of a connection run with [options].
///
/// - VPN mode (TUN, router mode): `vpn`. No local port is open there unless the user asked for it,
///   and the core goes through the VPN itself: through its engine on Android, where the VPN leaves
///   the app out, else through the TUN, the name asked of the VPN's DNS. While "Other traffic" is Block
///   the VPN refuses what comes by the TUN and no rule matches, the app's own downloads too, so where
///   the app is inside the VPN they go by the app's own port, which the core lets out (appProxyProvider).
/// - Proxy and system proxy mode: `proxy`, the local port (socks5://user:password@127.0.0.1:port),
///   as hiddify-core's proxyListeners opens it (v2/config/inbound_ports.go): with the secret only when
///   the user asked for it, never as the system proxy, and always on the LAN sharing port's number.
ConnectionRoute connectionRouteOf(SingboxConfigOption? options) {
  if (options == null) return noConnectionRoute;
  if (options.enableTun || options.routerMode) {
    if (options.defaultOutbound == DefaultOutbound.block && options.appProxyPort > 0 && !PlatformUtils.isAndroid) {
      final secret = Uri.encodeComponent(options.appProxySecret);
      return (proxy: 'socks5://$_proxyUser:$secret@127.0.0.1:${options.appProxyPort}', vpn: false);
    }
    return (proxy: '', vpn: true);
  }
  if (!options.enableMixedPort || options.mixedPort <= 0) return noConnectionRoute;
  final secret = localPortSecret(
    mixedPort: options.mixedPort,
    allowConnectionFromLan: options.allowConnectionFromLan && !options.panel.noProxy,
    lanSharingPort: options.lanSharingPort,
    lanSharingPassword: options.lanSharingPassword,
    localProxyAuth: options.localProxyAuth,
    systemProxy: options.setSystemProxy,
  );
  final credentials = secret.isEmpty ? '' : '$_proxyUser:${Uri.encodeComponent(secret)}@';
  return (proxy: 'socks5://${credentials}127.0.0.1:${options.mixedPort}', vpn: false);
}

/// The secret the core's local port (the mixed port) asks for, empty when it asks for none, as
/// hiddify-core's proxyListeners opens it (v2/config/inbound_ports.go): the LAN sharing password
/// always when LAN sharing by SOCKS and HTTP ([allowConnectionFromLan]) has the same port number, which takes the local one; else only when the
/// user asked for it (local-proxy-auth), and never as the system proxy.
String localPortSecret({
  required int mixedPort,
  required bool allowConnectionFromLan,
  required int lanSharingPort,
  required String lanSharingPassword,
  required bool localProxyAuth,
  required bool systemProxy,
}) {
  if (allowConnectionFromLan && lanSharingPort > 0 && lanSharingPort == mixedPort) return lanSharingPassword;
  return localProxyAuth && !systemProxy ? lanSharingPassword : '';
}
