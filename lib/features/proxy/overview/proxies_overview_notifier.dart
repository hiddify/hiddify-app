import 'dart:async';
import 'dart:math';

import 'package:dartx/dartx.dart';
import 'package:fpdart/fpdart.dart' show unit;
import 'package:hiddify/core/haptic/haptic_service.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/notification/in_app_notification_controller.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/core/utils/preferences_utils.dart';
import 'package:hiddify/features/chain/model/chain_enum.dart';
import 'package:hiddify/features/connection/notifier/connection_notifier.dart';
import 'package:hiddify/features/proxy/data/proxy_data_providers.dart';
import 'package:hiddify/features/proxy/model/proxy_entity.dart';
import 'package:hiddify/features/proxy/widget/upload_speed.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/hiddifycore/generated/google/protobuf/timestamp.pb.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hiddify/hiddifycore/init_signal.dart';
import 'package:hiddify/singbox/model/singbox_config_enum.dart';
import 'package:hiddify/utils/riverpod_utils.dart';
import 'package:hiddify/utils/utils.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:rxdart/rxdart.dart';

part 'proxies_overview_notifier.g.dart';

enum ProxiesSort {
  unsorted,
  name,
  delay,
  usage,
  upload,
  download,
  lastUse;

  String present(TranslationsEn t) => switch (this) {
    ProxiesSort.unsorted => t.pages.proxies.sortOptions.unsorted,
    ProxiesSort.name => t.pages.proxies.sortOptions.name,
    ProxiesSort.delay => t.pages.proxies.sortOptions.delay,
    ProxiesSort.usage => t.pages.proxies.sortOptions.usage,
    ProxiesSort.upload => t.pages.proxies.sortOptions.upload,
    ProxiesSort.download => t.pages.proxies.sortOptions.download,
    ProxiesSort.lastUse => t.pages.proxies.sortOptions.lastUse,
  };
}

@Riverpod(keepAlive: true)
class ProxiesSortNotifier extends _$ProxiesSortNotifier with AppLogger {
  late final _pref = PreferencesEntry(
    preferences: ref.watch(sharedPreferencesProvider).requireValue,
    key: "proxies_sort_mode",
    defaultValue: ProxiesSort.delay,
    mapFrom: ProxiesSort.values.byName,
    mapTo: (value) => value.name,
  );

  @override
  ProxiesSort build() {
    final sortBy = _pref.read();
    loggy.info("sort proxies by: [${sortBy.name}]");
    return sortBy;
  }

  Future<void> update(ProxiesSort value) {
    state = value;
    return _pref.write(value);
  }
}

/// What the proxies page leaves out of its list: when asked, the configs the core could not read.
/// The rest of the filter (the ping limit, the protocols, REALITY only, the insecure ones) is the
/// profile's, in keep top: the core runs only the proxies that fit it (KeepTopDialog).
class ProxiesFilter {
  const ProxiesFilter({this.hideInvalid = false});

  /// Leaves out the configs the core could not read ([OutboundInfoCard.isInvalid]).
  final bool hideInvalid;

  bool get active => hideInvalid;

  /// Whether [proxy] stays in the list. A group never goes, and neither does [selectedTag], the
  /// proxy in use: it would be gone from the list that says which one runs.
  bool allows(OutboundInfo proxy, {String? selectedTag}) {
    if (proxy.isGroup || proxy.tag == selectedTag) return true;
    return !(hideInvalid && proxy.isInvalid);
  }

  /// [items] without what the filter leaves out.
  List<OutboundInfo> apply(List<OutboundInfo> items, {String? selectedTag}) =>
      active ? items.where((e) => allows(e, selectedTag: selectedTag)).toList() : items;
}

@Riverpod(keepAlive: true)
class ProxiesFilterNotifier extends _$ProxiesFilterNotifier {
  late final _hideInvalid = PreferencesEntry(
    preferences: ref.watch(sharedPreferencesProvider).requireValue,
    key: "proxies_filter_hide_invalid",
    defaultValue: false,
  );

