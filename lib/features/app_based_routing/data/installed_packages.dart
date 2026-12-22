import 'package:flutter/services.dart';
import 'package:installed_apps/installed_apps.dart';

/// The package names of the installed apps, and nothing else about them.
///
/// Not from [InstalledApps]: it reads every app's name too, for which Android opens the package of
/// each installed app and keeps it mapped, hundreds of megabytes on a phone with many apps, at every
/// launch and every return to the app. A page that shows the names pays that while it is used.
Future<Set<String>> installedPackageNames() async {
  try {
    final names = await const MethodChannel(
      'com.hiddify.app/platform',
    ).invokeListMethod<String>('installed_package_names');
    return {...?names};
  } on MissingPluginException {
    // the home widget's background engine has only the plugins' channels, not the app's own
    final apps = await InstalledApps.getInstalledApps(
      excludeSystemApps: false,
      excludeNonLaunchableApps: false,
      detectPlatformType: false,
    );
    return {for (final app in apps) app.packageName};
  }
}
