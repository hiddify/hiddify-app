import 'dart:async';

import 'package:flutter/services.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/model/constants.dart';
import 'package:hiddify/core/notification/in_app_notification_controller.dart';
import 'package:hiddify/core/router/go_router/go_router_notifier.dart';
import 'package:hiddify/features/connection/model/connection_status.dart';
import 'package:hiddify/features/connection/notifier/connection_notifier.dart';
import 'package:hiddify/features/desktop_control/desktop_actions.dart';
import 'package:hiddify/features/home_widget/home_widget_actions.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/profile/overview/profiles_notifier.dart';
import 'package:hiddify/features/proxy/active/active_proxy_notifier.dart';
import 'package:hiddify/features/proxy/model/proxy_entity.dart';
import 'package:hiddify/features/proxy/overview/proxies_overview_notifier.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/features/system_tray/desktop_status_badge.dart';
import 'package:hiddify/features/window/notifier/window_notifier.dart';
import 'package:hiddify/gen/assets.gen.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hiddify/singbox/model/singbox_config_enum.dart';
import 'package:hiddify/utils/utils.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:tray_manager/tray_manager.dart';
import 'package:window_manager/window_manager.dart';

part 'system_tray_notifier.g.dart';

@Riverpod(keepAlive: true)
class SystemTrayNotifier extends _$SystemTrayNotifier with TrayListener, AppLogger {
  bool listenerAdded = false;
  @override
  Future<void> build() async {
    assert(PlatformUtils.isDesktop);
    if (!listenerAdded) {
      trayManager.addListener(this);
      listenerAdded = true;
    }
    // Listened, not watched: a watched change only schedules a rebuild of this provider, and
    // Riverpod runs it from the app's next frame. A hidden window draws none, so after a silent
    // start the tray stayed on "Connecting" until the window was first shown (#2829). A listener
    // runs as soon as the value changes, frames or not.
    ref.listen(connectionNotifierProvider, (_, _) => _refreshLogged());
    ref.listen(
      activeProxyNotifierProvider.select((proxy) => proxy.value?.urlTestDelay ?? 0),
      (_, _) => _refreshLogged(),
    );
    ref.listen(translationsProvider, (_, _) => _refreshLogged());
    ref.listen(ConfigOptions.serviceMode, (_, _) => _refreshLogged());
    // the kill switch connects in VPN mode whatever the mode says, which the icon shows
    ref.listen(ConfigOptions.killSwitch, (_, _) => _refreshLogged());
    // the profiles and the proxies of the submenus; a change the menu does not show (a ping) sets
    // no new menu, as [_shownMenu] tells
    ref.listen(profilesNotifierProvider, (_, _) => _refreshLogged());
    // The proxies are the whole proxy list, decoded and sorted each time the core sends it (about
    // once a second while proxies are tested). Listened for good, it was kept for the app's whole
    // run, also with the window hidden and the proxies page closed. Only Linux needs it so: its
    // tray shows the menu set beforehand, with no event when it opens. Elsewhere the app opens the
    // menu itself and loads the proxies then ([onTrayIconRightMouseDown]).
    if (_proxiesFollowed) ref.listen(proxiesOverviewNotifierProvider, (_, _) => _refreshLogged());
    await _refresh();
  }

  /// Whether the menu follows the proxy list as it changes (see [build]).
  static bool get _proxiesFollowed => PlatformUtils.isLinux;

  /// The main group the menu's proxies submenu was made from: a proxy picked in the menu is picked
  /// in that group.
  OutboundGroup? _menuGroup;

  /// Whether [_loadProxies] listens to the proxy list now.
  bool _loadingProxies = false;

  /// Whether the app's own menu (Windows, macOS) is open, or its click on the way. The menu then
  /// stays as it is: a new one has new ids, so a click in the open one found no item, and it has no
  /// proxies, as [_loadProxies] is done.
  bool _menuHeld = false;
  Timer? _menuRelease;