  @override
  ProxiesFilter build() => ProxiesFilter(hideInvalid: _hideInvalid.read());

  Future<void> update(ProxiesFilter value) async {
    state = value;
    await _hideInvalid.write(value.hideInvalid);
  }
}

/// How a proxy row shows its ping: the bare number, or the signal (the logo, lit by the ping).
enum ProxyPingStyle { number, signal }

@Riverpod(keepAlive: true)
class ProxyPingStyleNotifier extends _$ProxyPingStyleNotifier {
  late final _pref = PreferencesEntry(
    preferences: ref.watch(sharedPreferencesProvider).requireValue,
    key: "proxies_ping_style",
    defaultValue: ProxyPingStyle.number,
    mapFrom: ProxyPingStyle.values.byName,
    mapTo: (value) => value.name,
  );

  @override
  ProxyPingStyle build() => _pref.read();

  Future<void> update(ProxyPingStyle value) {
    state = value;
    return _pref.write(value);
  }

  /// The "Signal style" menu item: number ↔ signal.
  Future<void> toggle() => update(state == ProxyPingStyle.number ? ProxyPingStyle.signal : ProxyPingStyle.number);
}

/// What the flag of a proxy shows (the "Flag shows" menu): by default its exit's country, with its
/// server's in a bubble over it when they differ.
@Riverpod(keepAlive: true)
class ProxyFlagNotifier extends _$ProxyFlagNotifier {
  late final _pref = PreferencesEntry(
    preferences: ref.watch(sharedPreferencesProvider).requireValue,
    key: "proxies_flag",
    defaultValue: ProxyFlag.bubble,
    mapFrom: ProxyFlag.values.byName,
    mapTo: (value) => value.name,
  );

  @override
  ProxyFlag build() => _pref.read();

  Future<void> update(ProxyFlag value) {
    state = value;
    return _pref.write(value);
  }
}

@riverpod
class ProxiesOverviewNotifier extends _$ProxiesOverviewNotifier with AppLogger {
  @override
  Stream<OutboundGroup?> build() {
    ref.disposeDelay(const Duration(seconds: 15));
    final serviceRunning = ref.watch(serviceRunningProvider);
    // Set up again when the app comes back from the background, on a new gRPC
    // channel; the stream below lives on the old one.
    ref.watch(coreRestartSignalProvider);
    final sortBy = ref.watch(proxiesSortNotifierProvider);
    // Reopening the stream also runs build, and that must not drop the pin.
    if (serviceRunning != _lastServiceRunning || sortBy != _lastSortBy) {
      _lastServiceRunning = serviceRunning;
      _lastSortBy = sortBy;
      _pinned = null;
      _resubscribeDelay = _minResubscribeDelay;
      // a new connection starts on the main group; the groups of the last one are gone
      _shownTag = null;
      _last = null;
      groups = const [];
    }
    if (!serviceRunning) {
      // Empty data (not Stream.error / not loading): the page shows "Connect to see proxies".
      return Stream.value(null);
    }
    Timer? resubscribe;
    ref.onDispose(() => resubscribe?.cancel());
    return ref
        .watch(proxyRepositoryProvider)
        .watchProxies()
        // Log failures but still emit null so the page leaves the spinner. Filtering them
        // out left AsyncLoading forever when gRPC never delivered a good event.
        .map(
          (event) => event.fold((err) {
            // the repository has logged it, at the level it deserves
            loggy.debug("error receiving proxies", err);
            return null;
          }, (groups) => _shown(groups)),
        )
        .startWith(null)
        .doOnData((_) => _resubscribeDelay = _minResubscribeDelay)
        .doOnDone(() {
          // gRPC ends the stream when its connection drops, e.g. once iOS suspends the app.
          // While reopening keeps failing the wait doubles, as for the active proxy.
          loggy.debug("proxies stream ended, resubscribing in $_resubscribeDelay");
          resubscribe = Timer(_resubscribeDelay, ref.invalidateSelf);
          final doubled = _resubscribeDelay * 2;
          _resubscribeDelay = doubled < _maxResubscribeDelay ? doubled : _maxResubscribeDelay;
        })
        .asyncMap((proxies) async => await _sortOutbounds(proxies, sortBy));
  }

