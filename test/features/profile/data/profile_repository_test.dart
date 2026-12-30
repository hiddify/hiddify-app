import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:hiddify/core/db/db.dart';
import 'package:hiddify/features/profile/data/profile_data_mapper.dart';
import 'package:hiddify/features/profile/data/profile_data_source.dart';
import 'package:hiddify/features/profile/data/profile_parser.dart';
import 'package:hiddify/features/profile/data/profile_path_resolver.dart';
import 'package:hiddify/features/profile/data/profile_repository.dart';
import 'package:hiddify/features/profile/model/duplicate_profile_choice.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/profile/model/profile_failure.dart';
import 'package:hiddify/features/profile/model/profile_sort_enum.dart';
import 'package:hiddify/features/profile/model/received_subscription.dart';
import 'package:hiddify/features/profile/model/skipped_links.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service.dart';
import 'package:hiddify/singbox/model/singbox_config_enum.dart';

/// Writes the temp file inside the task, like the real download does.
class _FakeParser implements ProfileParser {
  /// What the server sends, and its headers.
  static const body = '<html><body>Sign in</body></html>';
  static const headers = {
    'content-type': 'text/html',
    'set-cookie': ['a=1', 'b=2'],
  };

  TaskEither<ProfileFailure, ProfileEntriesCompanion> _download(String tempFilePath, ReceivedCallback? onReceived) =>
      TaskEither(() async {
        await File(tempFilePath).writeAsString(body);
        onReceived?.call(ReceivedSubscription(body: utf8.encode(body), headers: headers));
        onDownload?.call();
        return right(saved);
      });

  /// What the user does while the download runs.
  void Function()? onDownload;

  /// What the parser gives to save.
  var saved = const ProfileEntriesCompanion();

  @override
  TaskEither<ProfileFailure, ProfileEntriesCompanion> addLocal({
    required String id,
    required String content,
    required String tempFilePath,
    required UserOverride? userOverride,
  }) => TaskEither.right(const ProfileEntriesCompanion());

  @override
  TaskEither<ProfileFailure, ProfileEntriesCompanion> addRemote({
    required String id,
    required String url,
    required String tempFilePath,
    required UserOverride? userOverride,
    CancelToken? cancelToken,
    DownloadRetryCallback? onRetry,
    ReceivedCallback? onReceived,
  }) => _download(tempFilePath, onReceived);

  @override
  TaskEither<ProfileFailure, ProfileEntriesCompanion> updateRemote({
    required RemoteProfileEntity rp,
    required String tempFilePath,
    CancelToken? cancelToken,
    DownloadRetryCallback? onRetry,
    ReceivedCallback? onReceived,
  }) => _download(tempFilePath, onReceived);

