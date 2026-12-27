import 'package:hiddify/core/preferences/general_preferences.dart';
import 'package:hiddify/features/app_based_routing/model/app_package_info.dart';
import 'package:hiddify/features/app_based_routing/model/per_app_proxy_mode.dart';
import 'package:hiddify/utils/utils.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:installed_apps/installed_apps.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// The installed apps with their names and icons, to pick from; none but on Android. Heavy, see
/// installedPackageNames: only for a list on screen. Without Hiddify itself: Android always leaves it
/// out of its own VPN (VPNService.openTun), so picking it does nothing.
Future<List<AppPackageInfo>> installedApps({required bool hideSystem}) async {
  if (!PlatformUtils.isAndroid) return [];
  final own = (await PackageInfo.fromPlatform()).packageName;
  return (await InstalledApps.getInstalledApps(
    excludeSystemApps: hideSystem,
    excludeNonLaunchableApps: false,
    withIcon: true,
    detectPlatformType: false,
  ))
      .where((e) => e.packageName != own)
      .map((e) => AppPackageInfo(packageName: e.packageName, name: e.name, icon: e.icon))
      .toList();
}

/// Whether App-based routing keeps an app, by its package name, out of the VPN: the route rules never see it.
final appOutsideVpnProvider = Provider.autoDispose<bool Function(String)>((ref) {
  final mode = ref.watch(Preferences.perAppProxyModeInUse);
  final listed = switch (mode) {
    AppProxyMode.include => ref.watch(Preferences.includeApps).toSet(),
    AppProxyMode.exclude => ref.watch(Preferences.excludeApps).toSet(),
    null => const <String>{},
  };
  return (package) => switch (mode) {
    // with no app listed, Android lets every app into the VPN
    AppProxyMode.include => listed.isNotEmpty && !listed.contains(package),
    AppProxyMode.exclude => listed.contains(package),
    null => false,
  };
});