  bool? _lastServiceRunning;
  ProxiesSort? _lastSortBy;

  static const _minResubscribeDelay = Duration(seconds: 2);
  static const _maxResubscribeDelay = Duration(seconds: 30);
  Duration _resubscribeDelay = _minResubscribeDelay;

  /// The last list the core sent, and the group the page shows of it: the main one (null), or
  /// the group of a routing rule's proxy filter the user switched to.
  OutboundGroupList? _last;
  String? _shownTag;

  /// The groups the page switches between: the main one, then the groups of the routing rules'
  /// proxy filters (hiddify-core proxy_filter), each one selectable like the main one.
  List<OutboundGroup> groups = const [];

  /// The main group of the last list, with every proxy of the profile, whichever group the page
  /// shows: what keep top reads to know what the core runs. Null while there is no list.
  OutboundGroup? get mainGroup => state.value == null ? null : groups.firstOrNull ?? state.value;

  /// The proxies the core runs of the main profile, or of the one [hop] takes its proxies from, by the
  /// tag each has in that profile; none while there is no list.
  Map<String, OutboundInfo> running(ChainType? hop) {
    if (hop == null) {
      return {
        for (final e in mainGroup?.items ?? const <OutboundInfo>[])
          if (!e.isGroup) e.tag: e,
      };
    }
    final group = state.value == null ? null : groups.where((g) => chainProfileGroupHop(g.tag) == hop).firstOrNull;
    return {
      for (final e in group?.items ?? const <OutboundInfo>[])
        if (chainProfileMemberOf(e.tag)?.tag case final tag?) tag: e,
    };
  }

  /// The proxies in use behind the automatic mode selected in [shown] ([proxiesInUse]).
  Set<String> inUse(OutboundGroup shown) => proxiesInUse(shown, _last?.items ?? const []);

  /// The group of [list] the page shows, and the ones it can switch to ([groups]).
  OutboundGroup? _shown(OutboundGroupList list) {
    _last = list;
    final main = list.items.firstOrNull;
    groups = [
      if (main != null) main,
      ...list.items.skip(1).where((g) => g.selectable && (isRuleGroupTag(g.tag) || isChainProfileGroupTag(g.tag))),
    ];
    final shown = groups.where((g) => g.tag == _shownTag).firstOrNull;
    if (shown == null) _shownTag = null; // the rule, or its group, is gone: back to the main one
    return shown ?? main;
  }

  /// Shows the group [tag] of [groups] in place of the one shown.
  Future<void> showGroup(String tag) async {
    final last = _last;
    if (last == null || tag == state.value?.tag) return;
    _shownTag = tag;
    _pinned = null;
    state = AsyncValue.data(await _sortOutbounds(_shown(last), ref.read(proxiesSortNotifierProvider)));
  }

  // Future<List<OutboundGroup>> _sortOutbounds(
  //   List<OutboundGroup> proxies,
  //   ProxiesSort sortBy,
  // ) async {
  //   final groupWithSelected = {
  //     for (final o in proxies) o.tag: o.selected,
  //   };
  //   final sortedProxies = <OutboundGroup>[];
  //   for (final group in proxies) {
  //     final sortedItems = switch (sortBy) {
  //       ProxiesSort.name => group.items.sortedWith((a, b) {
  //           if (a.isGroup && !b.isGroup) return -1;
  //           if (!a.isGroup && b.isGroup) return 1;
  //           return a.tag.compareTo(b.tag);
  //         }),
  //       ProxiesSort.delay => group.items.sortedWith((a, b) {
  //           if (a.isGroup && !b.isGroup) return -1;
  //           if (!a.isGroup && b.isGroup) return 1;

