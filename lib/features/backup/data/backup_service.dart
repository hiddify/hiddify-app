import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:hiddify/core/app_info/app_info_provider.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/features/backup/model/backup_file.dart';
import 'package:hiddify/features/profile/data/profile_data_providers.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/settings/notifier/config_option/config_option_notifier.dart';
import 'package:hiddify/utils/custom_loggers.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

final backupServiceProvider = Provider<BackupService>((ref) => BackupService(ref));

/// Builds, writes, reads and restores [BackupFile]s, and resets the settings
/// to their defaults. The page asks; this does the work, so the whole flow
/// can be tested with fakes for the profile repository and preferences.
class BackupService with AppLogger {
  BackupService(this._ref);

  final Ref _ref;

  /// The profiles as they are now, for the preview counts and for telling a
  /// duplicate from a new profile.
  Future<List<ProfileEntity>> currentProfiles() async {
    final repo = await _ref.read(profileRepositoryProvider.future);
    return repo.watchAll().first.then((e) => e.getOrElse((l) => throw l));
  }

  /// A backup of everything as it stands: every profile (remote by link,
  /// local by content), the core options with their private values (a backup
  /// the user keeps for themselves, unlike the anonymous options export),
  /// and the app preferences in [BackupPreferences.keys].
  Future<BackupFile> buildBackup() async {
    final repo = await _ref.read(profileRepositoryProvider.future);
    final profiles = await currentProfiles();
    final backedUp = <BackupProfile>[];
    for (final profile in profiles) {
      final override = profile.userOverride?.toJson();
      switch (profile) {
        case RemoteProfileEntity(:final name, :final url, :final pinned, :final active):
          backedUp.add(
            BackupProfile.remote(name: name, url: url, userOverride: override, pinned: pinned, active: active),
          );
        case LocalProfileEntity(:final id, :final name, :final pinned, :final active):
          final content = await repo.getRawConfig(id).run().then((e) => e.getOrElse((l) => throw l));
          backedUp.add(
            BackupProfile.local(name: name, content: content, userOverride: override, pinned: pinned, active: active),
          );
      }
    }
    final settingsJson = await _ref.read(configOptionNotifierProvider.notifier).exportJson(excludePrivate: false);
    final prefs = _ref.read(sharedPreferencesProvider).requireValue;
    return BackupFile(
      createdAt: DateTime.now(),
      appVersion: await _appVersion(),
      profiles: backedUp,
      settings: settingsJson == null ? null : jsonDecode(settingsJson) as Map<String, dynamic>,
      preferences: readPreferences(prefs),
    );
  }

  Future<String> _appVersion() async {
    try {
      final info = await _ref.read(appInfoProvider.future);
      return info.version;
    } catch (_) {
      return '';
    }
  }

  /// The backed-up preferences as stored, only the allowlisted keys that are
  /// actually set (an unset key restores as its default, which is right).
  static Map<String, Object?> readPreferences(SharedPreferences prefs) {
    final values = <String, Object?>{};
    for (final key in BackupPreferences.keys) {
      final value = prefs.get(key);
      if (value is bool || value is num || value is String) {
        values[key] = value;
      }
    }
    return values;
  }

  /// Writes [backup] to a file the user picks; false when they cancel.
  /// The picker writes the bytes itself, on every platform.
  Future<bool> saveBackupFile(BackupFile backup) async {
    final stamp = backup.createdAt.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    final name =
        'hiddify-backup-${stamp.year}${two(stamp.month)}${two(stamp.day)}-'
        '${two(stamp.hour)}${two(stamp.minute)}.json';
    final saved = await FilePicker.saveFile(fileName: name, bytes: utf8.encode(backup.encode()));
    return saved != null;
  }

  /// Picks a backup file and reads it, without applying anything. Null when
  /// the user cancels; a [BackupFormatException] when the file is not a
  /// backup this build can read.
  Future<BackupFile?> pickBackupFile() async {
    final picked = await FilePicker.pickFile(type: FileType.custom, allowedExtensions: ['json']);
    if (picked == null) return null;
    final bytes = await picked.readAsBytes();
    if (bytes.length > BackupFile.maxBytes) {
      throw const BackupFormatException(BackupFormatProblem.tooLarge);
    }
    return BackupFile.decode(utf8.decode(bytes));
  }

  /// How many of [backup]'s profiles are already here, by [BackupProfile.identity]
  /// against [existing] (remote by link; local by name and content, which
  /// needs the stored contents, so local duplicates are matched by name when
  /// [existingLocalContents] is not given).
  static int duplicateCount(
    BackupFile backup,
    List<ProfileEntity> existing, {
    Map<String, String> existingLocalContents = const {},
  }) {
    final identities = <String>{
      for (final profile in existing)
        switch (profile) {
          RemoteProfileEntity(:final url) => 'url:$url',
          LocalProfileEntity(:final id, :final name) =>
            existingLocalContents.containsKey(id)
                ? 'local:$name\u0000${existingLocalContents[id]}'
                : 'local-name:$name',
        },
    };
    var duplicates = 0;
    final seen = <String>{};
    for (final profile in backup.profiles) {
      final identity = profile.isRemote || existingLocalContents.isNotEmpty
          ? profile.identity
          : 'local-name:${profile.name}';
      if (identities.contains(identity) || !seen.add(profile.identity)) {
        duplicates++;
      }
    }
    return duplicates;
  }