  /// The system tells of a click just after the menu has closed.
  static const _clickWait = Duration(milliseconds: 500);

  /// Loads the proxy list for the menu about to open, and sets the menu with it. The list is
  /// listened to only meanwhile; the proxies notifier keeps it a little longer by itself.
  Future<void> _loadProxies() async {
    if (!(ref.read(connectionNotifierProvider).value?.isRunning ?? false)) return;
    _loadingProxies = true;
    final loaded = Completer<void>();
    final subscription = ref.listen(proxiesOverviewNotifierProvider, (_, next) {
      if (next.value != null && !loaded.isCompleted) loaded.complete();
    }, fireImmediately: true);
    try {
      // the menu opens without the proxies rather than wait long for a list that does not come
      await loaded.future.timeout(const Duration(seconds: 2), onTimeout: () {});
      await _refresh();
    } finally {
      _loadingProxies = false;
      subscription.close();
    }
  }

  // One update at a time, in order: the tray calls are asynchronous. A change that comes while one
  // runs is shown by one more run after it, with the values of that moment.
  Future<void>? _running;
  bool _stale = false;

  Future<void> _refresh() {
    _stale = true;
    return _running ??= _drain();
  }

  Future<void> _drain() async {
    try {
      while (_stale) {
        _stale = false;
        await _initializeTray();
      }
    } finally {
      _running = null;
      // a run that failed must not drop a change that came while it ran
      if (_stale) _refreshLogged();
    }
  }

  void _refreshLogged() {
    _refresh().catchError((Object e, StackTrace st) => loggy.error("[system tray] error", e, st));
  }

  // What the tray shows now, or was last asked to show. The active proxy changes many times a
  // minute while proxies are tested, and each run of [_initializeTray] used to load the icon
  // again, encode it and hand it, the tooltip and a new menu to the system, though nothing of
  // them had changed. Each is noted before its call, so a run that starts while the call is on
  // its way does not repeat it, and forgotten when the call fails, so the next run tries again.
  DesktopBadgeStatus? _shownBadge;
  (String, bool)? _shownIcon;
  String? _shownTooltip;
  String? _shownMenu;
  bool _badgeLabelCleared = false;