  //           final ai = a.urlTestDelay;
  //           final bi = b.urlTestDelay;
  //           if (ai == 0 && bi == 0) return -1;
  //           if (ai == 0 && bi > 0) return 1;
  //           if (ai > 0 && bi == 0) return -1;
  //           return ai.compareTo(bi);
  //         }),
  //       ProxiesSort.unsorted => group.items,
  //     };
  //     final items = <OutboundInfo>[];
  //     for (final item in sortedItems) {
  //       // if (groupWithSelected.keys.contains(item.tag)) {
  //       //   items.add(item.copyWith(selectedTag: groupWithSelected[item.tag]));
  //       // } else {
  //       items.add(item);
  //       // }
  //     }
  //     group.items.clear();
  //     group.items.addAll(items);
  //     sortedProxies.add(group);
  //   }
  //   return sortedProxies;
  // }

  /// The proxy picked on this page and the row it was in. Cleared by a new connection or sort.
  ({String tag, int index})? _pinned;

  Future<OutboundGroup?> _sortOutbounds(OutboundGroup? proxies, ProxiesSort sortBy) async {
    if (proxies == null) return null;

    final sortedItems = switch (sortBy) {
      ProxiesSort.name => proxies.items.sortedWith((a, b) {
        if (a.isGroup && !b.isGroup) return -1;
        if (!a.isGroup && b.isGroup) return 1;
        return a.tag.compareTo(b.tag);
      }),
      // by sortDelay: the real ping, or the one cached from the previous run, which is not shown
      // and orders the untested ones until their real ping arrives; untested last
      ProxiesSort.delay => proxies.items.sortedWith((a, b) {
        if (a.isGroup && !b.isGroup) return -1;
        if (!a.isGroup && b.isGroup) return 1;

        final ai = a.sortDelay;
        final bi = b.sortDelay;
        if (ai == 0 && bi == 0) return 0;
        if (ai == 0) return 1;
        if (bi == 0) return -1;
        return ai.compareTo(bi);
      }),
      ProxiesSort.unsorted => proxies.items,
      ProxiesSort.usage => proxies.items.sortedWith((a, b) {
        if (a.isGroup && !b.isGroup) return -1;
        if (!a.isGroup && b.isGroup) return 1;
        return (b.upload + b.download).compareTo(a.upload + a.download);
      }),
      // the fastest first; untested and failed ones at the end
      ProxiesSort.upload => proxies.items.sortedWith((a, b) {
        if (a.isGroup && !b.isGroup) return -1;
        if (!a.isGroup && b.isGroup) return 1;
        return compareBySpeeds(a, b, uploadFirst: true);
      }),
      ProxiesSort.download => proxies.items.sortedWith((a, b) {
        if (a.isGroup && !b.isGroup) return -1;
        if (!a.isGroup && b.isGroup) return 1;
        return compareBySpeeds(a, b, uploadFirst: false);
      }),
      // the one the user picked last first (the core keeps when, last_use); never picked ones at the end
      ProxiesSort.lastUse => _sortedByLastUse(proxies.items),
    };
    // a copy: sortedItems reads proxies.items, which is cleared below
    final items = sortedItems.toList();
    // The proxy the user picked stays in the row they tapped, and the rest sorts around it. A new
    // ping used to move it, often to the end of the list, right after the tap.
    if (_pinned case (:final tag, :final index) when proxies.selected == tag) {
      final picked = items.indexWhere((item) => item.tag == tag);
      if (picked != -1) items.insert(min(index, items.length - 1), items.removeAt(picked));
    }
    proxies.items.clear();
    proxies.items.addAll(items);
    return proxies;
  }

