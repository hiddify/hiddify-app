import 'dart:io';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:fpdart/fpdart.dart';
import 'package:hiddify/features/connection/data/connection_repository.dart' show withChainProfileContentFrom;
import 'package:hiddify/singbox/model/singbox_config_option.dart';
import 'package:hiddify/core/db/db.dart';

import 'package:hiddify/core/utils/exception_handler.dart';
import 'package:hiddify/features/profile/data/ovpn_trust_store.dart';
import 'package:hiddify/features/profile/data/profile_credentials.dart';
import 'package:hiddify/features/profile/data/profile_data_mapper.dart';
import 'package:hiddify/features/profile/data/profile_data_source.dart';
import 'package:hiddify/features/profile/data/profile_parser.dart';
import 'package:hiddify/features/profile/data/profile_path_resolver.dart';
import 'package:hiddify/features/profile/model/duplicate_profile_choice.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/profile/model/profile_failure.dart';
import 'package:hiddify/features/profile/model/profile_sort_enum.dart';
import 'package:hiddify/features/profile/model/received_subscription.dart';
import 'package:hiddify/features/profile/model/skipped_links.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service.dart';
import 'package:hiddify/utils/custom_loggers.dart';
import 'package:hiddify/utils/idna.dart';
import 'package:hiddify/utils/link_parsers.dart';
import 'package:uuid/uuid.dart';

/// Asks the user what to do with a link they add that is already the profile [existing]; null when they
/// cancelled, and nothing is added.
typedef DuplicateProfileCallback = Future<DuplicateProfileChoice?> Function(ProfileEntity existing);

/// Completes the content of a subscription being added with what only the user can give, such as the user name and
/// password of its VPN server; returns it as it is when there is nothing to ask.
typedef CompleteContentCallback = Future<String> Function(String content);

/// Asks the user for the password a downloaded subscription is locked with; [wrong] when the one they just gave did
/// not open it. Null when they cancelled.
typedef OpeningPasswordCallback = Future<String?> Function({required bool wrong});

abstract interface class ProfileRepository {
  TaskEither<ProfileFailure, Unit> init();
  TaskEither<ProfileFailure, ProfileEntity?> getById(String id);
  TaskEither<ProfileFailure, Unit> setAsActive(String id);
  TaskEither<ProfileFailure, Unit> setPinned(String id, bool pinned);

  /// Moves the profiles into the order the user chose, [orderedIds] top first. Only the profiles
  /// listed keep that order: the rest (such as ones added since) follow, after them.
  TaskEither<ProfileFailure, Unit> reorder(List<String> orderedIds);

  /// Saves the user's choices for the profile, without reading its configs again.
  TaskEither<ProfileFailure, Unit> setUserOverride(String id, UserOverride userOverride);
  TaskEither<ProfileFailure, Unit> deleteById(String id, bool isActive);

  /// The active profile as the database has it now; a watched one may still be the one before a change.
  TaskEither<ProfileFailure, ProfileEntity?> getActiveProfile();
  Stream<Either<ProfileFailure, ProfileEntity?>> watchActiveProfile();
  Stream<Either<ProfileFailure, bool>> watchHasAnyProfile();
  Stream<Either<ProfileFailure, List<ProfileEntity>>> watchAll({
    ProfilesSort sort = ProfilesSort.lastUpdate,
    SortMode sortMode = SortMode.ascending,
  });

  /// Adds the profile at [url], or updates it when one with that URL exists, or the one with id [profileId] when
  /// given: two profiles may share a link, and an update must reach the one it is for. With [activate] (the user
  /// adding a profile, not an update), it becomes the active profile, new or existing; without, the active one stays; when
  /// [onDuplicate] is given, the user is asked first whether to use it or to add a copy of it, a new profile.
  /// [onRetry] is told when a failed download is tried again. [replaces] is the link [url] stands for now, such as
  /// the same one without the credentials its server asks for: a profile with that link is updated from [url], in
  /// place of a second profile being added, and takes [url] when that update succeeds; it keeps its own link when
  /// it fails. A profile updated by [profileId] takes [url] the same way.
  /// [onSkipped] is told when some links of the subscription could not be read and are not in the profile.
  /// [completeContent] is given the downloaded content of a new profile before the core reads it. An update does not
  /// call it: it keeps what the user gave the profile before.
  /// [askPassword] is asked when the content is locked with a password, and the one the profile keeps does not open it.
  /// The one that opens it is kept with the profile ([UserOverride.openingPassword]), for its next updates; without
  /// [askPassword] (an update nobody attends), or when the user cancels, a locked content is a failure.
  TaskEither<ProfileFailure, Unit> upsertRemote(
    String url, {
    String? replaces,
    UserOverride? userOverride,
    CancelToken? cancelToken,
    bool activate = false,
    String? profileId,
    DuplicateProfileCallback? onDuplicate,
    DownloadRetryCallback? onRetry,
    SkippedLinksCallback? onSkipped,
    CompleteContentCallback? completeContent,
    OpeningPasswordCallback? askPassword,
  });

