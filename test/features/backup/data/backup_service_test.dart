import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/features/backup/data/backup_service.dart';
import 'package:hiddify/features/backup/model/backup_file.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:shared_preferences/shared_preferences.dart';

ProfileEntity remote(String id, String url, {String name = 'Sub'}) =>
    ProfileEntity.remote(id: id, active: false, name: name, url: url, lastUpdate: DateTime.utc(2026));

ProfileEntity local(String id, String name) =>
    ProfileEntity.local(id: id, active: false, name: name, lastUpdate: DateTime.utc(2026));

BackupFile backupOf(List<BackupProfile> profiles) => BackupFile(
  createdAt: DateTime.utc(2026),
  appVersion: '6.2.2',
  profiles: profiles,
  settings: null,
  preferences: const {},
);

void main() {
  group('duplicateCount', () {
    test('a remote profile already here by link counts', () {
      final backup = backupOf(const [
        BackupProfile.remote(name: 'Sub', url: 'https://example.com/sub'),
        BackupProfile.remote(name: 'New', url: 'https://example.com/new'),
      ]);
      expect(BackupService.duplicateCount(backup, [remote('1', 'https://example.com/sub')]), 1);
    });

    test('the same link twice in one backup counts once as duplicate', () {
      final backup = backupOf(const [
        BackupProfile.remote(name: 'A', url: 'https://example.com/sub'),
        BackupProfile.remote(name: 'B', url: 'https://example.com/sub'),
      ]);
      expect(BackupService.duplicateCount(backup, const []), 1);
    });

    test('a local profile already here by name counts', () {
      final backup = backupOf(const [BackupProfile.local(name: 'Local', content: 'x')]);
      expect(BackupService.duplicateCount(backup, [local('1', 'Local')]), 1);
      expect(BackupService.duplicateCount(backup, [local('1', 'Other')]), 0);
    });

    test('with contents known, same name but other content is not a duplicate', () {
      final backup = backupOf(const [BackupProfile.local(name: 'Local', content: 'new')]);
      expect(BackupService.duplicateCount(backup, [local('1', 'Local')], existingLocalContents: {'1': 'old'}), 0);
      expect(BackupService.duplicateCount(backup, [local('1', 'Local')], existingLocalContents: {'1': 'new'}), 1);
    });
  });

  group('preferences', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({
        'beta_updates': true,
        'log-buffer-size': 500,
        'started_by_user': true,
        'window_position': '10,20',
        'unrelated': 'x',
      });
    });

    test('only allowlisted, set keys are read', () async {
      final prefs = await SharedPreferences.getInstance();
      final values = BackupService.readPreferences(prefs);
      expect(values['beta_updates'], isTrue);
      expect(values['log-buffer-size'], 500);
      expect(values.containsKey('started_by_user'), isFalse);
      expect(values.containsKey('window_position'), isFalse);
      expect(values.containsKey('unrelated'), isFalse);
    });

    test('apply writes allowlisted keys and ignores the rest', () async {
      final prefs = await SharedPreferences.getInstance();
      final applied = await BackupService.applyPreferences(prefs, {
        'beta_updates': false,
        'profiles_sort': 'name:ascending',
        'started_by_user': false,
        'unknown_key': true,
      });
      expect(applied, 2);
      expect(prefs.getBool('beta_updates'), isFalse);
      expect(prefs.getString('profiles_sort'), 'name:ascending');
      // untouched: not in the allowlist
      expect(prefs.getBool('started_by_user'), isTrue);
      expect(prefs.containsKey('unknown_key'), isFalse);
    });

    test('apply keeps types apart', () async {
      final prefs = await SharedPreferences.getInstance();
      await BackupService.applyPreferences(prefs, {'log-buffer-size': 2000, 'action_at_close': 'exit'});
      expect(prefs.getInt('log-buffer-size'), 2000);
      expect(prefs.getString('action_at_close'), 'exit');
    });
  });
}