  Future<void> _initializeTray() async {
    // Read AsyncValues directly (not .future): after disconnect the proxy
    // provider used to error while still holding a previous delay, and awaiting
    // .future could leave the tray on the old green/error mark.
    final connection = ref.read(connectionNotifierProvider).value ?? const ConnectionStatus.disconnected();
    // the ping alone, which the tooltip shows: the rest of the active proxy is not the tray's
    final urlTestDelay = connection is Connected ? ref.read(activeProxyNotifierProvider).value?.urlTestDelay ?? 0 : 0;
    // Dock/taskbar/tray mark: none when disconnected, error while the core waits for a ping,
    // green once the core reports connected.
    final badge = switch (connection) {
      Connected() => DesktopBadgeStatus.ok,
      Waiting() || NoAvailableProxies() => DesktopBadgeStatus.error,
      _ => DesktopBadgeStatus.none,
    };
    // Update the Dock/taskbar mark before any other await so a cancelled rebuild
    // (or a slow tray API) cannot leave a green dot after disconnect.
    if (badge != _shownBadge) {
      _shownBadge = badge;
      await DesktopStatusBadge.setStatus(badge);
    }

    final t = await ref.read(translationsProvider.future);
    final serviceMode = ref.read(ConfigOptions.serviceMode);
    final shownMode = effectiveServiceMode(serviceMode, killSwitch: ref.read(ConfigOptions.killSwitch));

    final icon = (
      _trayIconPath(connection, badge: badge, mode: shownMode),
      // Template mode on macOS forces monochrome menu-bar tint and strips color.
      // Only use it for the idle (disconnected) icon.
      PlatformUtils.isMacOS && badge == DesktopBadgeStatus.none && connection is Disconnected,
    );
    if (icon != _shownIcon) {
      _shownIcon = icon;
      try {
        await trayManager.setIcon(icon.$1, isTemplate: icon.$2);
      } catch (_) {
        _shownIcon = null;
        rethrow;
      }
    }
    if (!PlatformUtils.isLinux) {
      if (PlatformUtils.isMacOS && !_badgeLabelCleared) {
        _badgeLabelCleared = true;
        windowManager.setBadgeLabel('');
      }
      final tooltip = trayTooltip(connection, urlTestDelay, t, badge: badge, mode: shownMode.presentShort(t));
      if (tooltip != _shownTooltip) {
        _shownTooltip = tooltip;
        try {
          await trayManager.setToolTip(tooltip);
        } catch (_) {
          _shownTooltip = null;
          rethrow;
        }
      }
    }
    final profiles = ref.read(profilesNotifierProvider).value ?? const <ProfileEntity>[];
    if (_menuHeld) return; // refreshed once it has closed ([onTrayIconRightMouseDown])
    // the main group, not the one the proxies page switched to (a routing rule's); read only while
    // the tray keeps the list (Linux, or a menu being opened): a read alone would start the whole
    // list's stream for nothing
    final proxies = connection.isRunning && (_proxiesFollowed || _loadingProxies)
        ? ref.read(proxiesOverviewNotifierProvider.notifier).mainGroup
        : null;
    _menuGroup = proxies;
    final menu = _trayMenu(connection, serviceMode, t, profiles: profiles, proxies: proxies);
    // what the menu says, which is all that tells two menus apart
    final menuText = _menuText(menu);
    if (menuText != _shownMenu) {
      _shownMenu = menuText;
      try {
        await trayManager.setContextMenu(menu);
      } catch (_) {
        _shownMenu = null;
        rethrow;
      }
    }
  }

  /// The labels, checks and disabled states of [menu], submenus too, as one string.
  static String _menuText(Menu menu) => (menu.items ?? const <MenuItem>[])
      .map((item) {
        final submenu = item.submenu == null ? '' : '{${_menuText(item.submenu!)}}';
        return '${item.type}|${item.key}|${item.label}|${item.checked}|${item.disabled}$submenu';
      })
      .join(';');

  Menu _trayMenu(
    ConnectionStatus connection,
    ServiceMode serviceMode,
    Translations t, {
    required List<ProfileEntity> profiles,
    required OutboundGroup? proxies,
  }) => Menu(
    items: [
      if (PlatformUtils.isLinux) ...[MenuItem(key: 'dashboard', label: t.common.dashboard), MenuItem.separator()],
      MenuItem(
        key: 'connection',
        label: switch (connection) {
          Disconnected() => t.connection.connect,
          Connecting() => t.connection.connecting,
          Connected() || Waiting() || NoAvailableProxies() => t.connection.disconnect,
          Disconnecting() => t.connection.disconnecting,
          HotReloading() => t.connection.hotReloading,
        },
        disabled: connection.isSwitching,
      ),
      if (profiles.length > 1)
        MenuItem.submenu(
          label: t.desktopControl.profiles,
          submenu: Menu(items: [...trayProfileItems(profiles)]),
        ),
      if (proxies != null && trayProxyItems(proxies, t).isNotEmpty)
        MenuItem.submenu(
          label: t.desktopControl.proxies,
          submenu: Menu(
            items: [
              ...trayProxyItems(proxies, t),
              if (_visibleProxies(proxies).length > trayProxyLimit) ...[
                MenuItem.separator(),
                MenuItem(key: _moreProxiesKey, label: t.desktopControl.moreProxies),
              ],
            ],
          ),
        ),
      MenuItem.submenu(
        label: t.pages.settings.inbound.serviceMode,
        icon: Assets.images.trayIconIco,
        submenu: Menu(
          items: [
            ...ServiceMode.choices.map(
              (e) => MenuItem.checkbox(checked: e == serviceMode, key: '$_modePrefix${e.name}', label: e.present(t)),
            ),
          ],
        ),
      ),
      if (terminalShells() case final shells when shells.length == 1)
        MenuItem(key: '$_copyPrefix${shells.single.name}', label: t.desktopControl.copyProxyCommand)
      else
        MenuItem.submenu(
          label: t.desktopControl.copyProxyCommand,
          submenu: Menu(
            items: [
              for (final shell in terminalShells())
                MenuItem(key: '$_copyPrefix${shell.name}', label: _shellLabel(shell, t)),
            ],
          ),
        ),
      MenuItem.separator(),
      MenuItem(key: 'quit', label: t.common.quit),
    ],
  );

