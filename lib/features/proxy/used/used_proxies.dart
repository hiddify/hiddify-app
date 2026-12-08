import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/features/profile/notifier/active_profile_notifier.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';

part 'used_proxies.g.dart';

/// The tags of the active profile's proxies the user picked before, of this run and the earlier
/// ones: in a profile of many proxies, the ones already tried are told from the others. Kept per
/// profile, and forgotten with it.
@Riverpod(keepAlive: true)
class UsedProxies extends _$UsedProxies {
  @override
  Set<String> build() {
    final String? profileId = ref.watch(activeProfileProvider.select((profile) => profile.value?.id));

    if (profileId == null) {
      return const {};
    }
    return {...?_prefs.getStringList(_key(profileId))};
  }

  SharedPreferences get _prefs => ref.read(sharedPreferencesProvider).requireValue;

  /// Remembers [tag] as used in the active profile.
  Future<void> mark(String tag) async {
    final String? profileId = ref.read(activeProfileProvider).value?.id;
    if (profileId == null || state.contains(tag)) return;
    state = {...state, tag};
    await _prefs.setStringList(_key(profileId), state.toList());
  }

  /// Forgets the proxies used in the active profile.
  Future<void> clear() async {
    final String? profileId = ref.read(activeProfileProvider).value?.id;
    if (profileId == null) return;
    state = const {};
    await _prefs.remove(_key(profileId));
  }

  /// Forgets the proxies used in the profile [profileId], once it is deleted.
  static Future<void> forget(SharedPreferences prefs, String profileId) => prefs.remove(_key(profileId));

  static String _key(String profileId) => 'proxies_used.$profileId';
}
