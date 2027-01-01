import 'package:flutter/services.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/model/failures.dart';
import 'package:hiddify/features/route_rules/model/rule_dns.dart';
import 'package:hiddify/features/route_rules/notifier/rule_notifier.dart';
import 'package:hiddify/features/settings/model/config_option_failure.dart';

part 'connection_failure.freezed.dart';

@freezed
sealed class ConnectionFailure with _$ConnectionFailure, Failure {
  const ConnectionFailure._();

  @With<UnexpectedFailure>()
  const factory ConnectionFailure.unexpected([Object? error, StackTrace? stackTrace]) = UnexpectedConnectionFailure;

  @With<ExpectedMeasuredFailure>()
  const factory ConnectionFailure.missingVpnPermission([String? message]) = MissingVpnPermission;

  @With<ExpectedMeasuredFailure>()
  const factory ConnectionFailure.missingNotificationPermission([String? message]) = MissingNotificationPermission;

  @With<ExpectedMeasuredFailure>()
  const factory ConnectionFailure.missingPrivilege() = MissingPrivilege;

  /// [message] is the core's own text, for the log: it names the interface that has the address.
  @With<ExpectedMeasuredFailure>()
  const factory ConnectionFailure.tunAddressInUse([String? message]) = TunAddressInUse;

  /// The core could not listen on [port], the local proxy's or the one shared with the network: the
  /// system reserved it or another program has it. [message] is the core's own text, for the log.
  @With<ExpectedMeasuredFailure>()
  const factory ConnectionFailure.localPortUnavailable(int port, [String? message]) = LocalPortUnavailable;

  /// The DNS server of the enabled routing rule named [rule] can not be used, for [problem] ([conflicts]: with which of
  /// its conditions). The core would refuse to start with it.
  @With<ExpectedMeasuredFailure>()
  const factory ConnectionFailure.ruleDns(String rule, RuleDnsProblem problem, List<RuleEnum> conflicts) =
      RuleDnsFailure;

  @With<ExpectedMeasuredFailure>()
  const factory ConnectionFailure.invalidConfigOption([String? message, ConfigOptionFailure? configOptionFailure]) =
      InvalidConfigOption;

  @With<ExpectedMeasuredFailure>()
  const factory ConnectionFailure.invalidConfig([String? message]) = InvalidConfig;

  @With<ExpectedMeasuredFailure>()
  const factory ConnectionFailure.backgroundCoreNotAvailable([String? message]) = BackgroundCoreNotAvailable;

  /// A VPN that was up ended with the desktop VPN service it ran in: the service crashed, hung or
  /// was restarted. Not a failed start.
  @With<ExpectedMeasuredFailure>()
  const factory ConnectionFailure.serviceLost([String? message]) = ServiceLost;

  @With<ExpectedMeasuredFailure>()
  const factory ConnectionFailure.missiingWarpLicense() = MissingWarpLicense;

  @With<ExpectedMeasuredFailure>()
  const factory ConnectionFailure.missingPsiphonLicense() = MissingPsiphonLicense;

  factory ConnectionFailure.fromError(Object error, [StackTrace? stackTrace]) => switch (error) {
    ConnectionFailure() => error,
    PlatformException(code: 'MACOS_VPN_APPROVAL_REQUIRED', :final message) => ConnectionFailure.missingVpnPermission(
      message,
    ),
    PlatformException(code: 'MACOS_VPN', message: final message?) => ConnectionFailure.unexpected(message, stackTrace),
    _ => fromCoreMessage(error.toString()) ?? ConnectionFailure.unexpected(error, stackTrace),
  };

  // Another adapter already has the address the core gives its TUN (172.19.0.1). Between the step
  // and Windows' own words the core names that adapter, when it finds it (hiddify-app#3088).
  static final _tunAddressInUse = RegExp(
    r'configure tun interface: set ipv[46] address: .*The object already exists\.',
  );

