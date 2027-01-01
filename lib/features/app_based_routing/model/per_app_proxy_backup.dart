import 'dart:convert';

import 'package:freezed_annotation/freezed_annotation.dart';

part 'per_app_proxy_backup.freezed.dart';
part 'per_app_proxy_backup.g.dart';

@freezed
abstract class PerAppProxyBackup with _$PerAppProxyBackup {
  const factory PerAppProxyBackup({
    @Default(PerAppProxyBackupMode()) PerAppProxyBackupMode include,
    @Default(PerAppProxyBackupMode()) PerAppProxyBackupMode exclude,
  }) = _PerAppProxyBackup;

  factory PerAppProxyBackup.fromJson(Map<String, Object?> json) => _$PerAppProxyBackupFromJson(json);

  /// Reads an exported list, from the clipboard or a file. The files older versions saved hold the JSON as a
  /// JSON string. The error for any other text does not quote it: it goes to the log, and the clipboard may hold
  /// a link or a password.
  static PerAppProxyBackup parse(String input) {
    Object? json;
    try {
      json = jsonDecode(input);
      if (json is String) json = jsonDecode(json);
    } on FormatException {
      json = null;
    }
    if (json is! Map) throw const FormatException('Not an app list');
    return PerAppProxyBackup.fromJson(json.cast());
  }
}

@freezed
abstract class PerAppProxyBackupMode with _$PerAppProxyBackupMode {
  const factory PerAppProxyBackupMode({@Default([]) List<String> selected, @Default([]) List<String> deselected}) =
      _PerAppProxyBackupMode;

  factory PerAppProxyBackupMode.fromJson(Map<String, Object?> json) => _$PerAppProxyBackupModeFromJson(json);
}
