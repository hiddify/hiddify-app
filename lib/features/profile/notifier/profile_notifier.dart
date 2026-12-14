import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:fpdart/fpdart.dart';
import 'package:hiddify/core/haptic/haptic_service.dart';
import 'package:hiddify/core/http_client/http_client_provider.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/model/failures.dart';
import 'package:hiddify/core/notification/in_app_notification_controller.dart';
import 'package:hiddify/core/router/dialog/dialog_notifier.dart';
import 'package:hiddify/features/connection/notifier/connection_notifier.dart';
import 'package:hiddify/features/profile/add/model/free_profiles_model.dart';
import 'package:hiddify/features/profile/data/profile_data_providers.dart';
import 'package:hiddify/features/profile/data/profile_repository.dart';
import 'package:hiddify/features/profile/data/subscription_identity.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/profile/model/profile_failure.dart';
import 'package:hiddify/features/profile/model/profile_protection.dart';
import 'package:hiddify/features/profile/notifier/active_profile_notifier.dart';
import 'package:hiddify/features/profile/protection/password_dialog.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service_provider.dart';
import 'package:hiddify/utils/riverpod_utils.dart';
import 'package:hiddify/utils/utils.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'profile_notifier.g.dart';

/// The failure dialog of an add or an update: a download that failed explains itself in its own
/// dialog, with its problem as the title, and so does a profile that holds no config, with what was
/// received in its details.
void showProfileFailure(Ref ref, TranslationsEn t, Object error, {required String action}) {
  final dialogs = ref.read(dialogNotifierProvider.notifier);
  if (error is ProfileDownloadFailure) {
    dialogs.showDownloadFailure(error, action: action);
  } else if (error case ProfileInvalidConfigFailure(:final received?)) {
    dialogs.showInvalidProfile(error, received: received, action: action);
  } else {
    dialogs.showCustomAlertFromErr(t.presentError(error, action: action));
  }
}

/// A download attempt that failed while the next one runs, for the add profile sheet to show why
/// it takes longer; null while no attempt failed.
typedef ProfileDownloadRetry = ({ProfileDownloadFailure failure, int next, int of});

@riverpod
class AddProfileRetry extends _$AddProfileRetry {
  @override
  ProfileDownloadRetry? build() => null;

  // ignore: use_setters_to_change_properties
  void set(ProfileDownloadRetry? retry) => state = retry;
}

@riverpod
class AddProfileNotifier extends _$AddProfileNotifier with AppLogger {
  @override
  AsyncValue<Unit?> build() {
    ref.disposeDelay(const Duration(minutes: 1));
    ref.onDispose(() {
      loggy.debug("disposing");
      _cancelToken?.cancel();
    });
    listenSelf((previous, next) {
      // a failed attempt is shown only while the add it belongs to runs. Riverpod 3 also calls
      // this for the first value, while the provider builds, when no other provider may change
      if (previous != null && previous.isLoading != next.isLoading) {
        ref.read(addProfileRetryProvider.notifier).set(null);
      }
      final t = ref.read(translationsProvider).requireValue;
      final notification = ref.read(inAppNotificationControllerProvider);
      switch (next) {
        case AsyncData(value: final _?):
          notification.showSuccessToast(t.pages.profiles.msg.save.success);
        case AsyncError(:final error):
          if (error case ProfileInvalidUrlFailure()) {
            notification.showErrorToast(t.pages.profiles.msg.invalidUrl);
          } else if (error case ProfileCancelByUserFailure()) {
            return;
          } else {
            showProfileFailure(ref, t, error, action: t.pages.profiles.msg.add.failure);
          }
        default:
          break;
      }
    });
    ref.onDispose(() {
      if (!(_cancelToken?.isCancelled ?? true)) _cancelToken?.cancel();
    });
    return const AsyncData(null);
  }

  ProfileRepository get _profilesRepo => ref.read(profileRepositoryProvider).requireValue;
  CancelToken? _cancelToken;

  /// Shows the failed attempt in the sheet until the next one ends.
  void _onRetry(ProfileDownloadFailure failure, int next, int of) =>
      ref.read(addProfileRetryProvider.notifier).set((failure: failure, next: next, of: of));

  /// The URL being added is already a profile: ask whether to add a separate copy (#2865).
  Future<bool> _confirmDuplicate(ProfileEntity existing) {
    final t = ref.read(translationsProvider).requireValue;
    return ref.read(dialogNotifierProvider.notifier).showConfirmation(
      title: t.pages.profiles.duplicate.title,
      message: t.pages.profiles.duplicate.message(name: existing.name),
      positiveBtnTxt: t.pages.profiles.duplicate.action,
    );
  }

