import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/features/backup/model/backup_file.dart';

BackupFile sample() => BackupFile(
  createdAt: DateTime.utc(2026, 12, 31, 12),
  appVersion: '6.2.2',
  profiles: const [
    BackupProfile.remote(
      name: 'Sub',
      url: 'https://example.com/sub?token=secret',
      userOverride: {'version': 3, 'name': 'Sub', 'keepTop': 5},
      pinned: true,
      active: true,
    ),
    BackupProfile.local(name: 'Local', content: '{"outbounds":[]}'),
  ],
  settings: const {'region': 'ir', 'enable-tun': true},
  preferences: const {'beta_updates': true, 'log-buffer-size': 2000},
);

void main() {
  group('round trip', () {
    test('encode then decode keeps everything', () {
      final decoded = BackupFile.decode(sample().encode());
      expect(decoded.version, BackupFile.currentVersion);
      expect(decoded.createdAt, DateTime.utc(2026, 12, 31, 12));
      expect(decoded.appVersion, '6.2.2');
      expect(decoded.profiles, hasLength(2));
      expect(decoded.remoteCount, 1);
      expect(decoded.localCount, 1);
      expect(decoded.profiles.first.url, 'https://example.com/sub?token=secret');
      expect(decoded.profiles.first.pinned, isTrue);
      expect(decoded.profiles.first.active, isTrue);
      expect(decoded.profiles.first.userOverride?['keepTop'], 5);
      expect(decoded.profiles.last.content, '{"outbounds":[]}');
      expect(decoded.settings?['region'], 'ir');
      expect(decoded.hasSettings, isTrue);
      expect(decoded.preferences['beta_updates'], isTrue);
      expect(decoded.preferences['log-buffer-size'], 2000);
    });

    test('no settings stays no settings', () {
      final backup = BackupFile(
        createdAt: DateTime.utc(2026),
        appVersion: '6.2.2',
        profiles: const [],
        settings: null,
        preferences: const {},
      );
      final decoded = BackupFile.decode(backup.encode());
      expect(decoded.settings, isNull);
      expect(decoded.hasSettings, isFalse);
      expect(decoded.profiles, isEmpty);
    });

    test('identity separates remote links from local content', () {
      const a = BackupProfile.remote(name: 'A', url: 'https://example.com/a');
      const b = BackupProfile.remote(name: 'B', url: 'https://example.com/a');
      const c = BackupProfile.local(name: 'A', content: 'x');
      const d = BackupProfile.local(name: 'A', content: 'y');
      expect(a.identity, b.identity);
      expect(c.identity, isNot(d.identity));
      expect(a.identity, isNot(c.identity));
    });
  });

  group('validation', () {
    BackupFormatProblem problemOf(String text) {
      try {
        BackupFile.decode(text);
      } on BackupFormatException catch (e) {
        return e.problem;
      }
      fail('expected a BackupFormatException');
    }

    Map<String, dynamic> validJson() => jsonDecode(sample().encode()) as Map<String, dynamic>;

    test('not JSON', () {
      expect(problemOf('hello'), BackupFormatProblem.notJson);
      expect(problemOf(''), BackupFormatProblem.notJson);
    });

    test('JSON but not a backup', () {
      expect(problemOf('{"region":"ir"}'), BackupFormatProblem.notBackup);
      expect(problemOf('[1,2]'), BackupFormatProblem.notBackup);
      expect(problemOf('"text"'), BackupFormatProblem.notBackup);
    });

    test('wrong marker', () {
      final json = validJson()..['format'] = 'something-else';
      expect(problemOf(jsonEncode(json)), BackupFormatProblem.notBackup);
    });

    test('newer version is refused with its version', () {
      final json = validJson()..['version'] = BackupFile.currentVersion + 1;
      try {
        BackupFile.decode(jsonEncode(json));
        fail('expected a BackupFormatException');
      } on BackupFormatException catch (e) {
        expect(e.problem, BackupFormatProblem.newerVersion);
        expect(e.version, BackupFile.currentVersion + 1);
      }
    });

    test('missing or broken fields', () {
      for (final key in ['version', 'createdAt', 'appVersion', 'profiles']) {
        final json = validJson()..remove(key);
        expect(problemOf(jsonEncode(json)), BackupFormatProblem.notBackup, reason: key);
      }
      final badDate = validJson()..['createdAt'] = 'yesterday';
      expect(problemOf(jsonEncode(badDate)), BackupFormatProblem.notBackup);
    });

    test('a profile must be a remote link or local content', () {
      Map<String, dynamic> withProfile(Object? profile) => validJson()..['profiles'] = [profile];
      expect(problemOf(jsonEncode(withProfile('nope'))), BackupFormatProblem.notBackup);
      expect(
        problemOf(jsonEncode(withProfile({'name': '', 'type': 'remote', 'url': 'https://example.com'}))),
        BackupFormatProblem.notBackup,
      );
      expect(
        problemOf(jsonEncode(withProfile({'name': 'A', 'type': 'remote', 'url': 'ftp://example.com'}))),
        BackupFormatProblem.notBackup,
      );
      expect(
        problemOf(jsonEncode(withProfile({'name': 'A', 'type': 'remote', 'url': 'not a url'}))),
        BackupFormatProblem.notBackup,
      );
      expect(
        problemOf(jsonEncode(withProfile({'name': 'A', 'type': 'local', 'content': '  '}))),
        BackupFormatProblem.notBackup,
      );
      expect(problemOf(jsonEncode(withProfile({'name': 'A', 'type': 'mystery'}))), BackupFormatProblem.notBackup);
      expect(
        problemOf(jsonEncode(withProfile({'name': 'A', 'type': 'local', 'content': 'x', 'userOverride': 'no'}))),
        BackupFormatProblem.notBackup,
      );
    });

    test('settings and preferences must be objects', () {
      final badSettings = validJson()..['settings'] = 'fast';
      expect(problemOf(jsonEncode(badSettings)), BackupFormatProblem.notBackup);
      final badPrefs = validJson()..['preferences'] = [1];
      expect(problemOf(jsonEncode(badPrefs)), BackupFormatProblem.notBackup);
    });

    test('non-scalar preference values are dropped, not fatal', () {
      final json = validJson()
        ..['preferences'] = {
          'beta_updates': true,
          'nested': {'a': 1},
          'list': [1, 2],
        };
      final decoded = BackupFile.decode(jsonEncode(json));
      expect(decoded.preferences, {'beta_updates': true});
    });

    test('too many profiles', () {
      final json = validJson()
        ..['profiles'] = [
          for (var i = 0; i <= BackupFile.maxProfiles; i++)
            {'name': 'P$i', 'type': 'remote', 'url': 'https://example.com/$i'},
        ];
      expect(problemOf(jsonEncode(json)), BackupFormatProblem.tooLarge);
    });
  });
}