  /// Adds [content] as a local profile; returns its id.
  TaskEither<ProfileFailure, String> addLocal(
    String content, {
    UserOverride? userOverride,
    SkippedLinksCallback? onSkipped,
  });

  /// Saves the profile's content and its [UserOverride]. [opened] is the profile as it was before the user edited
  /// it: only what they changed since is saved then, and what was changed elsewhere meanwhile stays (such as extra
  /// security from the home screen widget).
  TaskEither<ProfileFailure, Unit> offlineUpdate(ProfileEntity nProfile, String nContent, {ProfileEntity? opened});
  TaskEither<ProfileFailure, Unit> validateConfig(
    String path,
    String tempPath,
    String? profileOverride,
    bool debug, {
    String? password,
    SkippedLinksCallback? onSkipped,
  });
  TaskEither<ProfileFailure, String> generateConfig(String id);
  TaskEither<ProfileFailure, String> getRawConfig(String id);
}

class ProfileRepositoryImpl with ExceptionHandler, InfraLogger implements ProfileRepository {
  ProfileRepositoryImpl({
    required ProfileDataSource profileDataSource,
    required ProfilePathResolver profilePathResolver,
    required HiddifyCoreService singbox,
    required ConfigOptionRepository configOptionRepository,
    required ProfileParser profileParser,
    String Function()? hwid,
  }) : _hwid = hwid,
       _profileParser = profileParser,
       _configOptionRepo = configOptionRepository,
       _singbox = singbox,
       _profilePathResolver = profilePathResolver,
       _profileDataSource = profileDataSource;

  final ProfileDataSource _profileDataSource;
  final ProfilePathResolver _profilePathResolver;

  /// The certificate authorities the user's trust in OpenVPN servers put aside, by profile.
  OvpnTrustStore get _ovpnTrust => OvpnTrustStore(_profilePathResolver);
  final HiddifyCoreService _singbox;
  final ConfigOptionRepository _configOptionRepo;
  final ProfileParser _profileParser;

  /// This device's HWID, which opens an encodify text locked for it.
  final String Function()? _hwid;

  @override
  TaskEither<ProfileFailure, Unit> init() {
    return exceptionHandler(() async {
      if (!kIsWeb) {
        if (!await _profilePathResolver.directory.exists()) {
          await _profilePathResolver.directory.create(recursive: true);
        }
      }

      return right(unit);
    }, ProfileUnexpectedFailure.new);
  }

  @override
  TaskEither<ProfileFailure, ProfileEntity?> getById(String id) {
    return TaskEither.tryCatch(
      () => _profileDataSource.getById(id).then((value) => value?.toEntity()),
      ProfileUnexpectedFailure.new,
    );
  }

  @override
  TaskEither<ProfileFailure, Unit> setAsActive(String id) {
    return TaskEither.tryCatch(() async {
      // an edit of a profile that was deleted meanwhile does nothing
      if (await _profileDataSource.getById(id) == null) throw const ProfileFailure.notFound();
      await _profileDataSource.edit(id, const ProfileEntriesCompanion(active: Value(true)));
      return unit;
    }, (error, stackTrace) => error is ProfileFailure ? error : ProfileFailure.unexpected(error, stackTrace));
  }

  @override
  TaskEither<ProfileFailure, Unit> setPinned(String id, bool pinned) {
    return TaskEither.tryCatch(() async {
      await _profileDataSource.edit(id, ProfileEntriesCompanion(pinned: Value(pinned)));
      return unit;
    }, ProfileUnexpectedFailure.new);
  }