  /// Restores [backup]: settings and preferences first (so a profile added
  /// after them is read with them), then every profile that is not already
  /// here. A profile that fails (offline subscription, refused config) is
  /// counted and the rest still restore. The backup's active profile is
  /// activated only when nothing is active yet, so restoring onto a working
  /// install never switches the user's profile under them.
  Future<BackupRestoreResult> restore(BackupFile backup) async {
    final repo = await _ref.read(profileRepositoryProvider.future);
    var settingsApplied = false;
    if (backup.hasSettings) {
      await _ref.read(configOptionNotifierProvider.notifier).importJson(jsonEncode(backup.settings));
      settingsApplied = true;
    }
    final preferencesApplied = await applyPreferences(
      _ref.read(sharedPreferencesProvider).requireValue,
      backup.preferences,
    );

    final existing = await currentProfiles();
    final existingUrls = {
      for (final profile in existing)
        if (profile is RemoteProfileEntity) profile.url,
    };
    final existingLocalNames = {
      for (final profile in existing)
        if (profile is LocalProfileEntity) profile.name,
    };
    final hadActive = existing.any((profile) => profile.active);

    var added = 0;
    var skipped = 0;
    var failed = 0;
    String? activateId;
    final seen = <String>{};
    for (final profile in backup.profiles) {
      if (!seen.add(profile.identity) ||
          (profile.isRemote ? existingUrls.contains(profile.url) : existingLocalNames.contains(profile.name))) {
        skipped++;
        continue;
      }
      final override = _userOverrideOf(profile);
      try {
        if (profile.isRemote) {
          final result = await repo.upsertRemote(profile.url!, userOverride: override).run();
          if (result.isLeft()) {
            failed++;
            continue;
          }
          added++;
          existingUrls.add(profile.url!);
          if (profile.active && !hadActive) {
            final now = await currentProfiles();
            activateId = now.whereType<RemoteProfileEntity>().where((p) => p.url == profile.url).firstOrNull?.id;
          }
        } else {
          final result = await repo.addLocal(profile.content!, userOverride: override).run();
          switch (result) {
            case final right when right.isRight():
              added++;
              existingLocalNames.add(profile.name);
              if (profile.active && !hadActive) {
                activateId = right.getOrElse((_) => '');
              }
            default:
              failed++;
          }
        }
      } catch (e) {
        // the type alone: the profile can carry a token or a password
        loggy.warning('backup profile not restored: ${e.runtimeType}');
        failed++;
      }
    }
    if (activateId != null && activateId.isNotEmpty) {
      await repo.setAsActive(activateId).run();
    }
    return BackupRestoreResult(
      added: added,
      skippedDuplicates: skipped,
      failed: failed,
      settingsApplied: settingsApplied,
      preferencesApplied: preferencesApplied,
    );
  }

  /// The profile's own choices, with its name: a remote profile restored from
  /// its link would otherwise take the subscription's title, not the name the
  /// user knew it by. A broken override is dropped, never fatal.
  static UserOverride? _userOverrideOf(BackupProfile profile) {
    try {
      final stored = profile.userOverride;
      if (stored == null) return UserOverride(name: profile.name);
      final override = UserOverride.fromJson(stored.cast<String, Object?>());
      // the chain hop and the opening password belong to this install's
      // profiles; the password still travels, it opens this subscription
      return override.copyWith(name: override.name ?? profile.name, chainProfileId: null);
    } catch (_) {
      return UserOverride(name: profile.name);
    }
  }

  /// Writes the allowlisted preferences from a backup; returns how many were
  /// applied. Unknown keys and wrong-typed values are ignored, so a backup
  /// from another version restores what this build understands.
  static Future<int> applyPreferences(SharedPreferences prefs, Map<String, Object?> values) async {
    var applied = 0;
    for (final MapEntry(:key, :value) in values.entries) {
      if (!BackupPreferences.keys.contains(key)) continue;
      final ok = switch (value) {
        final bool v => await prefs.setBool(key, v),
        final int v => await prefs.setInt(key, v),
        final double v => await prefs.setDouble(key, v),
        final String v => await prefs.setString(key, v),
        _ => false,
      };
      if (ok) applied++;
    }
    return applied;
  }

  /// Settings back to their defaults: the core options (as the settings
  /// menu's reset does, including a fresh LAN sharing password) and the app
  /// preferences a backup carries. Profiles are not touched.
  Future<void> resetSettings() async {
    await _ref.read(configOptionNotifierProvider.notifier).resetOption();
    final prefs = _ref.read(sharedPreferencesProvider).requireValue;
    for (final key in BackupPreferences.keys) {
      await prefs.remove(key);
    }
    // the preference providers read once at build; rebuilding them is what
    // makes the reset visible without a restart
    _ref.invalidate(sharedPreferencesProvider);
  }
}