  // Menu keys: a prefix tells what an item does, so a profile or proxy named like a fixed key
  // (or a mode) can not be taken for it.
  static const _profilePrefix = 'profile:';
  static const _proxyPrefix = 'proxy:';
  static const _modePrefix = 'mode:';
  static const _copyPrefix = 'copy:';
  static const _moreProxiesKey = 'more-proxies';

  /// At most this many proxies are in the tray's submenu; the others are on the proxies page.
  @visibleForTesting
  static const trayProxyLimit = 40;

  /// The profiles submenu: each profile, the active one checked.
  @visibleForTesting
  static List<MenuItem> trayProfileItems(List<ProfileEntity> profiles) => [
    for (final profile in profiles)
      MenuItem.checkbox(key: '$_profilePrefix${profile.id}', label: profile.name, checked: profile.active),
  ];

  static List<OutboundInfo> _visibleProxies(OutboundGroup group) => group.items.where((e) => e.isVisible).toList();

  /// The proxies submenu: the main group's proxies the proxies page shows, in its order, the
  /// selected one checked, at most [trayProxyLimit].
  @visibleForTesting
  static List<MenuItem> trayProxyItems(OutboundGroup group, TranslationsEn t) => [
    for (final proxy in _visibleProxies(group).take(trayProxyLimit))
      MenuItem.checkbox(
        key: '$_proxyPrefix${proxy.tag}',
        // as the proxies page names it: the core's own groups (lowest, balance) by their names
        label: proxy.displayName(t),
        checked: proxy.tag == group.selected,
      ),
  ];

  static String _shellLabel(TerminalShell shell, Translations t) => switch (shell) {
    TerminalShell.posix => t.desktopControl.shellPosix,
    TerminalShell.powershell => t.desktopControl.shellPowershell,
    TerminalShell.cmd => t.desktopControl.shellCmd,
  };

  /// The mode a connection runs in ([ServiceMode.effective]).
  @visibleForTesting
  static ServiceMode effectiveServiceMode(ServiceMode mode, {required bool killSwitch}) =>
      mode.effective(killSwitch: killSwitch);

  /// The connected icon of [mode] (#2916): the green Hi with the mode's letter in a badge at its
  /// top left, V (VPN), P (proxy), S (system proxy) or R (router). The color stays green: blue is
  /// the idle icon's.
  @visibleForTesting
  static String connectedIconPath(ServiceMode mode, {required bool isWindows}) {
    const images = Assets.images;
    return switch (mode) {
      ServiceMode.tun => isWindows ? images.trayIconConnectedVpnIco : images.trayIconConnectedVpnPng.path,
      ServiceMode.proxy => isWindows ? images.trayIconConnectedProxyIco : images.trayIconConnectedProxyPng.path,
      ServiceMode.systemProxy =>
        isWindows ? images.trayIconConnectedSystemProxyIco : images.trayIconConnectedSystemProxyPng.path,
      ServiceMode.router => isWindows ? images.trayIconConnectedRouterIco : images.trayIconConnectedRouterPng.path,
    };
  }

