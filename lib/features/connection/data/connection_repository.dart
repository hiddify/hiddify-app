import 'dart:convert';

import 'package:fpdart/fpdart.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/model/directories.dart';
import 'package:hiddify/core/model/environment.dart';
import 'package:hiddify/core/notification/in_app_notification_controller.dart';
import 'package:hiddify/core/router/dialog/dialog_notifier.dart';
import 'package:hiddify/core/router/dialog/widgets/admin_bg_service_dialogs.dart';
import 'package:hiddify/core/utils/exception_handler.dart';
import 'package:hiddify/features/chain/notifier/chain_hop_filters.dart';
import 'package:hiddify/features/connection/model/connection_failure.dart';
import 'package:hiddify/features/connection/model/connection_status.dart';
import 'package:hiddify/features/panel/notifier/panel_notifier.dart';
import 'package:hiddify/features/profile/data/profile_data_providers.dart';
import 'package:hiddify/features/profile/data/profile_path_resolver.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/route_rules/model/rule_dns.dart';
import 'package:hiddify/features/settings/data/app_proxy.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/hiddifycore/core_interface/admin_permission_refused.dart';
import 'package:hiddify/hiddifycore/core_interface/core_interface_desktop_tun.dart'
    if (dart.library.js_interop) 'package:hiddify/hiddifycore/core_interface/core_interface_native_web.dart';
import 'package:hiddify/hiddifycore/core_interface/core_interface_macos.dart'
    if (dart.library.js_interop) 'package:hiddify/hiddifycore/core_interface/core_interface_native_web.dart';
import 'package:hiddify/hiddifycore/generated/v2/config/route_rule.pb.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pbenum.dart' as hcore;
import 'package:hiddify/hiddifycore/hiddify_core_service.dart';
import 'package:hiddify/singbox/model/core_status.dart';
import 'package:hiddify/singbox/model/singbox_config_enum.dart';
import 'package:hiddify/singbox/model/singbox_config_option.dart';
import 'package:hiddify/utils/utils.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:meta/meta.dart';

abstract interface class ConnectionRepository {
  SingboxConfigOption? get configOptionsSnapshot;

  TaskEither<ConnectionFailure, Unit> setup();
  Stream<ConnectionStatus> watchConnectionStatus();

  /// Whether the core is applying a new config without a restart; the connection stays up
  /// (watchConnectionStatus keeps reporting it as connected).
  TaskEither<ConnectionFailure, Unit> connect(ProfileEntity activeProfile, bool disableMemoryLimit);
  /// [byUser] false when the app connects again right after: the kill switch's firewall stays.
  TaskEither<ConnectionFailure, Unit> disconnect({bool byUser = true});

  /// Removes the kill switch's firewall that a stop of the app's own left in place; nothing where there is none.
  Future<void> releaseKillSwitch();
  TaskEither<ConnectionFailure, Unit> reconnect(
    ProfileEntity activeProfile,
    bool disableMemoryLimit, {
    bool restart = false,
  });
}

class ConnectionRepositoryImpl with ExceptionHandler, InfraLogger implements ConnectionRepository {
  ConnectionRepositoryImpl({
    required this.ref,
    required this.directories,
    required this.singbox,
    required this.configOptionRepository,
    required this.profilePathResolver,
  });

  final Ref ref;

  final Directories directories;
  final HiddifyCoreService singbox;

  final ConfigOptionRepository configOptionRepository;
  final ProfilePathResolver profilePathResolver;

  SingboxConfigOption? _configOptionsSnapshot;
  @override
  SingboxConfigOption? get configOptionsSnapshot => _configOptionsSnapshot;

  bool _initialized = false;

  @override
  TaskEither<ConnectionFailure, Unit> setup() {
    if (_initialized) return TaskEither.of(unit);
    return exceptionHandler(() {
      loggy.debug("setting up singbox");

      return singbox
          .setup()
          .map((r) {
            _initialized = true;
            return r;
          })
          .mapLeft(UnexpectedConnectionFailure.new)
          .run();
    }, UnexpectedConnectionFailure.new);
  }