  /// [items] by last use, the latest first. The ones never picked, most of a long list, all compare
  /// equal, and the sort of a list keeps no order among equals: they stay in the order the core sent.
  List<OutboundInfo> _sortedByLastUse(List<OutboundInfo> items) {
    final sent = <String, int>{};
    for (var i = 0; i < items.length; i++) {
      sent[items[i].tag] = i;
    }
    return items.sortedWith((a, b) {
      if (a.isGroup && !b.isGroup) return -1;
      if (!a.isGroup && b.isGroup) return 1;
      final byUse = b.lastUse.compareTo(a.lastUse);
      return byUse != 0 ? byUse : sent[a.tag]!.compareTo(sent[b.tag]!);
    });
  }

  // Future<void> changeProxy(String groupTag, String outboundTag) async {
  //   loggy.debug(
  //     "changing proxy, group: [$groupTag] - outbound: [$outboundTag]",
  //   );
  //   if (state case AsyncData(value: final outbounds)) {
  //     await ref.read(hapticServiceProvider.notifier).lightImpact();
  //     await ref.read(proxyRepositoryProvider).selectProxy(groupTag, outboundTag).getOrElse((err) {
  //       loggy.warning("error selecting outbound", err);
  //       throw err;
  //     }).run();
  //     final outboundg = outbounds.where((e) => e.tag == groupTag).firstOrNull;
  //     if (outboundg != null) {
  //       final newselected = outboundg.items.where((e) => e.tag == outboundTag).firstOrNull;
  //       if (newselected != null) {
  //         newselected.isSelected = true;
  //         outboundg.selected = newselected;
  //       }
  //     }
  //     state = AsyncData(
  //       [...outbounds],
  //     ).copyWithPrevious(state);
  //   }
  // }

  /// Selects [outboundTag] in [groupTag]. The row shows as selected at the tap: the page used to
  /// wait for the haptic and for the core's reply, which comes after the core has also saved the
  /// pick, closed the old connections and queued the tests of the new pick, and that showed as a
  /// lag of up to a second or more (#2958). A refused selection puts the previous one back.
  Future<void> changeProxy(String groupTag, String outboundTag) async {
    loggy.debug("changing proxy, group: [$groupTag] - outbound: [$outboundTag]");
    if (!state.hasValue) return;
    final outbounds = state.value!;
    final previous = outbounds.selected;
    final previousPin = _pinned;
    _showSelected(outbounds, outboundTag);
    unawaited(ref.read(hapticServiceProvider.notifier).lightImpact());
    final selected = await ref
        .read(proxyRepositoryProvider)
        .selectProxy(groupTag, outboundTag)
        .map((_) => true)
        .getOrElse((err) {
          loggy.warning("error selecting outbound", err);
          // thrown from a tap, the error reached no one and the tap seemed ignored
          final t = ref.read(translationsProvider).requireValue;
          ref.read(inAppNotificationControllerProvider).showErrorToast(t.pages.proxies.switchFailed);
          return false;
        })
        .run();
    if (selected) return;
    // only while the page still shows this pick: a list the core sent since says what it runs
    final now = state.value;
    if (now == null || now.tag != outbounds.tag || now.selected != outboundTag) return;
    _showSelected(now, previous);
    _pinned = previousPin;
  }

  /// Shows [tag] as the selection of [shown], the group on the page, pinned to its row.
  void _showSelected(OutboundGroup shown, String tag) {
    final row = shown.items.indexWhere((e) => e.tag == tag);
    if (row == -1) return;
    _pinned = (tag: tag, index: row);
    // a new value, so the page hears of it
    final outbounds = shown.deepCopy();
    for (final item in outbounds.items) {
      item.isSelected = item.tag == tag;
    }
    outbounds.selected = tag;
    state = AsyncValue.data(outbounds);
  }