  @override
  TaskEither<ProfileFailure, Unit> reorder(List<String> orderedIds) {
    return TaskEither.tryCatch(() async {
      await _profileDataSource.setSortIndexes({for (final (i, id) in orderedIds.indexed) id: i});
      return unit;
    }, ProfileFailure.unexpected);
  }

  @override
  TaskEither<ProfileFailure, Unit> setUserOverride(String id, UserOverride userOverride) {
    return TaskEither.tryCatch(() async {
      await _profileDataSource.edit(id, ProfileEntriesCompanion(userOverride: Value(userOverride.toStr())));
      return unit;
    }, ProfileUnexpectedFailure.new);
  }

  @override
  TaskEither<ProfileFailure, Unit> deleteById(String id, bool isActive) {
    return TaskEither.tryCatch(() async {
      await _profileDataSource.deleteById(id, isActive);
      final file = _profilePathResolver.file(id);
      if (await file.exists()) await file.delete(); // gone already is deleted too
      await _ovpnTrust.delete(id);
      return unit;
    }, ProfileUnexpectedFailure.new);
  }

  @override
  TaskEither<ProfileFailure, ProfileEntity?> getActiveProfile() => TaskEither.tryCatch(
    () => _profileDataSource.getActiveProfile().then((value) => value?.toEntity()),
    ProfileUnexpectedFailure.new,
  );

  @override
  Stream<Either<ProfileFailure, ProfileEntity?>> watchActiveProfile() {
    return _profileDataSource.watchActiveProfile().map((event) => event?.toEntity()).handleExceptions((
      error,
      stackTrace,
    ) {
      loggy.error("error watching active profile", error, stackTrace);
      return ProfileUnexpectedFailure(error, stackTrace);
    });
  }

  @override
  Stream<Either<ProfileFailure, bool>> watchHasAnyProfile() {
    return _profileDataSource
        .watchProfilesCount()
        .map((event) => event != 0)
        .handleExceptions(ProfileUnexpectedFailure.new);
  }

  /// [entry] as a profile, or null when it can not be read, logged.
  ProfileEntity? _readable(ProfileEntry entry) {
    try {
      return entry.toEntity();
    } catch (error, stackTrace) {
      loggy.warning("profile [${entry.id}] (${entry.name}) can not be read, left out of the list", error, stackTrace);
      return null;
    }
  }

  @override
  Stream<Either<ProfileFailure, List<ProfileEntity>>> watchAll({
    ProfilesSort sort = ProfilesSort.lastUpdate,
    SortMode sortMode = SortMode.ascending,
  }) {
    return _profileDataSource
        .watchAll(sort: sort, sortMode: sortMode)
        // each profile on its own: one that can not be read is left out, not every profile with it
        .map((event) => [for (final entry in event) ?_readable(entry)])
        .handleExceptions(ProfileUnexpectedFailure.new);
  }

