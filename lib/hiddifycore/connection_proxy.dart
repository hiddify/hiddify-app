import 'package:hiddify/singbox/model/singbox_config_option.dart';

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
///   the app out, else through the TUN, the name asked of the VPN's DNS.
/// - Proxy and system proxy mode: `proxy`, the local port (socks5://user:password@127.0.0.1:port),
///   as hiddify-core's proxyListeners opens it (v2/config/inbound_ports.go): with the secret only when
///   the user asked for it, never as the system proxy, and always on the LAN sharing port's number.
ConnectionRoute connectionRouteOf(SingboxConfigOption? options) {
  if (options == null) return noConnectionRoute;
  if (options.enableTun || options.routerMode) return (proxy: '', vpn: true);
  if (!options.enableMixedPort || options.mixedPort <= 0) return noConnectionRoute;
  final shared = options.allowConnectionFromLan && options.lanSharingPort > 0;
  final String secret;
  if (shared && options.lanSharingPort == options.mixedPort) {
    secret = options.lanSharingPassword;
  } else {
    secret = options.localProxyAuth && !options.setSystemProxy ? options.lanSharingPassword : '';
  }
  final credentials = secret.isEmpty ? '' : '$_proxyUser:${Uri.encodeComponent(secret)}@';
  return (proxy: 'socks5://${credentials}127.0.0.1:${options.mixedPort}', vpn: false);
}