  /// Tests the upload speed of [tag], a proxy, or each proxy of a group, sending the megabytes the
  /// settings name through each. [parallel] are measured at once: alone unless a test of the list
  /// says otherwise.
  Future<void> uploadTest(String tag, {int parallel = 1}) async {
    final bytes = uploadTestBytes(ref);
    await ref.read(hapticServiceProvider.notifier).lightImpact();
    await ref.read(proxyRepositoryProvider).uploadTest(tag, bytes, parallel: parallel).getOrElse((err) {
      loggy.warning("error testing upload", err);
      final t = ref.read(translationsProvider).requireValue;
      ref.read(inAppNotificationControllerProvider).showErrorToast(t.pages.proxies.upload.failed);
      return unit;
    }).run();
  }

  /// Tests the download speed of [tag], a proxy, or each proxy of a group, receiving the megabytes
  /// the settings name through each.
  Future<void> downloadTest(String tag, {int parallel = 1}) async {
    final bytes = uploadTestBytes(ref);
    await ref.read(hapticServiceProvider.notifier).lightImpact();
    await ref.read(proxyRepositoryProvider).downloadTest(tag, bytes, parallel: parallel).getOrElse((err) {
      loggy.warning("error testing download", err);
      final t = ref.read(translationsProvider).requireValue;
      ref.read(inAppNotificationControllerProvider).showErrorToast(t.pages.proxies.upload.failed);
      return unit;
    }).run();
  }

  /// Forgets every speed test result, of this run and the earlier ones kept.
  Future<void> clearSpeedTests() async {
    await ref.read(proxyRepositoryProvider).clearSpeedTests().getOrElse((err) {
      loggy.warning("error clearing the speed tests", err);
      return unit;
    }).run();
  }

  /// Forgets which proxies the user picked before; the core sends the list again without the marks.
  Future<void> clearUsedMarks() async {
    // read before the call, as for the tests (_testFailedToast): by the time the core answers the
    // page may be left and this notifier disposed, and a disposed ref throws when read
    final t = ref.read(translationsProvider).requireValue;
    final notifications = ref.read(inAppNotificationControllerProvider);
    await ref.read(proxyRepositoryProvider).clearUsedMarks().getOrElse((err) {
      loggy.warning("error clearing the used marks", err);
      // from a menu tap, with the marks still there: logged alone, the tap seemed ignored
      notifications.showErrorToast(t.pages.proxies.clearUsedMarksFailed);
      return unit;
    }).run();
  }

  /// Tests the speed of [tag], a proxy, or each proxy of a group, as the speed test is set:
  /// download, upload, or both; the core tests one proxy's two in turn, never at once.
  /// It is one of a test of many: as many are measured at once as the settings say.
  Future<void> speedTest(String tag) async {
    final parallel = ref.read(ConfigOptions.speedTestParallel).clamp(1, 10);
    switch (ref.read(ConfigOptions.speedTestDirection)) {
      case SpeedTestDirection.download:
        await downloadTest(tag, parallel: parallel);
      case SpeedTestDirection.upload:
        await uploadTest(tag, parallel: parallel);
      case SpeedTestDirection.both:
        await downloadTest(tag, parallel: parallel);
        await uploadTest(tag, parallel: parallel);
    }
  }

  /// Tests the speed of the proxies in the list as the speed test is set: all of them, or the
  /// fastest by their ping up to its limit, one after the other. [untestedOnly] leaves out those
  /// that have a result or wait for one, so each such test goes on with the next fastest.
  Future<void> speedTestAll({bool untestedOnly = false}) async {
    final group = state.value;
    if (group == null) return;
    // the ones keep top left at rest are not tested: a test would load each of them
    final proxies = group.items.where((e) => !e.isGroup && !e.resting).toList();
    final limit = ref.read(ConfigOptions.uploadTestLimit);
    if (untestedOnly) {
      final untested = withoutSpeed(proxies, ref.read(ConfigOptions.speedTestDirection));
      // once those that answered a ping are done, the others: it goes on until none is left
      final tags = {...fastestProxies(untested, untested.length), for (final e in untested) e.tag};
      for (final tag in limit <= 0 ? tags : tags.take(limit)) {
        await speedTest(tag);
      }
      return;
    }
    if (limit <= 0 || proxies.length <= limit) return speedTest(group.tag);
    for (final tag in fastestProxies(proxies, limit)) {
      await speedTest(tag);
    }
  }

