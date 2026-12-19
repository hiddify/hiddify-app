import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/notification/in_app_notification_controller.dart';
import 'package:hiddify/features/connection/model/connection_status.dart';
import 'package:hiddify/features/connection/notifier/connection_notifier.dart';
import 'package:hiddify/features/proxy/data/proxy_data_providers.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/features/window/notifier/window_notifier.dart';
import 'package:hiddify/singbox/model/singbox_config_enum.dart';
import 'package:hiddify/utils/utils.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

/// What the desktop's own controls outside the window do: the tray menu, the global hotkeys and
/// the command line (`HiddifyCli app ...`). Each does what the same button in the app does, with
/// the same limits: the kill switch is stopped only by holding the home button, and keeps VPN mode.

final _log = appLogger('DesktopActions');

/// Why an action outside the window did not happen; null when it did.
typedef DesktopRefusal = String?;

/// Connects, or disconnects a running or starting connection. With the kill switch's hold to stop,
/// a disconnect only shows the window and says how to stop, and is refused.
Future<DesktopRefusal> toggleConnectionFromDesktop(Ref ref) async {
  final status = ref.read(connectionNotifierProvider).value;
  if (status != null && status is! Disconnected) return disconnectFromDesktop(ref);
  return connectFromDesktop(ref);
}

/// Connects, unless already connected or connecting.
Future<DesktopRefusal> connectFromDesktop(Ref ref) async {
  final status = await ref.read(connectionNotifierProvider.future);
  if (status is! Disconnected) return null;
  await ref.read(connectionNotifierProvider.notifier).toggleConnection();
  return null;
}

/// Disconnects, unless already disconnected; with the kill switch's hold to stop, refused.
Future<DesktopRefusal> disconnectFromDesktop(Ref ref) async {
  final status = await ref.read(connectionNotifierProvider.future);
  if (status is Disconnected || status is Disconnecting) return null;
  if (ref.read(ConfigOptions.killSwitchHoldToStop)) {
    final t = await ref.read(translationsProvider.future);
    await ref.read(windowNotifierProvider.notifier).show();
    ref.read(inAppNotificationControllerProvider).showInfoToast(t.pages.killSwitch.stopHint);
    return t.pages.killSwitch.stopHint;
  }
  await ref.read(connectionNotifierProvider.notifier).toggleConnection();
  return null;
}

/// Whether [mode] may be chosen now: the kill switch keeps VPN mode.
bool serviceModeAllowed(Ref ref, ServiceMode mode) =>
    !ref.read(ConfigOptions.killSwitch) || mode == ServiceMode.tun || mode == ServiceMode.router;

/// Changes the service mode; a running connection follows it (ConfigOptionNotifier).
Future<DesktopRefusal> setServiceModeFromDesktop(Ref ref, ServiceMode mode) async {
  if (!ServiceMode.choices.contains(mode)) return 'unsupported mode: ${mode.key}';
  if (!serviceModeAllowed(ref, mode)) {
    final t = await ref.read(translationsProvider.future);
    return t.desktopControl.killSwitchKeepsVpn;
  }
  _log.debug("switching service mode: [$mode]");
  await ref.read(ConfigOptions.serviceMode.notifier).update(mode);
  return null;
}

/// The next service mode among those this desktop offers and the kill switch allows, after the
/// current one; null when there is no other.
ServiceMode? nextServiceMode(ServiceMode current, List<ServiceMode> choices, bool Function(ServiceMode) allowed) {
  final usable = choices.where(allowed).toList();
  if (usable.isEmpty) return null;
  final at = usable.indexOf(current);
  final next = usable[(at + 1) % usable.length];
  return next == current ? null : next;
}

/// Switches to the next service mode ([nextServiceMode]).
Future<DesktopRefusal> cycleServiceModeFromDesktop(Ref ref) async {
  final next = nextServiceMode(
    ref.read(ConfigOptions.serviceMode),
    ServiceMode.choices,
    (mode) => serviceModeAllowed(ref, mode),
  );
  if (next == null) {
    final t = await ref.read(translationsProvider.future);
    return t.desktopControl.noOtherMode;
  }
  return setServiceModeFromDesktop(ref, next);
}