  @override
  Stream<ConnectionStatus> watchConnectionStatus() {
    return singbox.watchStatus().map(
      (event) => switch (event) {
        CoreStopped() => Disconnected(event.getCoreAlert()),
        CoreStarting() => const Connecting(),
        CoreWaiting() => const Waiting(),
        CoreNoAvailableProxies(:final forwardingAdapter) => NoAvailableProxies(forwardingAdapter: forwardingAdapter),
        CoreStarted() => const Connected(),
        CoreStopping() => const Disconnecting(),
        CoreHotReloading() => const HotReloading(),
      },
    );
  }

  /// Set while a connect runs: the VPN choice dialog was shown, and then the administrator prompt
  /// was refused or the user stopped waiting for it.
  var _vpnChoiceShown = false;
  var _adminRefused = false;

  /// Connects; when the user agreed to VPN mode in the choice dialog but then refused the
  /// administrator prompt (or stopped waiting for it), the choice is offered again instead of an
  /// error, so they can try again or switch to system proxy mode.
  @override
  TaskEither<ConnectionFailure, Unit> connect(ProfileEntity activeProfile, bool disableMemoryLimit) =>
      TaskEither(() => _connectSince(activeProfile, disableMemoryLimit, singbox.stopRequests).run());

  /// [connect], which any stop after the first [stops] of them ends.
  TaskEither<ConnectionFailure, Unit> _connectSince(ProfileEntity activeProfile, bool disableMemoryLimit, int stops) =>
      setup().flatMap(
        (_) => TaskEither(() async {
          while (true) {
            _vpnChoiceShown = false;
            _adminRefused = false;
            final result = await _connectWith(activeProfile, disableMemoryLimit, stops).run();
            if (result.isRight() || !_vpnChoiceShown || !_adminRefused) return result;
            loggy.info("administrator permission was not given, offering the choice again");
          }
        }),
      );

  /// Stops the connection and makes it again, unless it was stopped more than the first [stops] times and this
  /// once: the user may turn the VPN off while this stop runs, and it then stays off.
  TaskEither<ConnectionFailure, Unit> _startAnew(
    ProfileEntity activeProfile,
    bool disableMemoryLimit,
    int stops, {
    required bool byUser,
  }) => disconnect(byUser: byUser).flatMap((_) => _connectSince(activeProfile, disableMemoryLimit, stops + 1));

  /// [step], unless the connection was stopped since [stops]: what the user asked for is done then.
  TaskEither<ConnectionFailure, Unit> _unlessStopped(int stops, TaskEither<ConnectionFailure, Unit> Function() step) {
    if (singbox.stopRequests == stops) return step();
    loggy.info("stopped while it connected, not going on");
    return TaskEither.of(unit);
  }

  TaskEither<ConnectionFailure, Unit> _connectWith(ProfileEntity activeProfile, bool disableMemoryLimit, int stops) =>
      TaskEither<ConnectionFailure, Unit>.tryCatch(() async {
        // Android: the app's own port must be free, or the core fails the whole start
        await ensureAppProxyPortFree(ref);
        return unit;
      }, ConnectionFailure.unexpected).flatMap((_) => applyConfigOption(activeProfile)).flatMap(
        (_) => _unlessStopped(
          stops,
          () =>
            TaskEither.tryCatch(() async {
              await _prepareAdminBgService(activeProfile);
              return unit;
            }, (err, st) => err is ConnectionFailure ? err : ConnectionFailure.unexpected(err, st)).flatMap(
              (_) => _unlessStopped(
                stops,
                () => singbox.start(
                  profilePathResolver.file(activeProfile.id).path,
                  activeProfile.name,
                  disableMemoryLimit,
                ),
              ),
            ),
        ),
      );

