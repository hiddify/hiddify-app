import 'dart:convert';

/// The backup file format: one JSON document holding the user's profiles and
/// settings, so a new phone or a reinstall can be set up from a single file.
///
/// The format is versioned ([currentVersion]). A reader accepts the versions
/// it knows and refuses the rest without touching anything, so importing a
/// file from a newer Hiddify can never half-apply.
///
/// A backup is a secret: subscription links carry their token, and a local
/// profile's content carries its server credentials. The UI says so before
/// the file is written; nothing here encrypts it.
class BackupFile {
  const BackupFile({
    required this.createdAt,
    required this.appVersion,
    required this.profiles,
    required this.settings,
    required this.preferences,
    this.version = currentVersion,
  });

  /// The format version this build writes.
  static const currentVersion = 1;

  /// The oldest format version this build can read.
  static const oldestSupportedVersion = 1;

  /// The marker that tells a Hiddify backup from any other JSON file.
  static const formatMarker = 'hiddify-backup';

  /// Refuse absurd files before decoding them: a backup of even a hundred
  /// profiles is far below this.
  static const maxBytes = 32 * 1024 * 1024;

  /// More profiles than anyone keeps; a file claiming more is not a backup.
  static const maxProfiles = 1000;

  final int version;
  final DateTime createdAt;

  /// The Hiddify version that wrote the file, for the preview and for support.
  final String appVersion;

  final List<BackupProfile> profiles;

  /// The core options, in the same shape the settings export writes
  /// (`ConfigOptionNotifier.exportJson`), so one importer reads both.
  final Map<String, dynamic>? settings;

  /// App preferences by their stored key, raw values only (bool/num/String).
  /// Only the keys in `BackupPreferences.keys` are ever written or read.
  final Map<String, Object?> preferences;

  bool get hasSettings => settings != null && settings!.isNotEmpty;
  int get remoteCount => profiles.where((p) => p.isRemote).length;
  int get localCount => profiles.length - remoteCount;

  Map<String, dynamic> toJson() => {
    'format': formatMarker,
    'version': version,
    'createdAt': createdAt.toUtc().toIso8601String(),
    'appVersion': appVersion,
    'profiles': [for (final profile in profiles) profile.toJson()],
    if (settings != null) 'settings': settings,
    'preferences': preferences,
  };

  String encode() => const JsonEncoder.withIndent('  ').convert(toJson());

  /// Reads [text] as a backup, or throws a [BackupFormatException] saying why
  /// it is not one. Nothing is applied by reading: the caller previews the
  /// result and only then restores, so a malformed file changes nothing.
  static BackupFile decode(String text) {
    if (text.length > maxBytes) {
      throw const BackupFormatException(BackupFormatProblem.tooLarge);
    }
    final Object? decoded;
    try {
      decoded = jsonDecode(text);
    } on FormatException {
      throw const BackupFormatException(BackupFormatProblem.notJson);
    }
    if (decoded is! Map<String, dynamic>) {
      throw const BackupFormatException(BackupFormatProblem.notBackup);
    }
    return fromJson(decoded);
  }

  static BackupFile fromJson(Map<String, dynamic> json) {
    if (json['format'] != formatMarker) {
      throw const BackupFormatException(BackupFormatProblem.notBackup);
    }
    final version = json['version'];
    if (version is! int || version < oldestSupportedVersion) {
      throw const BackupFormatException(BackupFormatProblem.notBackup);
    }
    if (version > currentVersion) {
      throw BackupFormatException(BackupFormatProblem.newerVersion, version: version);
    }
    final createdAt = DateTime.tryParse('${json['createdAt']}');
    if (createdAt == null) {
      throw const BackupFormatException(BackupFormatProblem.notBackup);
    }
    final appVersion = json['appVersion'];
    if (appVersion is! String) {
      throw const BackupFormatException(BackupFormatProblem.notBackup);
    }
    final rawProfiles = json['profiles'];
    if (rawProfiles is! List) {
      throw const BackupFormatException(BackupFormatProblem.notBackup);
    }
    if (rawProfiles.length > maxProfiles) {
      throw const BackupFormatException(BackupFormatProblem.tooLarge);
    }
    final profiles = <BackupProfile>[];
    for (final raw in rawProfiles) {
      profiles.add(BackupProfile.fromJson(raw));
    }
    final settings = switch (json['settings']) {
      null => null,
      final Map<String, dynamic> map => map,
      _ => throw const BackupFormatException(BackupFormatProblem.notBackup),
    };
    final preferences = <String, Object?>{};
    switch (json['preferences']) {
      case null:
        break;
      case final Map<String, dynamic> map:
        for (final MapEntry(:key, :value) in map.entries) {
          // raw preference values are scalars; anything else is not ours
          if (value is bool || value is num || value is String) {
            preferences[key] = value;
          }
        }
      default:
        throw const BackupFormatException(BackupFormatProblem.notBackup);
    }
    return BackupFile(
      version: version,
      createdAt: createdAt,
      appVersion: appVersion,
      profiles: profiles,
      settings: settings,
      preferences: preferences,
    );
  }
}