/// Selects proxy [outboundTag] in group [groupTag] of the running connection.
Future<DesktopRefusal> selectProxyFromDesktop(Ref ref, String groupTag, String outboundTag) =>
    ref.read(proxyRepositoryProvider).selectProxy(groupTag, outboundTag).match((err) {
      _log.warning("selecting [$outboundTag] in [$groupTag] failed", err);
      return '$err';
    }, (_) => null).run();

/// A shell whose command sets the proxy for the programs started from it.
enum TerminalShell { posix, powershell, cmd }

/// The local proxy port's address, when it is open: it listens in proxy and system proxy mode,
/// and in VPN mode only when the user asked for it (hiddify-core inbound_ports.go localPortOpen).
/// The kill switch keeps VPN mode whatever the setting says.
({int port, String? user, String? password})? localProxyEndpoint(Ref ref) {
  if (!ref.read(ConfigOptions.enableMixedPort)) return null;
  final mode = ref.read(ConfigOptions.killSwitch) ? ServiceMode.tun : ref.read(ConfigOptions.serviceMode);
  final vpn = mode == ServiceMode.tun || mode == ServiceMode.router;
  final port = ref.read(ConfigOptions.mixedPort);
  // the LAN sharing port on the same number takes the local one, and always asks for the secret
  // (hiddify-core proxyListeners; the same rule as connectionRouteOf)
  final lanPort = ref.read(ConfigOptions.lanSharingPort);
  final shared = ref.read(ConfigOptions.allowConnectionFromLan) && lanPort > 0 && lanPort == port;
  if (vpn && !shared && !ref.read(ConfigOptions.localProxyInVpn)) return null;
  // otherwise the port asks for the secret only when the user asked for it, and never as the system proxy
  final secret = ref.read(ConfigOptions.lanSharingPassword);
  final auth =
      secret.isNotEmpty && (shared || (ref.read(ConfigOptions.localProxyAuth) && mode != ServiceMode.systemProxy));
  return (
    port: port,
    user: auth ? 'hiddify' : null,
    password: auth ? secret : null,
  );
}

/// Percent-encodes [s] for the user-info part of a URL. [Uri.encodeComponent] leaves `! ' ( ) * ~`, which a shell
/// reads as syntax, so they are encoded too: what is left is safe unquoted in POSIX shells, PowerShell and cmd.
String _encodeSecret(String s) => Uri.encodeComponent(s).replaceAllMapped(
  RegExp(r"[!'()*~]"),
  (m) => '%${m[0]!.codeUnitAt(0).toRadixString(16).toUpperCase()}',
);

/// The command that sets the proxy in [shell] for the programs started from it, to the local
/// port [port] (HTTP, which curl, git, npm, pip and most others read from these variables).
String terminalProxyCommand(TerminalShell shell, int port, {String? user, String? password}) {
  final credentials = user == null ? '' : '${_encodeSecret(user)}:${_encodeSecret(password ?? '')}@';
  final http = 'http://${credentials}127.0.0.1:$port';
  final socks = 'socks5://${credentials}127.0.0.1:$port';
  const local = 'localhost,127.0.0.1,::1';
  return switch (shell) {
    TerminalShell.posix =>
      'export http_proxy=$http https_proxy=$http all_proxy=$socks '
          'HTTP_PROXY=$http HTTPS_PROXY=$http ALL_PROXY=$socks no_proxy=$local NO_PROXY=$local',
    TerminalShell.powershell =>
      '\$env:HTTP_PROXY="$http"; \$env:HTTPS_PROXY="$http"; \$env:ALL_PROXY="$socks"; \$env:NO_PROXY="$local"',
    TerminalShell.cmd => 'set "HTTP_PROXY=$http" & set "HTTPS_PROXY=$http" & set "ALL_PROXY=$socks" & set "NO_PROXY=$local"',
  };
}

/// The shells this desktop's terminal commands are offered for.
List<TerminalShell> terminalShells() =>
    PlatformUtils.isWindows ? const [TerminalShell.powershell, TerminalShell.cmd, TerminalShell.posix] : const [TerminalShell.posix];
