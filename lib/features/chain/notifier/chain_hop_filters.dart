import 'package:hiddify/features/profile/data/profile_data_providers.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

final chainHopFiltersProvider = Provider<ChainHopFilters>(ChainHopFilters.new);

/// Which proxies a chain hop runs of the profile it takes them from, as the core gets it
/// (`profile.filter` of the hop): that profile's filter for a hop (UserOverride.hopFilter), not the
/// one it has as the main profile.
class ChainHopFilters {
  ChainHopFilters(this._ref);

  final Ref _ref;

  /// The profile whose proxies all run in the hop for a while, so the paused ones get a ping while the
  /// user chooses among them (KeepTopNotifier.wakeAll). It is never saved.
  String? awake;

  /// The filter of the profile [id]; null when the profile is gone.
  Future<Map<String, dynamic>?> of(String id) async {
    final profiles = await _ref.read(profileRepositoryProvider.future);
    final filter = (await profiles.getById(id).run()).toNullable()?.hopFilter;
    if (filter == null || awake != id) return filter;
    return {...filter, 'keep-top': -1}..remove('keep-tags');
  }
}