  /// Modes A/B/C: ask fg core (Win/Linux) or native tunnel-service status (macOS), show consent.
  Future<void> _prepareAdminBgService(ProfileEntity profile) async {
    final options = _configOptionsSnapshot;
    if (options == null) return;

    if (PlatformUtils.isMacOS) {
      await _prepareMacosAdminBgService(profile, options);
      return;
    }
    if (!PlatformUtils.isWindows && !PlatformUtils.isLinux) return;
    final core = singbox.core;
    if (core is! CoreInterfaceDesktopTun) return;

    final pref = profile.userOverride?.adminPreference ?? UserAdminPreference.unset;
    final serviceMode = _serviceMode(options);

    final decision = await core.needAdminBgService(
      serviceMode: serviceMode,
      settingsJson: jsonEncode(options.toJson()),
      adminPreference: switch (pref) {
        UserAdminPreference.unset => hcore.AdminPreference.ADMIN_PREFERENCE_UNSET,
        UserAdminPreference.preferAdmin => hcore.AdminPreference.ADMIN_PREFERENCE_PREFER_ADMIN,
        UserAdminPreference.preferNoAdmin => hcore.AdminPreference.ADMIN_PREFERENCE_PREFER_NO_ADMIN,
      },
    );

    final dialogs = ref.read(dialogNotifierProvider.notifier);
    var useAdminBg = false;
    var stripPrivileged = false;
    var needsElevation = false;

    switch (decision.decision) {
      case hcore.AdminBgServiceDecision.ADMIN_BG_SERVICE_NO:
        useAdminBg = false;
        // preferNoAdmin already decided in Go; still strip privileged features for this run.
        if (pref == UserAdminPreference.preferNoAdmin && decision.adminNeededProxies.isNotEmpty) {
          stripPrivileged = true;
        }
      case hcore.AdminBgServiceDecision.ADMIN_BG_SERVICE_ALREADY_CONNECTED:
        useAdminBg = true;
      // an app that runs as administrator, for the kill switch's firewall: no prompt comes, and there
      // is no other mode to offer
      case hcore.AdminBgServiceDecision.ADMIN_BG_SERVICE_NEEDS_ADMIN when await core.isPrivileged():
        useAdminBg = true;
      case hcore.AdminBgServiceDecision.ADMIN_BG_SERVICE_NEEDS_ADMIN:
        // Router mode turns the TUN on too, but its choice was made in settings: it has no system
        // proxy to fall back to, so the choice is not offered, only the prompt. VPN mode is offered
        // next to the system proxy where the desktop can set it, and next to router mode on Linux
        // where the kernel has nftables (ServiceMode.choices); with neither, only the prompt.
        // the kill switch keeps VPN mode: the system proxy is not offered in its place
        final systemProxy =
            ServiceMode.choices.contains(ServiceMode.systemProxy) && !ref.read(ConfigOptions.killSwitch);
        final router = PlatformUtils.isLinux && ServiceMode.choices.contains(ServiceMode.router);
        if (options.enableTun && !options.routerMode && (systemProxy || router) && pref == UserAdminPreference.unset) {
          final choice = await dialogs.showVpnAdminBgService(systemProxy: systemProxy, router: router);
          _vpnChoiceShown = true;
          if (choice == VpnAdminBgDialogResult.switchToSystemProxy) {
            return _switchToSystemProxy(profile);
          }
          if (choice == VpnAdminBgDialogResult.switchToRouter) return _switchToRouter(profile);
          if (choice != VpnAdminBgDialogResult.connectWithAdmin) {
            throw const ConnectionFailure.missingPrivilege();
          }
        }
        useAdminBg = true;
        needsElevation = true;
      case hcore.AdminBgServiceDecision.ADMIN_BG_SERVICE_OPTIONAL_PROXY_NEED_ADMIN:
        final (choice, neverAsk) = await dialogs.showProxyAdminBgService(proxies: decision.adminNeededProxies);
        if (choice == ProxyAdminBgDialogResult.cancel) {
          throw const ConnectionFailure.missingPrivilege();
        }
        if (choice == ProxyAdminBgDialogResult.runAsAdmin) {
          useAdminBg = true;
          needsElevation = true;
          if (neverAsk) {
            await _persistAdminPreference(profile, UserAdminPreference.preferAdmin);
          }
        } else {
          stripPrivileged = true;
          if (neverAsk) {
            await _persistAdminPreference(profile, UserAdminPreference.preferNoAdmin);
          }
        }
      default:
        useAdminBg = false;
    }

    core.useAdminBgService = useAdminBg;
    // the waiting dialog belongs to VPN mode only; a proxy mode that needs the service just shows
    // the system's own prompt
    core.wrapAdminElevation = needsElevation && options.enableTun
        ? (work) async {
            try {
              final ok = await dialogs.runWhileVpnAdminWaiting(work);
              if (!ok) _adminRefused = true;
              return ok;
            } on AdminPermissionRefused {
              _adminRefused = true;
              rethrow;
            }
          }
        : null;

    if (stripPrivileged) {
      // the privileged features: the mixed SNI case and the SNI spoof with raw packets (not
      // fake-ttl and embed, which need no rights)
      final tricks = options.tlsTricks;
      final stripped = options.copyWith(
        tlsTricks: tricks.copyWith(
          mixedSniCase: false,
          spoofSni: ConfigOptions.tlsSpoofNeedsAdmin(tricks.spoofMethod) ? "" : tricks.spoofSni,
        ),
      );
      _configOptionsSnapshot = stripped;
      final optionsResult = await singbox.changeOptions(await withChainProfileContent(stripped)).run();
      optionsResult.match((error) => throw ConnectionFailure.unexpected(error), (_) {});
    } else if (useAdminBg) {
      // Re-apply so setOptions sees useAdminBgService. The snapshot has no chain profile content (it
      // is compared with the settings), and the service can not read the app's configs folder.
      final optionsResult = await singbox.changeOptions(await withChainProfileContent(options)).run();
      optionsResult.match((error) => throw ConnectionFailure.unexpected(error), (_) {});
    }
  }