  @override
  Either<ProfileFailure, ProfileEntriesCompanion> offlineUpdate({
    required ProfileEntity profile,
    required String tempFilePath,
  }) => right(saved);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeDataSource implements ProfileDataSource {
  _FakeDataSource([this.entry, this.entries = const []]);

  ProfileEntry? entry;
  final List<ProfileEntry> entries;

  @override
  Stream<List<ProfileEntry>> watchAll({required ProfilesSort sort, required SortMode sortMode}) =>
      Stream.value(entries);

  @override
  Future<ProfileEntry?> getById(String id) async => entry?.id == id ? entry : null;

  // the link itself, as the DAO finds it
  @override
  Future<ProfileEntry?> getByUrl(String url) async => entry?.url?.toLowerCase() == url.toLowerCase() ? entry : null;

  /// The profiles a new add inserted, in order.
  final inserts = <ProfileEntriesCompanion>[];

  @override
  Future<void> insert(ProfileEntriesCompanion entry) async => inserts.add(entry);

  /// The edits made, in order.
  final edits = <(String, ProfileEntriesCompanion)>[];

  @override
  Future<void> edit(String id, ProfileEntriesCompanion entry) async => edits.add((id, entry));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _UnusedCore implements HiddifyCoreService {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _UnusedOptions implements ConfigOptionRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Stands in for the core check: it records whether the temp file still exists when the config is validated.
class _Repo extends ProfileRepositoryImpl {
  _Repo(ProfileDataSource dataSource, ProfilePathResolver paths, {this.valid = true, _FakeParser? parser})
    : super(
        profileDataSource: dataSource,
        profilePathResolver: paths,
        singbox: _UnusedCore(),
        configOptionRepository: _UnusedOptions(),
        profileParser: parser ?? _FakeParser(),
      );

  final bool valid;
  bool? tempFileSeen;

  /// What the core was given to read.
  String? given;

  /// What the core writes at the config path when the profile is valid.
  String converted = '{}';

  /// The links the core says it could not read.
  SkippedLinks? skipped;

  /// The password that opens the content; null when it is not locked.
  String? lockedWith;

  /// The passwords the content was read with, in order.
  final tried = <String?>[];

  @override
  TaskEither<ProfileFailure, Unit> validateConfig(
    String path,
    String tempPath,
    String? profileOverride,
    bool debug, {
    String? password,
    SkippedLinksCallback? onSkipped,
  }) =>
      TaskEither(() async {
        tempFileSeen = File(tempPath).existsSync();
        given = await File(tempPath).readAsString();
        tried.add(password);
        if (lockedWith != null && password != lockedWith) {
          return left(const ProfileFailure.invalidConfig('locked', null, null, true));
        }
        if (!valid) return left(const ProfileFailure.invalidConfig());
        // as the core does: the converted config at the path it is given
        await File(path).writeAsString(converted);
        if (skipped case final skipped?) onSkipped?.call(skipped);
        return right(unit);
      });
}

void main() {
  late Directory root;
  late ProfilePathResolver paths;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('hiddify_profile_test');
    paths = ProfilePathResolver(root);
    await paths.directory.create();
  });

  tearDown(() => root.delete(recursive: true));

  /// The `<id>.tmp.json` files left in the configs folder.
  List<String> leftTempFiles() =>
      paths.directory.listSync().map((f) => f.path).where((path) => path.endsWith('.tmp.json')).toList();

  final remoteEntry = ProfileEntry(
    id: 'remote-id',
    type: ProfileType.remote,
    active: true,
    name: 'remote',
    url: 'https://example.com/sub',
    lastUpdate: DateTime(2026),
    pinned: false,
  );

  test("the links the core could not read are told to the one who adds or updates (#3016)", () async {
    const SkippedLinks skipped = (count: 2, reason: "vless:// unknown transport type: x", links: []);
    for (final stored in [null, remoteEntry]) {
      final told = <SkippedLinks>[];
      final repo = _Repo(_FakeDataSource(stored), paths)..skipped = skipped;
      final result = await repo.upsertRemote("https://example.com/sub", onSkipped: told.add).run();
      expect(result.isRight(), true);
      expect(told, [skipped]);
    }
    final told = <SkippedLinks>[];
    final repo = _Repo(_FakeDataSource(), paths)..skipped = skipped;
    expect((await repo.addLocal("vless://a", onSkipped: told.add).run()).isRight(), true);
    expect(told, [skipped]);
  });

  // hiddify-app#3116: a VPN config from a link was saved without asking for its credentials
  test("the content of a new subscription is completed before the core reads it, an update's is not", () async {
    final asked = <String>[];
    Future<String> complete(String content) async {
      asked.add(content);
      return 'completed';
    }

    final added = _Repo(_FakeDataSource(), paths);
    expect((await added.upsertRemote('https://example.com/sub', completeContent: complete).run()).isRight(), true);
    expect(asked, [_FakeParser.body]);
    expect(added.given, 'completed');

    final updated = _Repo(_FakeDataSource(remoteEntry), paths);
    expect((await updated.upsertRemote('https://example.com/sub', completeContent: complete).run()).isRight(), true);
    expect(asked, hasLength(1));
    expect(updated.given, _FakeParser.body);
  });

  // hiddify-app#3185: a subscription locked with an opening password failed as one with no server
  group('a subscription locked with a password', () {
    const url = 'https://example.com/sub';
    UserOverride? kept(ProfileEntriesCompanion entry) => UserOverride.fromStr(entry.userOverride.value);

    /// Answers with [passwords] in order; [asked] gets whether each question followed a wrong one.
    OpeningPasswordCallback answers(List<String?> passwords, List<bool> asked) => ({required wrong}) async {
      asked.add(wrong);
      return passwords[asked.length - 1];
    };

    test('added: asks until it opens, and keeps the password with the name given', () async {
      final source = _FakeDataSource();
      final asked = <bool>[];
      final repo = _Repo(source, paths)..lockedWith = 'secret';
      final result = await repo
          .upsertRemote(
            url,
            userOverride: const UserOverride(name: 'mine'),
            askPassword: answers(['bad', 'secret'], asked),
          )
          .run();
      expect(result.isRight(), true);
      expect(asked, [false, true]);
      expect(repo.tried, [null, 'bad', 'secret']);
      expect(kept(source.inserts.single), const UserOverride(name: 'mine', openingPassword: 'secret'));
    });

    test('cancelled: nothing is added, and the failure carries what was received', () async {
      final source = _FakeDataSource();
      final repo = _Repo(source, paths)..lockedWith = 'secret';
      final result = await repo.upsertRemote(url, askPassword: answers([null], [])).run();
      final failure = result.getLeft().toNullable()! as ProfileInvalidConfigFailure;
      expect(failure.needPassword, true);
      expect(failure.received?.text, _FakeParser.body);
      expect(source.inserts, isEmpty);
      expect(leftTempFiles(), isEmpty);
    });

    test('updated: opens with the password kept, asking nobody', () async {
      final source = _FakeDataSource(
        remoteEntry.copyWith(userOverride: Value(const UserOverride(openingPassword: 'secret').toStr())),
      );
      final repo = _Repo(source, paths)..lockedWith = 'secret';
      expect((await repo.upsertRemote(url, profileId: remoteEntry.id).run()).isRight(), true);
      expect(repo.tried, ['secret']);
      expect(source.edits.single.$2.userOverride.present, false);
    });

    test('updated after its password changed: fails with nobody to ask, else keeps the new one', () async {
      final source = _FakeDataSource(
        remoteEntry.copyWith(userOverride: Value(const UserOverride(keepTop: 3, openingPassword: 'old').toStr())),
      );
      final repo = _Repo(source, paths)..lockedWith = 'new';
      expect((await repo.upsertRemote(url, profileId: remoteEntry.id).run()).isLeft(), true);
      expect(source.edits, isEmpty);
      final asked = <bool>[];
      final result = await repo.upsertRemote(url, profileId: remoteEntry.id, askPassword: answers(['new'], asked)).run();
      expect(result.isRight(), true);
      expect(asked, [false]);
      expect(kept(source.edits.single.$2), const UserOverride(keepTop: 3, openingPassword: 'new'));
    });
  });

  test('a deleted profile is not made the active one, and that is told', () async {
    final result = await _Repo(_FakeDataSource(), paths).setAsActive('gone').run();
    expect(result.getLeft().toNullable(), const ProfileFailure.notFound());
  });

  group("temp file is deleted after the task", () {
    test("upsertRemote adds a profile", () async {
      final repo = _Repo(_FakeDataSource(), paths);
      final result = await repo.upsertRemote('https://example.com/sub').run();
      expect(result.isRight(), true);
      expect(repo.tempFileSeen, true);
      expect(leftTempFiles(), isEmpty);
    });

    test("upsertRemote fails to add a profile", () async {
      final repo = _Repo(_FakeDataSource(), paths, valid: false);
      final result = await repo.upsertRemote('https://example.com/sub').run();
      expect(result.isLeft(), true);
      expect(repo.tempFileSeen, true);
      expect(leftTempFiles(), isEmpty);
    });

    test("upsertRemote updates a profile", () async {
      final repo = _Repo(_FakeDataSource(remoteEntry), paths);
      final result = await repo.upsertRemote('https://example.com/sub').run();
      expect(result.isRight(), true);
      expect(repo.tempFileSeen, true);
      expect(leftTempFiles(), isEmpty);
    });

    test("an update carries the OpenVPN credentials into the new config before it is stored", () async {
      final stored = paths.file(remoteEntry.id);
      await stored.writeAsString(
        '{"endpoints":[{"type":"openvpn-client","tag":"vpn","username":"u","password":"p"}]}',
      );
      final repo = _Repo(_FakeDataSource(remoteEntry), paths)
        ..converted = '{"endpoints":[{"type":"openvpn-client","tag":"vpn"}]}';
      final result = await repo.upsertRemote('https://example.com/sub').run();
      expect(result.isRight(), true);
      final endpoint = ((jsonDecode(await stored.readAsString()) as Map)['endpoints'] as List).single as Map;
      expect(endpoint['username'], 'u');
      expect(endpoint['password'], 'p');
      expect(leftTempFiles(), isEmpty, reason: "the staged config took the stored one's place");
    });

    test("a failed update leaves the stored config as it was", () async {
      final stored = paths.file(remoteEntry.id);
      await stored.writeAsString('{"outbounds":[]}');
      final result = await _Repo(_FakeDataSource(remoteEntry), paths, valid: false)
          .upsertRemote('https://example.com/sub')
          .run();
      expect(result.isLeft(), true);
      expect(await stored.readAsString(), '{"outbounds":[]}');
      expect(leftTempFiles(), isEmpty);
    });

    test("offlineUpdate updates a profile", () async {
      final repo = _Repo(_FakeDataSource(remoteEntry), paths);
      final result = await repo.offlineUpdate(remoteEntry.toEntity(), '{}').run();
      expect(result.isRight(), true);
      expect(repo.tempFileSeen, true);
      expect(leftTempFiles(), isEmpty);
    });
  });

  group("adding a profile that is already there", () {
    /// Whether [source] was told to make [id] the active profile.
    bool activated(_FakeDataSource source, String id) =>
        source.edits.any((edit) => edit.$1 == id && edit.$2.active == const Value(true));

    test("selects it", () async {
      final source = _FakeDataSource(remoteEntry.copyWith(active: false));
      final result = await _Repo(source, paths).upsertRemote(remoteEntry.url!, activate: true).run();
      expect(result.isRight(), true);
      expect(activated(source, remoteEntry.id), true);
    });

    test("selects it even when its update fails", () async {
      final source = _FakeDataSource(remoteEntry.copyWith(active: false));
      final result = await _Repo(source, paths, valid: false).upsertRemote(remoteEntry.url!, activate: true).run();
      expect(result.isLeft(), true);
      expect(activated(source, remoteEntry.id), true);
    });

    test("an update does not select it", () async {
      final source = _FakeDataSource(remoteEntry.copyWith(active: false));
      await _Repo(source, paths).upsertRemote(remoteEntry.url!).run();
      expect(activated(source, remoteEntry.id), false);
    });

    test("the active one is left as it is", () async {
      final source = _FakeDataSource(remoteEntry.copyWith(active: true));
      await _Repo(source, paths).upsertRemote(remoteEntry.url!, activate: true).run();
      expect(activated(source, remoteEntry.id), false);
    });

    /// Answers [choice] and counts the questions.
    DuplicateProfileCallback answer(DuplicateProfileChoice? choice, List<ProfileEntity> asked) => (existing) async {
      asked.add(existing);
      return choice;
    };

    test("asks, and uses the existing one by default (#2865)", () async {
      final source = _FakeDataSource(remoteEntry.copyWith(active: false));
      final asked = <ProfileEntity>[];
      final result = await _Repo(source, paths)
          .upsertRemote(
            remoteEntry.url!,
            activate: true,
            onDuplicate: answer(DuplicateProfileChoice.useExisting, asked),
          )
          .run();
      expect(result.isRight(), true);
      expect(asked.map((p) => p.id), [remoteEntry.id]);
      expect(activated(source, remoteEntry.id), true);
      expect(source.inserts, isEmpty);
    });

    test("keeps what the user chose for it, and takes the name of the new link", () async {
      const chosen = UserOverride(name: 'old', keepTop: 5, keepTags: ['a', 'b'], updateInterval: 12, extraSecurity: 'warp');
      final source = _FakeDataSource(remoteEntry.copyWith(userOverride: Value(chosen.toStr())));
      final result = await _Repo(source, paths)
          .upsertRemote(remoteEntry.url!, userOverride: const UserOverride(name: 'new'), activate: true)
          .run();
      expect(result.isRight(), true);
      expect(decodeUserOverride(source.edits.last.$2.userOverride.value), chosen.copyWith(name: 'new'));
    });

    test("adds a copy, a new profile, when the user asks for one", () async {
      final source = _FakeDataSource(remoteEntry);
      final asked = <ProfileEntity>[];
      final result = await _Repo(source, paths)
          .upsertRemote(remoteEntry.url!, activate: true, onDuplicate: answer(DuplicateProfileChoice.addCopy, asked))
          .run();
      expect(result.isRight(), true);
      expect(asked, hasLength(1));
      expect(source.inserts, hasLength(1));
      expect(source.edits, isEmpty);
    });

    test("adds nothing and changes nothing when the user cancels", () async {
      final source = _FakeDataSource(remoteEntry.copyWith(active: false));
      final result = await _Repo(
        source,
        paths,
      ).upsertRemote(remoteEntry.url!, activate: true, onDuplicate: answer(null, [])).run();
      expect(result.getLeft().toNullable(), isA<ProfileCancelByUserFailure>());
      expect(source.inserts, isEmpty);
      expect(source.edits, isEmpty);
    });

    // the second download of _withBasicAuth: the link with the credentials is not a profile, the one it
    // replaces is; the copy the user chose must not update that one
    test("a copy stays a copy on the download with the server's credentials", () async {
      final source = _FakeDataSource(remoteEntry);
      final result = await _Repo(source, paths)
          .upsertRemote(
            'https://user:pass@example.com/sub',
            replaces: remoteEntry.url,
            activate: true,
            onDuplicate: answer(DuplicateProfileChoice.addCopy, []),
          )
          .run();
      expect(result.isRight(), true);
      expect(source.inserts, hasLength(1));
      expect(source.edits, isEmpty);
    });

    test("a link that only contains another profile's is not that profile", () async {
      final source = _FakeDataSource(remoteEntry.copyWith(url: const Value('https://example.com/sub?user=2')));
      final asked = <ProfileEntity>[];
      final result = await _Repo(source, paths)
          .upsertRemote(remoteEntry.url!, activate: true, onDuplicate: answer(DuplicateProfileChoice.useExisting, asked))
          .run();
      expect(result.isRight(), true);
      expect(asked, isEmpty);
      expect(source.inserts, hasLength(1));
    });

    test("a new profile does not ask", () async {
      final source = _FakeDataSource();
      final asked = <ProfileEntity>[];
      final result = await _Repo(source, paths)
          .upsertRemote('https://example.com/sub', activate: true, onDuplicate: answer(DuplicateProfileChoice.useExisting, asked))
          .run();
      expect(result.isRight(), true);
      expect(asked, isEmpty);
      expect(source.inserts, hasLength(1));
    });
  });

  // the other links of a list are added without taking the place of the first (#3156)
  test("a new profile becomes the active one only when it is told to", () async {
    for (final activate in [true, false]) {
      final source = _FakeDataSource();
      final parser = _FakeParser()..saved = const ProfileEntriesCompanion(active: Value(true));
      await _Repo(source, paths, parser: parser).upsertRemote('https://example.com/sub', activate: activate).run();
      expect(source.inserts.single.active, Value(activate));
    }
  });

  group("updating a profile by its id", () {
    test("updates that profile and does not ask", () async {
      final source = _FakeDataSource(remoteEntry);
      final asked = <ProfileEntity>[];
      final result = await _Repo(source, paths)
          .upsertRemote(
            remoteEntry.url!,
            profileId: remoteEntry.id,
            onDuplicate: (existing) async {
              asked.add(existing);
              return DuplicateProfileChoice.addCopy;
            },
          )
          .run();
      expect(result.isRight(), true);
      expect(asked, isEmpty);
      expect(source.inserts, isEmpty);
      expect(source.edits.map((edit) => edit.$1), [remoteEntry.id]);
    });

    test("keeps the link with the credentials once the update succeeds", () async {
      final source = _FakeDataSource(remoteEntry);
      const withCredentials = 'https://user:pass@example.com/sub';
      final result = await _Repo(
        source,
        paths,
      ).upsertRemote(withCredentials, profileId: remoteEntry.id).run();
      expect(result.isRight(), true);
      expect(source.inserts, isEmpty);
      expect(source.edits.map((edit) => edit.$2.url), contains(const Value(withCredentials)));
    });

    test("keeps its link when the update fails", () async {
      final source = _FakeDataSource(remoteEntry);
      final result = await _Repo(
        source,
        paths,
        valid: false,
      ).upsertRemote('https://user:pass@example.com/sub', profileId: remoteEntry.id).run();
      expect(result.isLeft(), true);
      expect(source.edits.where((edit) => edit.$2.url.present), isEmpty);
    });

    test("what the user changes while it downloads stays", () async {
      final source = _FakeDataSource(remoteEntry);
      final parser = _FakeParser()
        ..saved = ProfileEntriesCompanion(
          name: const Value('from the server'),
          userOverride: const Value(null),
          lastUpdate: Value(DateTime(2027)),
        );
      // nothing changed: the name of the server is taken
      expect((await _Repo(source, paths, parser: parser).upsertRemote(remoteEntry.url!, profileId: remoteEntry.id).run()).isRight(), true);
      expect(source.edits.single.$2.name.value, 'from the server');
      source.edits.clear();
      parser.onDownload = () =>
          source.entry = remoteEntry.copyWith(name: 'mine', userOverride: Value(const UserOverride(name: 'mine', keepTop: 10).toStr()));
      expect((await _Repo(source, paths, parser: parser).upsertRemote(remoteEntry.url!, profileId: remoteEntry.id).run()).isRight(), true);
      final saved = source.edits.single.$2;
      expect(saved.userOverride.present, false);
      expect(saved.name.present, false);
      expect(saved.lastUpdate.value, DateTime(2027));
    });

    test("saving its page does not make a subscription look updated", () async {
      final source = _FakeDataSource(remoteEntry);
      final parser = _FakeParser()..saved = ProfileEntriesCompanion(lastUpdate: Value(DateTime(2027)));
      expect((await _Repo(source, paths, parser: parser).offlineUpdate(remoteEntry.toEntity(), '{}').run()).isRight(), true);
      expect(source.edits.single.$2.lastUpdate.present, false);
    });

    test("saving its page keeps what was changed elsewhere while it was open", () async {
      ProfileEntry withOverride(UserOverride override) => remoteEntry.copyWith(userOverride: Value(override.toStr()));
      const before = UserOverride(name: 'old', chain: ChainStatus.off, keepTags: ['a'], updateInterval: 5);
      final opened = withOverride(before).toEntity();
      final source = _FakeDataSource(
        withOverride(before.copyWith(chain: ChainStatus.extraSecurity, hopFilter: const UserOverride(keepTop: 3))),
      );
      final edited = opened.copyWith(userOverride: before.copyWith(name: 'new', keepTags: ['b'], updateInterval: null));

      expect((await _Repo(source, paths).offlineUpdate(edited, '{}', opened: opened).run()).isRight(), true);
      expect(
        UserOverride.fromStr(source.edits.single.$2.userOverride.value),
        const UserOverride(
          name: 'new',
          chain: ChainStatus.extraSecurity,
          keepTags: ['b'],
          hopFilter: UserOverride(keepTop: 3),
        ),
      );
    });

    test("a profile removed since is not added again", () async {
      final source = _FakeDataSource();
      final result = await _Repo(source, paths).upsertRemote(remoteEntry.url!, profileId: remoteEntry.id).run();
      expect(result.getLeft().toNullable(), isA<ProfileNotFoundFailure>());
      expect(source.inserts, isEmpty);
    });
  });

  // hiddify-app#2689: a profile the core can not read showed only the core's words; the user sees
  // what was received, its headers and its content, in the failure's details
  group("a profile that can not be read carries what was received", () {
    ReceivedSubscription? receivedOf(Either<ProfileFailure, Object?> result) => switch (result.getLeft().toNullable()) {
      ProfileInvalidConfigFailure(:final received) => received,
      _ => null,
    };

    test("added from a link: the body and the headers", () async {
      final result = await _Repo(_FakeDataSource(), paths, valid: false).upsertRemote('https://example.com/sub').run();
      final received = receivedOf(result)!;
      expect(received.text, _FakeParser.body);
      expect(received.kind, ReceivedKind.html);
      expect(received.headerLines, 'content-type: text/html\nset-cookie: a=1\nset-cookie: b=2');
    });

    test("updated from its link", () async {
      final result = await _Repo(
        _FakeDataSource(remoteEntry),
        paths,
        valid: false,
      ).upsertRemote(remoteEntry.url!).run();
      expect(receivedOf(result)?.text, _FakeParser.body);
    });

    test("pasted: the content, no headers", () async {
      final result = await _Repo(_FakeDataSource(), paths, valid: false).addLocal('happ://crypt/abc').run();
      final received = receivedOf(result)!;
      expect(received.text, 'happ://crypt/abc');
      expect(received.headers, isEmpty);
    });

    test("is not in the failure's text, which goes to the logs", () async {
      final result = await _Repo(_FakeDataSource(), paths, valid: false).upsertRemote('https://example.com/sub').run();
      expect(result.getLeft().toNullable().toString(), isNot(contains('Sign in')));
    });
  });

  // hiddify-app#2422: one profile saved with data this version can not read failed the whole list
  test("watchAll lists the profiles saved with data that can not be read", () async {
    final entries = [
      remoteEntry,
      remoteEntry.copyWith(id: 'null-headers', populatedHeaders: const Value('null')),
      remoteEntry.copyWith(id: 'bad-headers', populatedHeaders: const Value('{not json')),
      remoteEntry.copyWith(id: 'bad-choices', userOverride: const Value('{not json')),
      remoteEntry.copyWith(id: 'no-url', url: const Value(null)),
    ];
    final repo = _Repo(_FakeDataSource(null, entries), paths);
    final result = await repo.watchAll().first;
    expect(result.getOrElse((f) => throw f).map((p) => p.id), entries.map((e) => e.id));
  });
}