  Future<void> addClipboard(String rawInput) async {
    if (state.isLoading) return;
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      // final activeProfile = await ref.read(activeProfileProvider.future);
      // final markAsActive = activeProfile == null || ref.read(Preferences.markNewProfileActive);
      final TaskEither<ProfileFailure, Unit> task;
      // an encodify text is decoded first (a password asked for when it is locked); a link
      // encrypted with the app key is a subscription the core alone opens
      final input = await _unwrapEncoded(rawInput);
      if (isEncryptedLink(input) && await _isEncryptedLink(input)) {
        loggy.debug("adding remote profile, encrypted link");
        task = _profilesRepo.upsertRemote(
          input.trim(),
          cancelToken: _cancelToken = CancelToken(),
          activate: true,
          onDuplicate: _confirmDuplicate,
          onRetry: _onRetry,
        );
      } else if (LinkParser.parse(input) case (final rs)?) {
        loggy.debug("adding remote profile");
        task = _profilesRepo.upsertRemote(
          rs.url,
          userOverride: rs.name.isNotEmpty ? UserOverride(name: rs.name) : null,
          cancelToken: _cancelToken = CancelToken(),
          activate: true,
          onDuplicate: _confirmDuplicate,
          onRetry: _onRetry,
        );
      } else {
        loggy.debug("adding profile, content");
        task = _profilesRepo.addLocal(safeDecodeBase64(input)).map((_) => unit);
      }
      return await task
          .match(
            (err) {
              loggy.warning("failed to add profile", err);
              throw err;
            },
            (_) {
              loggy.info("successfully added profile");
              return unit;
            },
          )
          .run();
    });
  }

  /// [input] decoded when it is an encodify text, trying this device's HWID, then asking for a
  /// password while it is locked; anything else as it is. Cancelling the password ends the add.
  Future<String> _unwrapEncoded(String input) async {
    if (LinkParser.parse(input) != null) return input;
    final core = ref.read(hiddifyCoreServiceProvider);
    final hwid = ref.read(SubscriptionPreferences.hwid);
    final EncodifyDecodeResponse first;
    try {
      first = await core.encodifyDecode(input, [hwid]);
    } catch (e) {
      loggy.warning("could not check for an encodify text", e);
      return input;
    }
    var response = first;
    String? error;
    while (response.status == EncodifyStatus.ENCODIFY_NEED_PASSWORD) {
      final t = ref.read(translationsProvider).requireValue;
      final password = await ref
          .read(dialogNotifierProvider.notifier)
          .show<String>(PasswordDialog(message: t.pages.profiles.protection.cannotUnderstand, error: error));
      if (password == null) throw const ProfileFailure.cancelByUser();
      response = await core.encodifyDecode(input, [hwid, password]);
      error = t.pages.profiles.protection.wrongPassword;
    }
    if (response.status != EncodifyStatus.ENCODIFY_DECODED) return input;
    loggy.debug("decoded an encodify text (${response.method}, ${response.lang})");
    return utf8.decode(response.content, allowMalformed: true);
  }

  /// Whether [content], encrypted with the app key, holds a subscription link. An encrypted
  /// content this build cannot open fails the add with the reason.
  Future<bool> _isEncryptedLink(String content) async {
    final inspect = await ref.read(hiddifyCoreServiceProvider).configInspect(content);
    if (inspect.error.isNotEmpty) {
      final t = ref.read(translationsProvider).requireValue;
      throw ProfileFailure.invalidConfig(
        inspect.canOpen
            ? t.pages.profiles.protection.notALinkOrConfig(reason: inspect.error)
            : t.pages.profiles.protection.cannotOpen,
      );
    }
    return inspect.isLink;
  }

  /// Adds all the files of a zip as one profile named [name]. The files are merged into one text that goes straight to
  /// the core, which decides which of them are valid configs.
  Future<void> addArchive(Uint8List zipBytes, {required String name}) async {
    if (state.isLoading) return;
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final text = readZipText(zipBytes);
      if (text.isEmpty) throw const ProfileFailure.invalidConfig();
      return await _profilesRepo
          .addLocal(text, userOverride: UserOverride(name: name))
          .match(
            (err) {
              loggy.warning("failed to add profile from zip", err);
              throw err;
            },
            (_) {
              loggy.info("successfully added profile from zip");
              return unit;
            },
          )
          .run();
    });
  }

  /// Adds a config the user built in the config editor as a local profile named [name].
  Future<void> addConfig(String content, {required String name}) async {
    if (state.isLoading) return;
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      return await _profilesRepo
          .addLocal(content, userOverride: UserOverride(name: name))
          .match(
            (err) {
              loggy.warning("failed to add the profile built in the editor", err);
              throw err;
            },
            (_) {
              loggy.info("successfully added the profile built in the editor");
              return unit;
            },
          )
          .run();
    });
  }

  Future<void> addManual({required String url, required UserOverride userOverride}) async {
    if (state.isLoading) return;
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final task = _profilesRepo.upsertRemote(
        url,
        userOverride: userOverride,
        activate: true,
        onDuplicate: _confirmDuplicate,
        onRetry: _onRetry,
      );
      return await task
          .match(
            (err) {
              loggy.warning("failed to add profile", err);
              throw err;
            },
            (r) {
              loggy.info("successfully added profile, mark as active? [true]");
              return r;
            },
          )
          .run();
    });
  }
}

