import 'dart:async';

import 'package:hiddify/core/model/region.dart';
import 'package:hiddify/core/preferences/general_preferences.dart';
import 'package:hiddify/features/app_based_routing/data/auto_selection_repository.dart';
import 'package:hiddify/features/app_based_routing/data/auto_selection_repository_provider.dart';
import 'package:hiddify/features/app_based_routing/data/installed_packages.dart';
import 'package:hiddify/features/app_based_routing/data/selected_data_provider.dart';
import 'package:hiddify/features/app_based_routing/model/per_app_proxy_mode.dart';
import 'package:hiddify/features/app_based_routing/overview/auto_selection_notifier.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/utils/utils.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'app_based_routing_notifier.g.dart';

/// Auto selection comes with turning App-based routing on, until the user turns it off.
bool appRoutingAutoFollows(T Function<T>(ProviderListenable<T>) read) =>
    !read(Preferences.autoAppsSelectionOffByUser) && read(ConfigOptions.region) != Region.other;

@riverpod
class AppBasedRouting extends _$AppBasedRouting with AppLogger {
  StreamSubscription? _includeSubscription;
  StreamSubscription? _excludeSubscription;
  Timer? _timer;

  /// Installed packages, listed once per build: auto selected patterns are matched against them.
  late Future<Set<String>> _phonePkgs;

  @override
  Future<void> build() async {
    // Registered first: this can end, or be built again, while the lines below wait, and what they start then
    // never ended (#3211)
    var ended = false;
    ref.onDispose(() {
      ended = true;
      _includeSubscription?.cancel();
      _excludeSubscription?.cancel();
      _timer?.cancel();
    });
    ref.listen(ConfigOptions.region, (_, _) => _onRegionChanged());
    _phonePkgs = installedPackageNames();
    final phonePkgs = await _phonePkgs;
    if (ended) return;
    // apps installed since the list was applied
    await ref.read(appProxyDataSourceProvider).matchAutoPatterns(phonePkgs: phonePkgs);
    if (ended) return;
    _includeSubscription = ref
        .read(appProxyDataSourceProvider)
        .watchActivePackages(phonePkgs: phonePkgs, mode: AppProxyMode.include)
        .listen((pkgs) => ref.read(Preferences.includeApps.notifier).update(pkgs));
    _excludeSubscription = ref
        .read(appProxyDataSourceProvider)
        .watchActivePackages(phonePkgs: phonePkgs, mode: AppProxyMode.exclude)
        .listen((pkgs) => ref.read(Preferences.excludeApps.notifier).update(pkgs));

    _timer = Timer.periodic(const Duration(days: 1), (_) async => await _autoSelectionUpdate());
    await _autoSelectionUpdate();
  }

  AppProxyMode? get _mode => ref.read(Preferences.perAppProxyModeInUse);

  bool get _autoOn => ref.read(Preferences.autoAppsSelectionRegion) != null;

  bool get _autoFollows => appRoutingAutoFollows(ref.read);

  /// Turning it on again brings back its mode and list.
  Future<void> setEnabled(bool enabled) async {
    await ref.read(Preferences.perAppProxyEnabled.notifier).update(enabled);
    if (!enabled || !_autoFollows) return;
    await _loading(() => _applyAutoSelection(ref.read(Preferences.perAppProxyMode)));
  }

  /// Each mode keeps its own list. As with a region change, auto selection turns off: the new mode's list isn't
  /// applied by itself.
  Future<void> changeMode(AppProxyMode next) async {
    final current = _mode;
    if (current == next) return;
    await ref.read(Preferences.perAppProxyMode.notifier).update(next);
    ref.read(autoSelectionIssueProvider.notifier).update(null);
    if (current != null && _autoOn) await _clearAutoSelection(current);
  }

  Future<void> setAutoSelection(bool enabled) async {
    final mode = _mode;
    if (mode == null) return;
    await ref.read(Preferences.autoAppsSelectionOffByUser.notifier).update(!enabled);
    if (enabled) {
      await _loading(() => _applyAutoSelection(mode));
    } else {
      await _clearAutoSelection(mode);
      ref.read(autoSelectionIssueProvider.notifier).update(null);
    }
  }

  Future<void> updateAutoSelection() async {
    final mode = _mode;
    if (mode != null) await _loading(() => _applyAutoSelection(mode));
  }

  /// The new region's list isn't applied by itself: auto selection turns off, as with its switch.
  Future<void> _onRegionChanged() async {
    ref.read(autoSelectionIssueProvider.notifier).update(null);
    if (!_autoOn) return;
    // auto apps stay with their mode, also while App-based routing is off
    await _clearAutoSelection(ref.read(Preferences.perAppProxyMode));
  }

  Future<void> _autoSelectionUpdate() async {
    final mode = _mode;
    if (!_autoOn || mode == null) return;
    final lastUpdate = ref.read(Preferences.autoAppsSelectionLastUpdate);
    if (lastUpdate != null && DateTime.now().difference(lastUpdate) < const Duration(days: 1)) return;
    await _loading(() => _applyAutoSelection(mode));
  }

  Future<void> _applyAutoSelection(AppProxyMode mode) async {
    loggy.info('Performing auto selection');
    final region = ref.read(ConfigOptions.region);
    final (list, result) = await ref.read(autoSelectionRepoProvider).getByAppProxyMode(mode: mode, region: region);
    // the region or the mode changed while the list loaded, and that change already settled auto selection
    if (ref.read(ConfigOptions.region) != region || ref.read(Preferences.perAppProxyMode) != mode) return;
    if (result == AutoSelectionResult.success) {
      final dataSource = ref.read(appProxyDataSourceProvider);
      await dataSource.applyAutoSelection(autoList: list!, mode: mode);
      await dataSource.matchAutoPatterns(phonePkgs: await _phonePkgs);
      await ref.read(Preferences.autoAppsSelectionRegion.notifier).update(region);
      await ref.read(Preferences.autoAppsSelectionLastUpdate.notifier).update(DateTime.now());
    } else if (result == AutoSelectionResult.notFound) {
      // this region has no list for this mode, so auto selection turns off
      await _clearAutoSelection(mode);
    }
    ref.read(autoSelectionIssueProvider.notifier).update(result);
  }

  Future<void> _clearAutoSelection(AppProxyMode mode) async {
    loggy.info('Clearing auto selected');
    await ref.read(appProxyDataSourceProvider).clearAutoSelected(mode: mode);
    await ref.read(Preferences.autoAppsSelectionRegion.notifier).update(null);
  }

  Future<void> _loading(Future<void> Function() operation) =>
      ref.read(autoSelectionLoadingProvider.notifier).doAsync(operation);
}