  @override
  TaskEither<ProfileFailure, Unit> upsertRemote(
    String url, {
    String? replaces,
    UserOverride? userOverride,
    CancelToken? cancelToken,
    bool activate = false,
    String? profileId,
    DuplicateProfileCallback? onDuplicate,
    DownloadRetryCallback? onRetry,
    SkippedLinksCallback? onSkipped,
    CompleteContentCallback? completeContent,
    OpeningPasswordCallback? askPassword,
  }) =>
      TaskEither.tryCatch(() async {
        // every way in (typed, pasted, a deep link) stores and fetches the host in ASCII (#2720)
        final link = normalizeUrlHost(url);
        ProfileEntity? profEntity;
        var takesLink = false;
        if (profileId != null) {
          // an update of a known profile: by its id, as two profiles may share a link
          profEntity = await _profileDataSource.getById(profileId).then((profEntry) => profEntry?.toEntity());
          // a local profile has no link to update from: it would be added again under its own id
          if (profEntity is! RemoteProfileEntity) throw const ProfileFailure.notFound();
          // a link with the credentials its server asked for: the profile keeps it once the update succeeds
          if (normalizeUrlHost(profEntity.url) != link) {
            profEntity = profEntity.copyWith(url: link);
            takesLink = true;
          }
        } else {
          profEntity = await _profileDataSource.getByUrl(link).then((profEntry) => profEntry?.toEntity());
          if (profEntity == null && replaces != null) {
            // the profile is there under the link this one replaces: it is updated from the new link, not a
            // second profile added. It is saved with the new link once that download succeeds, not before:
            // credentials that turn out wrong must not take the place of what its link had
            final previous = await _profileDataSource
                .getByUrl(normalizeUrlHost(replaces))
                .then((profEntry) => profEntry?.toEntity());
            if (previous is RemoteProfileEntity) {
              profEntity = previous.copyWith(url: link);
              takesLink = true;
            }
          }
          // the user adds a link that is already a profile: they choose between that profile and a copy
          if (activate && onDuplicate != null && profEntity != null) {
            switch (await onDuplicate(profEntity)) {
              case null:
                throw const ProfileFailure.cancelByUser();
              case DuplicateProfileChoice.addCopy:
                // a new profile, with a new id, added below; its name gets a " (2)" when taken
                profEntity = null;
                takesLink = false;
              case DuplicateProfileChoice.useExisting:
                break;
            }
          }
        }
        // adding a profile that is already there selects it, before the update, which may fail on a server that
        // is down: the profile is there either way
        if (activate && profEntity != null && !profEntity.active) {
          await _profileDataSource.edit(profEntity.id, const ProfileEntriesCompanion(active: Value(true)));
        }
        return (profEntity, takesLink);
        // a cancelled duplicate stays a cancelByUser, not an unexpected failure
      }, (error, stackTrace) => error is ProfileFailure ? error : ProfileFailure.unexpected(error, stackTrace)).flatMap((
        found,
      ) {
        final (profEntity, takesLink) = found;
        // if profile is null, generate id
        final id = profEntity?.id ?? const Uuid().v4();
        final file = _profilePathResolver.file(id);
        final tempFile = _profilePathResolver.tempFile(id);
        final stagedFile = _profilePathResolver.stagedFile(id);
        // what the server sent, for the details of a profile that can not be read
        ReceivedSubscription? received;
        final TaskEither<ProfileFailure, Unit> task;
        if (profEntity != null && profEntity is RemoteProfileEntity) {
          // Update
          final read = profEntity;
          final remote = userOverride != null
              ? profEntity.copyWith(userOverride: _withGiven(profEntity.userOverride, userOverride))
              : profEntity;
          task = _profileParser
              .updateRemote(
                rp: remote,
                tempFilePath: tempFile.path,
                cancelToken: cancelToken,
                onRetry: onRetry,
                onReceived: (r) => received = r,
              )
              .flatMap(
                // what the user gave its OpenVPN servers is in the profile as stored now, not in what the
                // server sends: it is read before the new one takes its place. The core writes the new
                // config apart, the edits are carried into it, and only then it replaces the stored one,
                // so a failure leaves the stored config and the profile's row as they were
                (profEntity) => _storedConfig(file).flatMap(
                  (before) =>
                      _validateOpening(
                            stagedFile.path,
                            tempFile.path,
                            ProfileParser.profileOverrideHelper(profile: profEntity),
                            kept: read.userOverride?.openingPassword,
                            ask: askPassword,
                            onSkipped: onSkipped,
                          )
                          .mapLeft((failure) => _withReceived(failure, received))
                          .flatMap((password) => _keepOvpnUserEdits(id, stagedFile, before).map((_) => password))
                          .flatMap(
                            (password) => TaskEither.tryCatch(() async {
                              await stagedFile.rename(file.path);
                              return password;
                            }, ProfileFailure.unexpected),
                          )
                          .flatMap(
                            (password) => _markServerless(profEntity, file).map((profEntity) => (profEntity, password)),
                          )
                          .flatMap(
                            (checked) => TaskEither.tryCatch(() async {
                              final (profEntity, password) = checked;
                              // the download with the new link succeeded: the profile keeps it
                              if (takesLink) {
                                await _profileDataSource.edit(id, ProfileEntriesCompanion(url: Value(remote.url)));
                              }
                              await _profileDataSource.edit(
                                id,
                                await _keepingChanges(read, profEntity, userOverride, password),
                              );
                              return unit;
                            }, ProfileFailure.unexpected),
                          ),
                ),
              );
        } else {
          // Add
          task = _profileParser
              .addRemote(
                id: id,
                url: normalizeUrlHost(url),
                tempFilePath: tempFile.path,
                userOverride: userOverride,
                cancelToken: cancelToken,
                onRetry: onRetry,
                onReceived: (r) => received = r,
              )
              .flatMap((profEntity) => _completeContent(tempFile, completeContent).map((_) => profEntity))
              .flatMap(
                (profEntity) =>
                    _validateOpening(
                          file.path,
                          tempFile.path,
                          ProfileParser.profileOverrideHelper(profile: profEntity),
                          ask: askPassword,
                          onSkipped: onSkipped,
                        )
                        .mapLeft((failure) => _withReceived(failure, received))
                        .flatMap(
                          (password) => _markServerless(
                            password == null
                                ? profEntity
                                : profEntity.copyWith(userOverride: Value(_withPassword(userOverride, password).toStr())),
                            file,
                          ),
                        )
                        .flatMap(
                          (profEntity) => TaskEither.tryCatch(() async {
                            await _profileDataSource.insert(
                              activate ? profEntity : profEntity.copyWith(active: const Value(false)),
                            );
                            return unit;
                          }, ProfileFailure.unexpected),
                        ),
              );
        }
        // The task is lazy: run it inside the try, so finally runs after it, not before.
        return TaskEither(() async {
          try {
            return await task.run();
          } finally {
            if (tempFile.existsSync()) tempFile.deleteSync();
            if (stagedFile.existsSync()) stagedFile.deleteSync();
          }
        });
      });