  // The two inbounds on ports the user sets (hiddify-core proxyListeners). Windows gives the first
  // text for a port it reserved (Hyper-V, WinNAT) or one another program holds for itself alone.
  static final _localPortUnavailable = RegExp(
    r'inbound/mixed\[(?:mixed-in|lan-sharing-in)[^\]]*\]: listen tcp\d? \S*:(\d+): bind: '
    '(?:An attempt was made to access a socket in a way forbidden by its access permissions'
    '|Only one usage of each socket address'
    '|address already in use'
    '|permission denied)',
  );

  /// The failure behind a core [message] that says the system refused the TUN or a port, or null for any other.
  /// The core reports it only as text, on the status stream and as the error of a start, so both
  /// read it here. Go words Windows errors in English, so the texts match on every system language.
  static ConnectionFailure? fromCoreMessage(String message) {
    // Windows refuses the TUN adapter to a process that is not elevated.
    if (message.contains('configure tun interface: Access is denied.')) {
      return const ConnectionFailure.missingPrivilege();
    }
    if (_tunAddressInUse.hasMatch(message)) return ConnectionFailure.tunAddressInUse(message);
    if (_localPortUnavailable.firstMatch(message) case final match?) {
      return ConnectionFailure.localPortUnavailable(int.parse(match[1]!), message);
    }
    return null;
  }

  /// The profile's config file is gone, and [reason] says why downloading it again failed. That
  /// reason is what the user can act on: a filtered subscription server needs another network or
  /// another profile, not the update the bare message asks for (#2811).
  factory ConnectionFailure.missingConfig(TranslationsEn t, [Failure? reason]) {
    final missing = t.errors.singbox.missingConfig;
    if (reason == null) return ConnectionFailure.invalidConfig(missing);
    // errorToPair, not present: an unexpected failure presents no message of its own, only its cause does
    final (:type, :message) = t.errorToPair(reason);
    final why = message == null || message.isEmpty ? type : '$type\n$message';
    return ConnectionFailure.invalidConfig('$missing\n\n$why');
  }

  @override
  ({String type, String? message}) present(TranslationsEn t) {
    return switch (this) {
      UnexpectedConnectionFailure(:final error) when error != null => (
        type: t.errors.connectivity.unexpected,
        message: "$error",
      ),
      UnexpectedConnectionFailure() => (type: t.errors.connectivity.unexpected, message: null),
      MissingVpnPermission(:final message) => (type: t.errors.connectivity.missingVpnPermission, message: message),
      MissingNotificationPermission(:final message) => (
        type: t.errors.connectivity.missingNotificationPermission,
        message: message,
      ),
      MissingPrivilege() => (type: t.errors.singbox.missingPrivilege, message: t.errors.singbox.missingPrivilegeMsg),
      TunAddressInUse() => (type: t.errors.singbox.tunAddressInUse, message: t.errors.singbox.tunAddressInUseMsg),
      LocalPortUnavailable(:final port) => (
        type: t.errors.singbox.portUnavailable(port: port),
        message: t.errors.singbox.portUnavailableMsg,
      ),
      RuleDnsFailure(:final rule, :final problem, :final conflicts) => (
        type: t.errors.singbox.ruleDns(rule: rule),
        message: problem.present(t, conflicts),
      ),
      InvalidConfigOption(:final message, :final configOptionFailure) =>
        configOptionFailure?.present(t) ?? (type: t.errors.singbox.invalidConfigOptions, message: message),
      InvalidConfig(:final message) => (type: t.errors.singbox.invalidConfig, message: message),
      BackgroundCoreNotAvailable(:final message) => (type: t.errors.connectivity.core, message: message),
      ServiceLost(:final message) => (type: t.errors.connectivity.serviceLost, message: message),
      MissingWarpLicense() => (type: t.errors.warp.missingLicense, message: t.errors.warp.missingLicenseMsg),
      MissingPsiphonLicense() => (type: t.errors.psiphon.missingLicense, message: t.errors.psiphon.missingLicenseMsg),
    };
  }
}
