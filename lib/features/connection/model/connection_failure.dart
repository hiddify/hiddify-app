import 'package:flutter/services.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/model/failures.dart';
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

  @With<ExpectedMeasuredFailure>()
  const factory ConnectionFailure.tunAddressInUse() = TunAddressInUse;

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
    _ => ConnectionFailure.unexpected(error, stackTrace),
  };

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
