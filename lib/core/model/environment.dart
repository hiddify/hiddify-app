import 'dart:io';

import 'package:dartx/dartx.dart';
import 'package:flutter/foundation.dart';
import 'package:hiddify/utils/platform_utils.dart';

enum Environment {
  prod,
  dev;

  static const sentryDSN = String.fromEnvironment("sentry_dsn");

  // The commit this build was made from, 7 characters (the Makefile sets it); empty in a build
  // made without it, such as `flutter run`
  static const commit = String.fromEnvironment("commit");

  // When that commit was made, "YYYY/MM/DD HH:MM" (the Makefile sets it, with _ for the space: a
  // space would need quotes there); empty without it
  static final commitDate = const String.fromEnvironment("commit_date").replaceAll("_", " ");

  // "b1" in the first beta of a version, built from the tag v6.3.0.b1 (the Makefile sets it); empty
  // in every other build. The bundle's version is 6.3.0 in both
  static const beta = String.fromEnvironment("beta");

  // This environment variable is set in the 'windows-release-zip' command
  static const isPortable = bool.fromEnvironment("portable");
}

enum Release {
  general("general"),
  // This environment variable is set in the 'android-release-aab' command
  googlePlay("google-play"),
  // The App Store: the Mac App Store build sets it (macos/scripts/dist.sh app-store); every iOS
  // build is taken as one (read)
  appStore("app-store"),
  // The Microsoft Store: an MSIX package (read)
  microsoftStore("microsoft-store");

  const Release(this.key);

  final String key;

  /// The app finds and installs its own updates only outside a store: a store updates its apps
  /// itself, and does not allow an app to offer another way. In a browser the page is what its
  /// server serves: there is nothing to install.
  bool get allowCustomUpdateChecker => this == general && !kIsWeb;

  /// The release of this build: what it was built as, else what it runs as. An iOS app is updated
  /// by the store that installed it (or the way it was sideloaded), never by the app; an MSIX
  /// package runs from WindowsApps and is updated by the Microsoft Store.
  static Release read() {
    const defined = String.fromEnvironment("release");
    if (Release.values.firstOrNullWhere((e) => e.key == defined) case final release?) return release;
    if (kIsWeb) return general;
    if (PlatformUtils.isIOS) return appStore;
    // only the Mac App Store build runs sandboxed: it never updates itself nor asks for root,
    // even when built without the define
    if (PlatformUtils.isMacOS && Platform.environment.containsKey('APP_SANDBOX_CONTAINER_ID')) return appStore;
    if (PlatformUtils.isWindows && isMsix(Platform.resolvedExecutable)) return microsoftStore;
    return general;
  }

  /// Whether [executable] runs from an MSIX package, which Windows installs under WindowsApps.
  @visibleForTesting
  static bool isMsix(String executable) => executable.toLowerCase().contains(r'\windowsapps\');
}