  /// Status-bar / system-tray icon for all desktops (macOS, Windows, Linux).
  ///
  /// When [badge] is ok, the connected icon of [mode] ([connectedIconPath]); red Hi when error
  /// (connected, no ping); idle theme icon when disconnected; red transitional while switching.
  String _trayIconPath(ConnectionStatus status, {required DesktopBadgeStatus badge, required ServiceMode mode}) {
    final isDarkMode = WidgetsBinding.instance.platformDispatcher.platformBrightness == Brightness.dark;
    const images = Assets.images;
    final isWindows = PlatformUtils.isWindows;
    switch (badge) {
      case DesktopBadgeStatus.ok:
        return connectedIconPath(mode, isWindows: isWindows);
      case DesktopBadgeStatus.error:
        return isWindows ? images.trayIconDisconnectedIco : images.trayIconDisconnectedPng.path;
      case DesktopBadgeStatus.none:
        break;
    }
    switch (status) {
      case Connecting():
      case Waiting():
      case NoAvailableProxies():
      case Disconnecting():
        return isWindows ? images.trayIconDisconnectedIco : images.trayIconDisconnectedPng.path;
      case Connected():
      case HotReloading():
      case Disconnected():
        // Light bar → darker glyph; dark bar → lighter glyph.
        return isWindows
            ? isDarkMode
                  ? images.trayIconIco
                  : images.trayIconDarkIco
            : isDarkMode
            ? images.trayIconPng.path
            : images.trayIconDarkPng.path;
    }
  }

  /// The tooltip: the status, and once connected the [mode] (its short name) and the ping, so the
  /// mode can be read without telling the icon's colors apart.
  @visibleForTesting
  static String trayTooltip(
    ConnectionStatus connection,
    int urlTestDelay,
    Translations t, {
    required DesktopBadgeStatus badge,
    required String mode,
  }) {
    final r = "${Constants.appName} - ${connection.present(t)}";
    if (badge == DesktopBadgeStatus.ok) {
      return '$r ($mode) : ${urlTestDelay}ms';
    }
    return r;
  }

  @override
  Future<void> onTrayMenuItemClick(MenuItem menuItem) async {
    // if (menuItem.key == 'dashboard') {
    //   await ref.read(windowNotifierProvider.notifier).open();
    // }
    final key = menuItem.key ?? '';
    if (key == 'dashboard') {
      await ref.read(windowNotifierProvider.notifier).show();
    } else if (key == 'connection') {
      // with the kill switch on, only holding the home button stops the connection
      await toggleConnectionFromDesktop(ref);
    } else if (key == 'quit') {
      await ref.read(windowNotifierProvider.notifier).exit();
    } else if (key == _moreProxiesKey) {
      await ref.read(windowNotifierProvider.notifier).show();
      ref.read(goRouterNotiferProvider).go('/home/proxies');
    } else if (key.startsWith(_profilePrefix)) {
      // a running connection follows the active profile (ConnectionNotifier)
      await selectProfile(ref.read, key.substring(_profilePrefix.length));
    } else if (key.startsWith(_proxyPrefix)) {
      final group = _menuGroup;
      if (group == null) return;
      final refusal = await selectProxyFromDesktop(ref, group.tag, key.substring(_proxyPrefix.length));
      if (refusal != null) {
        final t = await ref.read(translationsProvider.future);
        ref.read(inAppNotificationControllerProvider).showErrorToast(t.pages.proxies.switchFailed);
      }
    } else if (key.startsWith(_modePrefix)) {
      final mode = ServiceMode.values.asNameMap()[key.substring(_modePrefix.length)];
      // the kill switch keeps VPN mode
      if (mode != null) await setServiceModeFromDesktop(ref, mode);
    } else if (key.startsWith(_copyPrefix)) {
      final shell = TerminalShell.values.asNameMap()[key.substring(_copyPrefix.length)];
      if (shell != null) await _copyProxyCommand(shell);
    }
  }