  /// Tests the proxies [tags], a few at a time: also the ones keep top left at rest, each loaded
  /// for its test and left at rest after it. Whether the core took the test: false when there was
  /// nothing to test, the list is not loaded, or it failed, which the user is told here.
  Future<bool> urlTestProxies(List<String> tags) async {
    if (tags.isEmpty) return false;
    loggy.debug("testing ${tags.length} proxies");
    if (state case AsyncData()) {
      final tellFailed = _testFailedToast();
      await ref.read(hapticServiceProvider.notifier).lightImpact();
      return ref.read(proxyRepositoryProvider).urlTestProxies(tags).map((_) => true).getOrElse((err) {
        loggy.warning("error testing proxies", err);
        tellFailed();
        return false;
      }).run();
    }
    return false;
  }

  /// Tests [groupTag]'s proxies, or only the one proxy when given a proxy's tag (a tap on its ping).
  /// Whether the core took the test, as for [urlTestProxies].
  Future<bool> urlTest(String groupTag) async {
    loggy.debug("testing group: [$groupTag]");
    if (state case AsyncData()) {
      final tellFailed = _testFailedToast();
      await ref.read(hapticServiceProvider.notifier).lightImpact();
      return ref.read(proxyRepositoryProvider).urlTest(groupTag).map((_) => true).getOrElse((err) {
        loggy.warning("error testing group", err);
        tellFailed();
        return false;
      }).run();
    }
    return false;
  }

  // The tests run from taps that nothing awaits: a rethrown failure reached only the zone, which
  // logged it as an uncaught error, and the tap seemed ignored (#2838). Made before the test: by
  // the time the core answers the page may be left and this notifier disposed, and a disposed ref
  // throws when read.
  void Function() _testFailedToast() {
    final t = ref.read(translationsProvider).requireValue;
    final notifications = ref.read(inAppNotificationControllerProvider);
    return () => notifications.showErrorToast(t.pages.proxies.testFailed);
  }
}

/// How many of [items], rows of [shown], are proxies: its automatic modes are none. A routing rule's group has
/// its own, "lowest §rule-1§", told by their shown name; in a chain hop's group every group is one, as the core
/// takes no groups from the hop's profile.
int proxiesListed(OutboundGroup shown, Iterable<OutboundInfo> items) {
  final ofHop = isChainProfileGroupTag(shown.tag);
  return items
      .where((e) => !(e.isGroup && (ofHop || e.tagDisplay == lowestGroupTag || e.tagDisplay == balanceGroupTag)))
      .length;
}

/// The proxies that carry the traffic of [shown], a group the page shows, when its selection is one
/// of its automatic modes: the server "Fastest" is on, or the few "Auto" spreads the connections
/// over. [groups] are all the groups the core sent, which say what each uses
/// ([OutboundGroup.inUse]). Empty when the user picked a proxy, whose row is the selected one, and
/// when the mode chooses among all its proxies for each connection.
Set<String> proxiesInUse(OutboundGroup shown, List<OutboundGroup> groups) {
  final byTag = {for (final group in groups) group.tag: group};
  if (!byTag.containsKey(shown.selected)) return const {};
  final proxies = <String>{};
  final seen = <String>{};
  void follow(String tag) {
    if (!seen.add(tag)) return;
    final group = byTag[tag];
    if (group == null) {
      proxies.add(tag);
    } else {
      group.inUse.forEach(follow);
    }
  }

  follow(shown.selected);
  return proxies;
}