  /// macOS unsigned builds: root TunnelService / admin_bgservice. Consent before the password prompt.
  Future<void> _prepareMacosAdminBgService(ProfileEntity profile, SingboxConfigOption options) async {
    final core = singbox.core;
    if (core is! CoreInterfaceMacOS) return;
    // the App Store build never asks for root, whatever the native side reports
    if (Release.read() == Release.appStore) return;
    // Network Extension builds do not use the admin password install path.
    if (!core.tunnelServiceAvailable || !options.enableTun) return;

    final dialogs = ref.read(dialogNotifierProvider.notifier);
    final pref = profile.userOverride?.adminPreference ?? UserAdminPreference.unset;

    if (core.tunnelServiceReady) return;

    // Refusing the password prompt, or stopping the wait for it, goes back to the choice.
    while (true) {
      if (pref == UserAdminPreference.unset) {
        // the kill switch keeps VPN mode: the system proxy is not offered in its place
        final choice = await dialogs.showVpnAdminBgService(systemProxy: !ref.read(ConfigOptions.killSwitch));
        if (choice == VpnAdminBgDialogResult.switchToSystemProxy) return _switchToSystemProxy(profile);
        if (choice != VpnAdminBgDialogResult.connectWithAdmin) {
          throw const ConnectionFailure.missingPrivilege();
        }
      }
      if (await _installMacosAdminBgService(core, dialogs)) return;
      // no choice to go back to: the profile always asks for administrator permission
      if (pref != UserAdminPreference.unset) throw const ConnectionFailure.missingPrivilege();
      loggy.info("administrator permission was not given, offering the choice again");
    }
  }

  /// Installs the macOS tunnel service behind the password prompt: true once installed, false when
  /// the user refused the prompt or stopped waiting for it.
  Future<bool> _installMacosAdminBgService(CoreInterfaceMacOS core, DialogNotifier dialogs) async {
    try {
      if (await dialogs.runWhileVpnAdminWaiting(core.installAdminBgService())) return true;
      try {
        await core.stop(byUser: true);
      } catch (_) {}
      return false;
    } catch (error) {
      final message = error.toString().toLowerCase();
      if (message.contains('cancel') || message.contains('permission') || message.contains('denied')) return false;
      throw ConnectionFailure.unexpected(error);
    }
  }

  /// The user chose the system proxy over asking for an administrator: it becomes the service mode,
  /// and this connect goes on in it. The connection is not running yet, so the change starts no
  /// reconnect of its own.
  Future<void> _switchToSystemProxy(ProfileEntity profile) async {
    loggy.info("switching to system proxy mode instead of asking for administrator");
    await ref.read(ConfigOptions.serviceMode.notifier).update(ServiceMode.systemProxy);
    (await applyConfigOption(profile).run()).match((failure) => throw failure, (_) {});
    final t = ref.read(translationsProvider).requireValue;
    ref.read(inAppNotificationControllerProvider).showInfoToast(t.dialogs.adminBgService.vpnNeedsAdmin.switched);
    await _prepareAdminBgService(profile);
  }

  /// The user chose router mode in the VPN question: it becomes the service mode, and this connect
  /// goes on in it, through the administrator prompt router mode needs as VPN mode does.
  Future<void> _switchToRouter(ProfileEntity profile) async {
    loggy.info("switching to router mode from the VPN question");
    await ref.read(ConfigOptions.serviceMode.notifier).update(ServiceMode.router);
    (await applyConfigOption(profile).run()).match((failure) => throw failure, (_) {});
    await _prepareAdminBgService(profile);
  }