  @override
  TaskEither<ProfileFailure, String> addLocal(
    String content, {
    UserOverride? userOverride,
    SkippedLinksCallback? onSkipped,
  }) =>
      TaskEither.tryCatch(() async {
        final id = const Uuid().v4();
        final file = _profilePathResolver.file(id);
        final tempFile = _profilePathResolver.tempFile(id);
        try {
          await tempFile.writeAsString(content);
          final task = _profileParser
              .addLocal(id: id, content: content, tempFilePath: tempFile.path, userOverride: userOverride)
              .flatMap(
                (profEntity) =>
                    validateConfig(
                          file.path,
                          tempFile.path,
                          ProfileParser.profileOverrideHelper(profile: profEntity),
                          false,
                          onSkipped: onSkipped,
                        )
                        .mapLeft((failure) => _withReceived(failure, ReceivedSubscription.text(content)))
                        .flatMap((_) => _markServerless(profEntity, file))
                        .flatMap(
                          (profEntity) => TaskEither.tryCatch(() async {
                            await _profileDataSource.insert(profEntity);
                            return id;
                          }, ProfileFailure.unexpected),
                        ),
              );
          return (await task.run()).getOrElse((l) => throw l);
        } finally {
          if (tempFile.existsSync()) tempFile.deleteSync();
        }
        // the failure of the task is the failure, not wrapped in an unexpected one
      }, (err, st) => err is ProfileFailure ? err : ProfileFailure.unexpected(err, st));

  @override
  TaskEither<ProfileFailure, Unit> offlineUpdate(ProfileEntity profile, String nContent, {ProfileEntity? opened}) =>
      TaskEither.tryCatch(
        () async => await _profileDataSource.getById(profile.id).then((profEntry) => profEntry?.toEntity()),
        ProfileFailure.unexpected,
      ).flatMap((oProfile) {
        if (oProfile == null || oProfile.runtimeType != profile.runtimeType) throw const ProfileFailure.notFound();
        if (profile.userOverride == null) loggy.warning('Updaing profile content with "userOverride" == null');
        final id = oProfile.id;
        UserOverride? overrideOver(UserOverride? stored) {
          final edited = profile.userOverride;
          if (opened == null || edited == null) return edited;
          return (stored ?? const UserOverride()).withEdits(opened: opened.userOverride, edited: edited);
        }

        final file = _profilePathResolver.file(id);
        final tempFile = _profilePathResolver.tempFile(id);
        final task = TaskEither.tryCatch(() async => await tempFile.writeAsString(nContent), ProfileFailure.unexpected)
            .flatMap(
              (_) =>
                  TaskEither.fromEither(
                    _profileParser.offlineUpdate(
                      profile: oProfile.copyWith(userOverride: overrideOver(oProfile.userOverride)),
                      tempFilePath: tempFile.path,
                    ),
                  ).flatMap(
                    (profEntity) =>
                        validateConfig(
                              file.path,
                              tempFile.path,
                              ProfileParser.profileOverrideHelper(profile: profEntity),
                              false,
                            )
                            .mapLeft((failure) => _withReceived(failure, ReceivedSubscription.text(nContent)))
                            .flatMap((_) => _markServerless(profEntity, file))
                            .flatMap(
                              (profEntity) => TaskEither.tryCatch(() async {
                                var entry = profEntity;
                                if (opened != null) {
                                  // the check of a large config takes seconds, in which it may be changed too
                                  final now = (await _profileDataSource.getById(id))?.toEntity();
                                  entry = entry.copyWith(userOverride: Value(overrideOver(now?.userOverride)?.toStr()));
                                }
                                // nothing was downloaded: a subscription is as old as it was
                                await _profileDataSource.edit(
                                  id,
                                  oProfile is RemoteProfileEntity
                                      ? entry.copyWith(lastUpdate: const Value.absent())
                                      : entry,
                                );
                                return unit;
                              }, ProfileFailure.unexpected),
                            ),
                  ),
            );
        // The task is lazy: run it inside the try, so finally runs after it, not before.
        return TaskEither(() async {
          try {
            return await task.run();
          } finally {
            if (tempFile.existsSync()) tempFile.deleteSync();
          }
        });
      });