/// One profile in a backup: a remote subscription by its link, or a local
/// profile by its whole content. The user's own choices for it
/// ([userOverride], the stored `UserOverride` JSON) travel with it.
class BackupProfile {
  const BackupProfile({
    required this.name,
    required this.url,
    required this.content,
    required this.userOverride,
    required this.pinned,
    required this.active,
  });

  const BackupProfile.remote({
    required String name,
    required String url,
    Map<String, dynamic>? userOverride,
    bool pinned = false,
    bool active = false,
  }) : this(name: name, url: url, content: null, userOverride: userOverride, pinned: pinned, active: active);

  const BackupProfile.local({
    required String name,
    required String content,
    Map<String, dynamic>? userOverride,
    bool pinned = false,
    bool active = false,
  }) : this(name: name, url: null, content: content, userOverride: userOverride, pinned: pinned, active: active);

  final String name;

  /// The subscription link; null for a local profile.
  final String? url;

  /// The whole local config; null for a remote profile.
  final String? content;

  /// The stored `UserOverride` JSON, as `UserOverride.toJson` writes it.
  final Map<String, dynamic>? userOverride;

  final bool pinned;

  /// Whether this was the active profile when the backup was made. Restoring
  /// only activates it when nothing else is active yet (a fresh install).
  final bool active;

  bool get isRemote => url != null;

  /// What makes two profiles the same one for skipping duplicates: the link
  /// for a remote profile, the name and content for a local one.
  String get identity => isRemote ? 'url:$url' : 'local:$name\u0000$content';

  Map<String, dynamic> toJson() => {
    'name': name,
    'type': isRemote ? 'remote' : 'local',
    if (url != null) 'url': url,
    if (content != null) 'content': content,
    if (userOverride != null) 'userOverride': userOverride,
    if (pinned) 'pinned': true,
    if (active) 'active': true,
  };

  static BackupProfile fromJson(Object? raw) {
    if (raw is! Map<String, dynamic>) {
      throw const BackupFormatException(BackupFormatProblem.notBackup);
    }
    final name = raw['name'];
    if (name is! String || name.trim().isEmpty) {
      throw const BackupFormatException(BackupFormatProblem.notBackup);
    }
    final userOverride = switch (raw['userOverride']) {
      null => null,
      final Map<String, dynamic> map => map,
      _ => throw const BackupFormatException(BackupFormatProblem.notBackup),
    };
    final pinned = raw['pinned'] == true;
    final active = raw['active'] == true;
    switch (raw['type']) {
      case 'remote':
        final url = raw['url'];
        final uri = url is String ? Uri.tryParse(url) : null;
        if (uri == null || (uri.scheme != 'http' && uri.scheme != 'https') || uri.host.isEmpty) {
          throw const BackupFormatException(BackupFormatProblem.notBackup);
        }
        return BackupProfile.remote(
          name: name,
          url: url as String,
          userOverride: userOverride,
          pinned: pinned,
          active: active,
        );
      case 'local':
        final content = raw['content'];
        if (content is! String || content.trim().isEmpty) {
          throw const BackupFormatException(BackupFormatProblem.notBackup);
        }
        return BackupProfile.local(
          name: name,
          content: content,
          userOverride: userOverride,
          pinned: pinned,
          active: active,
        );
      default:
        throw const BackupFormatException(BackupFormatProblem.notBackup);
    }
  }
}

enum BackupFormatProblem {
  /// Not JSON at all.
  notJson,

  /// JSON, but not a Hiddify backup (wrong marker or shape).
  notBackup,

  /// A backup from a newer Hiddify than this build understands.
  newerVersion,

  /// Bigger, or more profiles, than a backup can be.
  tooLarge,
}

class BackupFormatException implements Exception {
  const BackupFormatException(this.problem, {this.version});

  final BackupFormatProblem problem;

  /// The file's format version, for [BackupFormatProblem.newerVersion].
  final int? version;

  @override
  String toString() => 'BackupFormatException($problem${version == null ? '' : ', version $version'})';
}

/// What a restore did, for the result message.
class BackupRestoreResult {
  const BackupRestoreResult({
    required this.added,
    required this.skippedDuplicates,
    required this.failed,
    required this.settingsApplied,
    required this.preferencesApplied,
  });

  final int added;
  final int skippedDuplicates;

  /// Profiles the core or the network refused; the rest still restored.
  final int failed;

  final bool settingsApplied;
  final int preferencesApplied;
}

/// The app preferences a backup carries: the user's choices, not this
/// install's state. Crash bookkeeping, window geometry, consent timestamps
/// and "started by user" stay behind, so a restore never resurrects them.
abstract class BackupPreferences {
  static const keys = <String>{
    'intro_completed',
    'per_app_proxy_include_list',
    'per_app_proxy_exclude_list',
    'per_app_proxy_enabled',
    'per_app_proxy_mode',
    'quick_settings_items',
    'mark_new_profile_active',
    'dynamic_notification',
    'beta_updates',
    'auto_check_updates',
    'external_control',
    'silent_start',
    'keep_in_dock',
    'tray_mode_letter',
    'disable_memory_limit',
    'always_on_vpn',
    'action_at_close',
    'profiles_sort',
    'show_sleeping_proxies',
    'log-buffer-size',
    'log-filter-level',
  };
}