  Future<void> _persistAdminPreference(ProfileEntity profile, UserAdminPreference preference) async {
    final override = (profile.userOverride ?? const UserOverride()).copyWith(adminPreference: preference);
    final updated = profile.copyWith(userOverride: override);
    final profiles = ref.read(profileRepositoryProvider).requireValue;
    final raw = await profiles.getRawConfig(profile.id).run();
    await raw.match(
      (l) {
        loggy.warning('could not persist admin preference: $l');
      },
      (content) async {
        final result = await profiles.offlineUpdate(updated, content, opened: profile).run();
        result.match((l) => loggy.warning('could not persist admin preference: $l'), (_) {});
      },
    );
  }

  @override
  TaskEither<ConnectionFailure, Unit> disconnect({bool byUser = true}) =>
      singbox.stop(byUser: byUser).mapLeft(UnexpectedConnectionFailure.new);

  @override
  Future<void> releaseKillSwitch() async {
    if (singbox.core.hasKillSwitchFirewall) await singbox.core.releaseKillSwitchFirewall();
  }

  static String _serviceMode(SingboxConfigOption options) =>
      options.routerMode ? 'router' : (options.enableTun ? 'vpn' : (options.setSystemProxy ? 'system-proxy' : 'proxy'));

  /// The core of a VPN is another one than a proxy mode's (Windows and Linux: admin_bgservice), and
  /// router mode readies the system as it starts, so a new service mode moves it. A hot reload would
  /// only change the core already running (proxy → VPN removed the system proxy and started no TUN),
  /// so the connection is stopped and made again, which also asks for admin consent.
  ///
  /// [restart] restarts the core instead of the hot reload (see `ConnectionNotifier.reconnect`).
  @override
  TaskEither<ConnectionFailure, Unit> reconnect(
    ProfileEntity activeProfile,
    bool disableMemoryLimit, {
    bool restart = false,
  }) => TaskEither(() => _reconnectWith(activeProfile, disableMemoryLimit, singbox.stopRequests, restart: restart).run());

  TaskEither<ConnectionFailure, Unit> _reconnectWith(
    ProfileEntity activeProfile,
    bool disableMemoryLimit,
    int stops, {
    required bool restart,
  }) {
    final before = _configOptionsSnapshot;
    return applyConfigOption(activeProfile).flatMap((_) => _unlessStopped(stops, () {
      final after = _configOptionsSnapshot;
      if (before != null && after != null && _needsNewStart(before, after)) {
        loggy.info("service mode changed from ${_serviceMode(before)} to ${_serviceMode(after)}, reconnecting");
        // a mode without the kill switch was the user's choice, which ends it
        return _startAnew(activeProfile, disableMemoryLimit, stops, byUser: !(after.enableTun && after.killSwitch));
      }
      // an app that runs as administrator has its VPN in its own engine, where nothing sets the kill
      // switch's firewall: turned on now, it moves the VPN to the service
      if (singbox.core case final CoreInterfaceDesktopTun core
          when after != null &&
              after.enableTun &&
              after.killSwitch &&
              after.killSwitchFirewall &&
              !core.usesVpnService) {
        loggy.info("the kill switch's firewall was turned on, reconnecting through the VPN service");
        return _startAnew(activeProfile, disableMemoryLimit, stops, byUser: false);
      }
      final path = profilePathResolver.file(activeProfile.id).path;
      // hot reload when possible, restart otherwise
      return (restart
              ? singbox.restart(path, activeProfile.name, disableMemoryLimit)
              : singbox.reload(path, activeProfile.name, disableMemoryLimit))
          // the core's own text, which may say that the system refused the port or the TUN
          .mapLeft(ConnectionFailure.fromError);
    }));
  }

  /// Android asks for mobile data beside Wi-Fi (combining connections) as its service starts.
  static bool _needsNewStart(SingboxConfigOption before, SingboxConfigOption after) =>
      _serviceMode(before) != _serviceMode(after) || before.combineNetworks != after.combineNetworks;