  /// [stored] with what the user gave while adding a link that is a profile already: a name, and how often it
  /// is updated. What they chose for the profile before (its filter, keep top, ...) stays.
  static UserOverride _withGiven(UserOverride? stored, UserOverride given) {
    final override = stored ?? const UserOverride();
    return override.copyWith(
      name: given.name ?? override.name,
      updateInterval: given.updateInterval ?? override.updateInterval,
      isAutoUpdateDisable:
          given.isAutoUpdateDisable || (given.updateInterval == null && override.isAutoUpdateDisable),
    );
  }

  static UserOverride _withPassword(UserOverride? override, String password) =>
      (override ?? const UserOverride()).copyWith(openingPassword: password);

  /// [validateConfig] of a downloaded content. While it is locked with a password that [kept], the one the profile
  /// keeps, does not open, [ask]s the user for it; ends with the password they gave, null when none was needed.
  TaskEither<ProfileFailure, String?> _validateOpening(
    String path,
    String tempPath,
    String? profileOverride, {
    String? kept,
    OpeningPasswordCallback? ask,
    SkippedLinksCallback? onSkipped,
  }) => TaskEither(() async {
    String? given;
    while (true) {
      final result = await validateConfig(
        path,
        tempPath,
        profileOverride,
        false,
        password: given ?? kept,
        onSkipped: onSkipped,
      ).run();
      final failure = result.getLeft().toNullable();
      if (failure is! ProfileInvalidConfigFailure || !failure.needPassword || ask == null) {
        return result.map((_) => given);
      }
      final password = await ask(wrong: given != null);
      if (password == null) return left(failure);
      given = password;
    }
  });

  /// [updated], what an update saves for the profile that was [read] before its download. The download can take
  /// a minute: what the user changed on the profile meanwhile stays. [password] opened the content, when the user
  /// was asked for it.
  Future<ProfileEntriesCompanion> _keepingChanges(
    ProfileEntity read,
    ProfileEntriesCompanion updated,
    UserOverride? given,
    String? password,
  ) async {
    final now = (await _profileDataSource.getById(read.id))?.toEntity();
    final renamed = now != null && now.name != read.name;
    var override = given == null ? null : _withGiven(now?.userOverride, given);
    if (password != null) override = _withPassword(override ?? now?.userOverride, password);
    return updated.copyWith(
      name: renamed ? const Value.absent() : updated.name,
      userOverride: override == null ? const Value.absent() : Value(override.toStr()),
    );
  }

  /// The content just downloaded to [tempFile], decoded when it is base64, as [complete] returns it.
  static TaskEither<ProfileFailure, Unit> _completeContent(File tempFile, CompleteContentCallback? complete) =>
      TaskEither.tryCatch(() async {
        if (complete == null) return unit;
        final content = safeDecodeBase64((await tempFile.readAsString()).trim());
        final completed = await complete(content);
        if (completed != content) await tempFile.writeAsString(completed, flush: true);
        return unit;
      }, (err, st) => err is ProfileFailure ? err : ProfileFailure.unexpected(err, st));