  /// Copies the command that points a terminal's programs at the local proxy port, or says how to
  /// open the port when it is closed (VPN mode).
  Future<void> _copyProxyCommand(TerminalShell shell) async {
    final t = await ref.read(translationsProvider.future);
    final notifications = ref.read(inAppNotificationControllerProvider);
    final endpoint = localProxyEndpoint(ref);
    if (endpoint == null) {
      await ref.read(windowNotifierProvider.notifier).show();
      notifications.showInfoToast(t.desktopControl.localPortClosed);
      return;
    }
    await Clipboard.setData(
      ClipboardData(
        text: terminalProxyCommand(shell, endpoint.port, user: endpoint.user, password: endpoint.password),
      ),
    );
    notifications.showSuccessToast(t.desktopControl.proxyCommandCopied);
  }

  @override
  Future<void> onTrayIconMouseDown() async {
    // if (PlatformUtils.isMacOS) {
    //   await trayManager.popUpContextMenu();
    // } else {
    //   await ref.read(windowNotifierProvider.notifier).hideOrShow();
    // }
    await ref.read(windowNotifierProvider.notifier).showOrHide();
  }

  @override
  Future<void> onTrayIconRightMouseDown() async {
    // Windows sends keys to a tray menu only when its owner is the foreground window. Without
    // that, a menu opened from the keyboard (Win+B, then Shift+F10 or the menu key) left the
    // focus on the taskbar: the arrow keys moved between tray icons and closed the menu, and a
    // click elsewhere did not close it (#2570). tray_manager 0.5 activates the window only when
    // asked; later versions always do, but need a newer Flutter.
    _menuRelease?.cancel();
    _menuHeld = false;
    if (!_proxiesFollowed) await _loadProxies();
    _menuHeld = true;
    try {
      // returns once the menu has closed
      // ignore: deprecated_member_use
      await trayManager.popUpContextMenu(bringAppToFront: PlatformUtils.isWindows);
    } finally {
      _menuRelease?.cancel();
      _menuRelease = Timer(_clickWait, () {
        _menuHeld = false;
        _refreshLogged();
      });
    }
  }
}

// @Riverpod(keepAlive: true)
// class SystemTrayNotifier extends _$SystemTrayNotifier with AppLogger {
//   @override
//   Future<void> build() async {
//     if (!PlatformUtils.isDesktop) return;

//     final activeProxy = await ref.watch(activeProxyNotifierProvider.future);
//     final delay = activeProxy.urlTestDelay;
//     final newConnectionStatus = delay > 0 && delay < 65000;
//     ConnectionStatus connection;
//     try {
//       connection = await ref.watch(connectionNotifierProvider.future);
//     } catch (e) {
//       loggy.warning("error getting connection status", e);
//       connection = const ConnectionStatus.disconnected();
//     }

//     final t = await ref.watch(translationsProvider.future);

//     var tooltip = Constants.appName;
//     final serviceMode = ref.watch(ConfigOptions.serviceMode);
//     if (connection is Disconnected) {
//       setIcon(connection);
//     } else if (newConnectionStatus) {
//       setIcon(const Connected());
//       tooltip = "$tooltip - ${connection.present(t)}";
//       if (newConnectionStatus) {
//         tooltip = "$tooltip : ${delay}ms";
//       } else {
//         tooltip = "$tooltip : -";
//       }
//       // else if (delay>1000)
//       //   SystemTrayNotifier.setIcon(timeout ? Disconnecting() : Connecting());
//     } else {
//       setIcon(const Disconnecting());
//       tooltip = "$tooltip - ${connection.present(t)}";
//     }
//     if (PlatformUtils.isMacOS) {
//       windowManager.setBadgeLabel("${delay}ms");
//     }
//     if (!PlatformUtils.isLinux) await trayManager.setToolTip(tooltip);

//     // final destinations = <(String label, String location)>[
//     //   (t.home.pageTitle, const HomeRoute().location),
//     //   (t.proxies.pageTitle, const ProfilesOverviewRoute().location),
//     //   (t.logs.title, const LogsOverviewRoute().location),
//     //   // (t.settings.pageTitle, const SettingsRoute().location),
//     //   (t.about.pageTitle, const AboutRoute().location),
//     // ];