  @visibleForTesting
  TaskEither<ConnectionFailure, Unit> applyConfigOption(ProfileEntity prof) => TaskEither<ConnectionFailure, Unit>(() async {
    // the panel's users go with the settings, and the core has to be asked for them first
    if (ref.read(ConfigOptions.allowConnectionFromLan)) {
      // listened while awaited: Riverpod pauses an unlistened provider, and its future never ends
      final users = ref.listen(panelUsersNotifierProvider, (_, _) {});
      try {
        await ref.read(panelUsersNotifierProvider.future);
      } catch (e, st) {
        loggy.warning("could not read the panel's users; the panel stays off", e, st);
      } finally {
        users.close();
      }
    }
    return right(unit);
  }).flatMap((_) => _applyConfigOption(prof));

  TaskEither<ConnectionFailure, Unit> _applyConfigOption(ProfileEntity prof) =>
      TaskEither.fromEither(configOptionRepository.fullOptionsOverrided(prof.profileOverride()))
          .mapLeft((l) => ConnectionFailure.invalidConfigOption(null, l))
          .flatMap(
            (overridedOptions) => TaskEither.tryCatch(() async {
              if (ruleDnsFailure(overridedOptions) case final failure?) throw failure;
              // only the hop the chain status turns on runs: the other chain's mode is sent too,
              // and asking for its consent showed the WARP terms for a Psiphon unblocker
              final hop = overridedOptions.chainModeInUse;
              if (hop != null && !await ref.read(dialogNotifierProvider.notifier).askChainConsent(hop)) {
                throw hop.isWarp() ? const MissingWarpLicense() : const MissingPsiphonLicense();
              }

              final optionsResult = await singbox.changeOptions(await withChainProfileContent(overridedOptions)).run();
              optionsResult.match((error) => throw ConnectionFailure.unexpected(error), (_) {});
              // only now: the core does not have options it did not take
              _configOptionsSnapshot = overridedOptions;
              return unit;
            }, (err, st) => err is ConnectionFailure ? err : ConnectionFailure.unexpected(err, st)),
          );

  /// [options] with the config of the profile a "profile" chain hop takes its proxies from:
  /// see [withChainProfileContentFrom].
  @visibleForTesting
  Future<SingboxConfigOption> withChainProfileContent(SingboxConfigOption options) =>
      withChainProfileContentFrom(options, profilePathResolver, ref.read(chainHopFiltersProvider).of);
}

/// Why the core would refuse to start with the routing rules of [options], as they are sent: a profile may turn Fake DNS on.
/// The core's own text names the rule by a number.
ConnectionFailure? ruleDnsFailure(SingboxConfigOption options) {
  final rules = (RouteRule.create()..mergeFromProto3Json(options.routeRule, ignoreUnknownFields: true)).rules;
  final broken = brokenRuleDns(rules, fakeDns: options.enableFakeDns);
  return broken == null
      ? null
      : ConnectionFailure.ruleDns(broken.rule.name, broken.problem, ruleDnsConflicts(broken.rule));
}

/// [options] with the config of the profile a "profile" chain hop takes its proxies from, read from
/// the app's configs folder: the engine that runs the hop may not reach that folder (the desktop
/// service, the macOS extension). A missing file is left to the core, which refuses the start. With it goes
/// which of the profile's proxies the hop runs, by [filterOf] the profile's id.
Future<SingboxConfigOption> withChainProfileContentFrom(
  SingboxConfigOption options,
  ProfilePathResolver resolver,
  Future<Map<String, dynamic>?> Function(String id) filterOf,
) async {
  if (options.chainModeInUse != ChainMode.profile) return options;
  Future<String?> read(String? id) async {
    if (id == null || id.isEmpty) return null;
    final file = resolver.file(id);
    return await file.exists() ? file.readAsString() : null;
  }

  Future<Map<String, dynamic>?> filter(String? id) async => id == null || id.isEmpty ? null : filterOf(id);

  return switch (options.chainStatus) {
    ChainStatus.extraSecurity => options.copyWith.extraSecurity.profile(
      content: await read(options.extraSecurity.profile.id),
      filter: await filter(options.extraSecurity.profile.id),
    ),
    ChainStatus.unblocker => options.copyWith.unblocker.profile(
      content: await read(options.unblocker.profile.id),
      filter: await filter(options.unblocker.profile.id),
    ),
    ChainStatus.off => options,
  };
}