@riverpod
class UpdateProfileNotifier extends _$UpdateProfileNotifier with AppLogger {
  Timer? _resetTimer;

  @override
  AsyncValue<Unit?> build(String id) {
    ref.disposeDelay(const Duration(minutes: 1));
    ref.onDispose(() => _resetTimer?.cancel());
    return const AsyncData(null);
  }

  ProfileRepository get _profilesRepo => ref.read(profileRepositoryProvider).requireValue;

  Future<void> updateProfile(RemoteProfileEntity profile, {bool isBulk = false}) async {
    if (state.isLoading) return;
    _resetTimer?.cancel();
    state = const AsyncLoading();
    if (!isBulk) await ref.read(hapticServiceProvider.notifier).lightImpact();
    state = await AsyncValue.guard(() async {
      return await _profilesRepo
          .upsertRemote(profile.url, profileId: profile.id)
          .match(
            (err) {
              loggy.warning("failed to update profile", err);
              throw err;
            },
            (_) async {
              loggy.info('successfully updated profile');

              await ref.read(activeProfileProvider.future).then((active) async {
                if (active != null && active.id == profile.id) {
                  await ref.read(connectionNotifierProvider.notifier).reconnect(profile);
                }
              });
              return unit;
            },
          )
          .run();
    });

    // A single update the user started reports its result: a failure in a dialog, a success in a
    // toast, as the button's flash is easy to miss (on the home card it is the only sign). A bulk
    // run stays silent here: its own dialog shows each profile's result.
    if (!isBulk) {
      final t = ref.read(translationsProvider).requireValue;
      if (state case AsyncError(:final error)) {
        showProfileFailure(ref, t, error, action: t.pages.profiles.msg.update.failure);
      } else {
        ref.read(inAppNotificationControllerProvider).showSuccessToast(t.pages.profiles.msg.update.success);
      }
    }

    // Hold the success/failure result for 2s so the leading can flash an icon,
    // then reset to idle. Kept in the provider (not widget state) so it survives
    // the profile list re-sorting that happens right after an update.
    _resetTimer?.cancel();
    _resetTimer = Timer(const Duration(seconds: 2), () => state = const AsyncData(null));
  }
}

@riverpod
class FreeSwitchNotifier extends _$FreeSwitchNotifier {
  @override
  bool build() {
    return false;
  }

  Future<void> onChange(bool value) async => state = value;
}

@riverpod
class AddProfilePageNotifier extends _$AddProfilePageNotifier {
  @override
  AddProfilePages build() => AddProfilePages.options;

  void goOptions() => state = AddProfilePages.options;
  void goManual() => state = AddProfilePages.manual;
}

enum AddProfilePages { options, manual }

@riverpod
class FreeProfilesNotifier extends _$FreeProfilesNotifier with AppLogger {
  static const _url = 'https://raw.githubusercontent.com/hiddify/hiddify-app/refs/heads/main/test.configs/free_configs';

  @override
  Future<List<FreeProfile>> build() async {
    final httpClient = ref.watch(httpClientProvider);
    final core = ref.watch(hiddifyCoreServiceProvider);

    // The core first, as for a subscription: it trusts the roots it ships, which an old Android
    // (7.0 has no ISRG Root X1) lacks, and it does not take a filter's reset of Dart's handshake.
    try {
      final rs = await core.fetchUrl(_url, userAgent: httpClient.userAgent, timeout: const Duration(seconds: 30));
      if (rs.error == FetchUrlError.FETCH_URL_ERROR_NONE && rs.statusCode == 200) {
        return _parse(utf8.decode(rs.body));
      }
      loggy.warning(
        'core download of the free profiles failed: ${rs.error == FetchUrlError.FETCH_URL_ERROR_NONE ? 'HTTP ${rs.statusCode}' : '${rs.error.name} ${rs.errorDetail}'}',
      );
    } catch (e, st) {
      loggy.warning('core download of the free profiles failed', e, st);
    }

    try {
      final res = await httpClient.get(_url);
      if (res.statusCode == 200) return _parse(res.data.toString());
      loggy.error('download of the free profiles failed: HTTP ${res.statusCode}');
    } catch (e, st) {
      loggy.error('download of the free profiles failed', e, st);
      rethrow;
    }
    return <FreeProfile>[];
  }

  List<FreeProfile> _parse(String body) =>
      FreeProfilesModel.fromJson(jsonDecode(body) as Map<String, dynamic>).profiles;
}

@riverpod
Future<List<FreeProfile>> freeProfilesFilteredByRegion(Ref ref) async {
  final freeProfiles = await ref.watch(freeProfilesNotifierProvider.future);
  final region = ref.watch(ConfigOptions.region);
  return freeProfiles.where((e) => e.region.contains(region.name) || e.region.isEmpty).toList();
}