//     // loggy.debug('updating system tray');

//     final menu = Menu(
//       items: [
//         MenuItem(
//           label: t.tray.dashboard,
//           onClick: (_) async {
//             await ref.read(windowNotifierProvider.notifier).open();
//           },
//         ),
//         MenuItem.separator(),
//         MenuItem.checkbox(
//           label: switch (connection) {
//             Disconnected() => t.tray.status.connect,
//             Connecting() => t.tray.status.connecting,
//             Connected() => t.tray.status.disconnect,
//             Disconnecting() => t.tray.status.disconnecting,
//           },
//           // checked: connection.isConnected,
//           checked: false,
//           disabled: connection.isSwitching,
//           onClick: (_) async {
//            await ref.read(connectionNotifierProvider.notifier).toggleConnection();
//          },
//        ),
//         MenuItem.separator(),
//         MenuItem(
//           label: t.config.serviceMode,
//           icon: Assets.images.trayIconIco,
//           disabled: true,
//         ),

//         ...ServiceMode.values.map(
//           (e) => MenuItem.checkbox(
//             checked: e == serviceMode,
//             key: e.name,
//             label: e.present(t),
//             onClick: (menuItem) async {
//               final newMode = ServiceMode.values.byName(menuItem.key!);
//               loggy.debug("switching service mode: [$newMode]");
//               await ref.read(ConfigOptions.serviceMode.notifier).update(newMode);
//             },
//           ),
//         ),

//         // MenuItem.submenu(
//         //   label: t.tray.open,
//         //   submenu: Menu(
//         //     items: [
//         //       ...destinations.map(
//         //         (e) => MenuItem(
//         //           label: e.$1,
//         //           onClick: (_) async {
//         //             await ref.read(windowNotifierProvider.notifier).open();
//         //             ref.read(routerProvider).go(e.$2);
//         //           },
//         //         ),
//         //       ),
//         //     ],
//         //   ),
//         // ),
//         MenuItem.separator(),
//         MenuItem(
//           label: t.tray.quit,
//           onClick: (_) async {
//             return ref.read(windowNotifierProvider.notifier).quit();
//           },
//         ),
//       ],
//     );

//     await trayManager.setContextMenu(menu);
//   }

//   static void setIcon(ConnectionStatus status) {
//     if (!PlatformUtils.isDesktop) return;
//     trayManager
//         .setIcon(
//           _trayIconPath(status),
//           isTemplate: PlatformUtils.isMacOS,
//         )
//         .asStream();
//   }

//   static String _trayIconPath(ConnectionStatus status) {
//     if (PlatformUtils.isWindows) {
//       final Brightness brightness = WidgetsBinding.instance.platformDispatcher.platformBrightness;
//       final isDarkMode = brightness == Brightness.dark;
//       switch (status) {
//         case Connected():
//           return Assets.images.trayIconConnectedIco;
//         case Connecting():
//           return Assets.images.trayIconDisconnectedIco;
//         case Disconnecting():
//           return Assets.images.trayIconDisconnectedIco;
//         case Disconnected():
//           if (isDarkMode) {
//             return Assets.images.trayIconIco;
//           } else {
//             return Assets.images.trayIconDarkIco;
//           }
//       }
//     }
//     // const isDarkMode = false;
//     switch (status) {
//       case Connected():
//         return Assets.images.trayIconConnectedPng.path;
//       case Connecting():
//         return Assets.images.trayIconDisconnectedPng.path;
//       case Disconnecting():
//         return Assets.images.trayIconDisconnectedPng.path;
//       case Disconnected():
//         // if (isDarkMode) {
//         //   return Assets.images.trayIconDarkPng.path;
//         // } else {
//         //   return Assets.images.trayIconPng.path;
//         // }
//         return Assets.images.trayIconPng.path;
//     }
//     // return Assets.images.trayIconPng.path;
//   }
// }