  /// The stored profile at [file] as it is now; null when there is none, or it can not be read: nothing
  /// is carried over from it then, and the update goes on.
  static TaskEither<ProfileFailure, String?> _storedConfig(File file) => TaskEither(() async {
    try {
      return right(await file.exists() ? await file.readAsString() : null);
    } catch (_) {
      return right(null);
    }
  });

  /// [entry] marked serverless only, or not, from the config the core just stored for it at [file]
  /// ([ProfileParser.withServerless]); a stored config that can not be read marks nothing.
  static TaskEither<ProfileFailure, ProfileEntriesCompanion> _markServerless(ProfileEntriesCompanion entry, File file) =>
      _storedConfig(file).map((stored) => ProfileParser.withServerless(entry, stored ?? ''));

  /// The stored profile at [file], just updated, with what the user gave the OpenVPN endpoints of
  /// profile [id] in [before], the profile as it was: their credentials and the server certificates
  /// they trusted, which the server does not send, while it sends the certificate authority the
  /// trust put aside (see [ProfileCredentials.carryOvpnEdits], [OvpnTrustStore]).
  TaskEither<ProfileFailure, Unit> _keepOvpnUserEdits(String id, File file, String? before) => TaskEither.tryCatch(() async {
    if (before == null || !ProfileCredentials.hasOvpnEndpoint(before)) return unit;
    final now = await file.readAsString();
    final kept = ProfileCredentials.carryOvpnEdits(before, now, casReplaced: await _ovpnTrust.read(id));
    if (kept.json != now) await file.writeAsString(kept.json, flush: true);
    await _ovpnTrust.write(id, kept.casReplaced);
    return unit;
  }, ProfileFailure.unexpected);

  /// A profile the core can not read carries what was read, for the user to see in the details.
  static ProfileFailure _withReceived(ProfileFailure failure, ReceivedSubscription? received) => switch (failure) {
    ProfileInvalidConfigFailure(configOptionFailure: null, received: null) when received != null => failure.copyWith(
      received: received,
    ),
    _ => failure,
  };

  @override
  TaskEither<ProfileFailure, Unit> validateConfig(
    String path,
    String tempPath,
    String? profileOverride,
    bool debug, {
    String? password,
    SkippedLinksCallback? onSkipped,
  }) =>
      TaskEither.fromEither(_configOptionRepo.fullOptionsOverrided(profileOverride))
          .mapLeft((configOptionFailure) => ProfileFailure.invalidConfig(null, configOptionFailure))
          .flatMap(
            (overridedOptions) => _singbox
                .validateConfigByPath(
                  path,
                  tempPath,
                  debug,
                  options: overridedOptions,
                  connectionOptions: _connectionOptions,
                  hwid: _hwid?.call() ?? '',
                  password: password ?? '',
                  onSkipped: onSkipped,
                )
                .mapLeft(
                  (failure) => ProfileFailure.invalidConfig(failure.message, null, null, failure.needPassword),
                ),
          );

  /// The options the active profile connects with, null without one.
  Future<SingboxConfigOption?> _connectionOptions() async {
    final active = (await _profileDataSource.getActiveProfile())?.toEntity();
    if (active == null) return null;
    final options = _configOptionRepo.fullOptionsOverrided(active.profileOverride()).toNullable();
    return options == null ? null : withChainProfileContentFrom(
            options,
            _profilePathResolver,
            (id) async => (await _profileDataSource.getById(id))?.toEntity().hopFilter,
          );
  }

  @override
  TaskEither<ProfileFailure, String> generateConfig(String id) => TaskEither.fromEither(
    Either.tryCatch(() => _profilePathResolver.file(id), ProfileFailure.unexpected),
  ).flatMap((configFile) => _singbox.generateFullConfigByPath(configFile.path).mapLeft(ProfileFailure.unexpected));

  @override
  TaskEither<ProfileFailure, String> getRawConfig(String id) {
    return TaskEither.fromEither(
      Either.tryCatch(() => _profilePathResolver.file(id), ProfileFailure.unexpected),
    ).flatMap((configFile) => TaskEither.tryCatch(() => configFile.readAsString(), ProfileFailure.unexpected));
  }
}