/// When each proxy of [items] that a test of the group reaches was last tested. The groups have no
/// test of their own, the ones keep top left at rest are not tested, nor are unreadable configs.
Map<String, Timestamp> testTimes(List<OutboundInfo> items) => {
  for (final e in items)
    if (!e.isGroup && !e.resting && !e.isInvalid) e.tag: e.urlTestTime,
};

/// How many of the proxies [asked] to be tested, each with its last test then, have no newer result
/// in [items]. One no longer listed is not waited for.
int waitingForTest(Map<String, Timestamp> asked, List<OutboundInfo> items) =>
    testTimes(items).entries.where((e) => asked[e.key] == e.value).length;

/// Orders proxies by one speed, then by the other speed, then by ping: upload first when
/// [uploadFirst], else download. For each speed, this run's results go first, the faster first, then
/// the ones from an earlier run (cached), the faster first, then none (0) or a failure (-1); a ping
/// that answered goes before one that did not, the lower first.
int compareBySpeeds(OutboundInfo a, OutboundInfo b, {required bool uploadFirst}) {
  // 0: measured in this run, 1: measured in an earlier run, 2: none or failed
  int tier(int speed, bool cached) => speed <= 0 ? 2 : (cached ? 1 : 0);
  int bySpeed(int x, bool xCached, int y, bool yCached) {
    final byTier = tier(x, xCached).compareTo(tier(y, yCached));
    return byTier != 0 ? byTier : (x > 0 ? y.compareTo(x) : 0);
  }

  final up = bySpeed(a.uploadSpeed.toInt(), a.uploadSpeedCached, b.uploadSpeed.toInt(), b.uploadSpeedCached);
  final down = bySpeed(a.downloadSpeed.toInt(), a.downloadSpeedCached, b.downloadSpeed.toInt(), b.downloadSpeedCached);
  final (first, second) = uploadFirst ? (up, down) : (down, up);
  if (first != 0) return first;
  if (second != 0) return second;
  bool answers(int delay) => delay > 0 && delay < 65000;
  final (x, y) = (a.urlTestDelay, b.urlTestDelay);
  if (answers(x) != answers(y)) return answers(x) ? -1 : 1;
  return answers(x) ? x.compareTo(y) : 0;
}

/// The [proxies] with no speed test result yet in [direction], of this run or an earlier one, and none
/// on its way; a failed test is a result. For both directions, those that lack either.
List<OutboundInfo> withoutSpeed(List<OutboundInfo> proxies, SpeedTestDirection direction) {
  bool upload(OutboundInfo e) => e.uploadSpeed.toInt() == 0 && !e.uploadTesting && !e.uploadQueued;
  bool download(OutboundInfo e) => e.downloadSpeed.toInt() == 0 && !e.downloadTesting && !e.downloadQueued;
  return proxies
      .where(
        (e) => switch (direction) {
          SpeedTestDirection.upload => upload(e),
          SpeedTestDirection.download => download(e),
          SpeedTestDirection.both => upload(e) || download(e),
        },
      )
      .toList();
}

/// The tags of the [count] proxies with the lowest ping that answered. A proxy not tested in this
/// run, as one keep top left at rest, counts by the ping the core kept from the run before
/// (sort_delay): left out, a test of "the fastest" only ever reached the proxies already in use.
List<String> fastestProxies(List<OutboundInfo> proxies, int count) {
  bool valid(int delay) => delay > 0 && delay < 65000;
  // 0: no answer known; one that failed in this run has none, whatever it did before
  int delayOf(OutboundInfo e) =>
      valid(e.urlTestDelay) ? e.urlTestDelay : (e.urlTestDelay == 0 && valid(e.sortDelay) ? e.sortDelay : 0);
  final answered = [
    for (final e in proxies)
      if (delayOf(e) > 0) e,
  ]..sort((a, b) => delayOf(a).compareTo(delayOf(b)));
  return answered.take(count).map((e) => e.tag).toList();
}
