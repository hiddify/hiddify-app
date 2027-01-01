import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:fpdart/fpdart.dart';
import 'package:hiddify/core/haptic/haptic_service.dart';
import 'package:hiddify/core/http_client/github_download.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/model/failures.dart';
import 'package:hiddify/core/notification/in_app_notification_controller.dart';
import 'package:hiddify/core/router/dialog/dialog_notifier.dart';
import 'package:hiddify/features/connection/notifier/connection_notifier.dart';
import 'package:hiddify/features/profile/add/model/free_profiles_model.dart';
import 'package:hiddify/features/profile/add/profile_files.dart';
import 'package:hiddify/features/profile/config_editor/model/device_fields.dart';
import 'package:hiddify/features/profile/data/http_proxy_link.dart';
import 'package:hiddify/features/panel/data/trusted_servers.dart';
import 'package:hiddify/features/panel/widget/trust_server_dialog.dart';
import 'package:hiddify/features/profile/data/profile_credentials.dart';
import 'package:hiddify/features/profile/data/profile_data_providers.dart';
import 'package:hiddify/features/profile/data/profile_repository.dart';
import 'package:hiddify/features/profile/data/subscription_identity.dart';
import 'package:hiddify/features/profile/model/download_problem.dart';
import 'package:hiddify/features/profile/model/duplicate_profile_choice.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/profile/model/profile_failure.dart';
import 'package:hiddify/features/profile/model/profile_protection.dart';
import 'package:hiddify/features/profile/model/skipped_links.dart';
import 'package:hiddify/features/profile/notifier/active_profile_notifier.dart';
import 'package:hiddify/features/profile/protection/password_dialog.dart';
import 'package:hiddify/features/profile/widget/credentials_dialog.dart';
import 'package:hiddify/features/profile/widget/duplicate_profile_dialog.dart';
import 'package:hiddify/features/profile/widget/several_links_dialog.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service_provider.dart';
import 'package:hiddify/utils/riverpod_utils.dart';
import 'package:hiddify/utils/utils.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'profile_notifier.g.dart';

/// The failure dialog of an add or an update: a download that failed explains itself in its own
/// dialog, with its problem as the title, and so does a profile that holds no config, with what was
/// received in its details. [updated] is the profile whose update failed: when its server says that the
/// subscription is gone, the dialog offers to delete it.
void showProfileFailure(
  Ref ref,
  TranslationsEn t,
  Object error, {
  required String action,
  RemoteProfileEntity? updated,
}) {
  final dialogs = ref.read(dialogNotifierProvider.notifier);
  if (error is ProfileDownloadFailure) {
    final gone = updated != null && ProfileFailure.saysGone(updated.url, error);
    dialogs.showDownloadFailure(error, action: action, gone: gone ? updated : null);
  } else if (error case ProfileInvalidConfigFailure(:final received?)) {
    dialogs.showInvalidProfile(error, received: received, action: action);
  } else {
    dialogs.showCustomAlertFromErr(t.presentError(error, action: action));
  }
}

/// Asks the user whether to trust the server of a person's share [link] whose certificate nobody signed,
/// when that is the [failure] of its download. True: its key is kept, and the download may go again.
Future<bool> askToTrustServer(Ref ref, String link, ProfileFailure? failure) async {
  final server = TrustedServers.serverOf(link);
  if (server == null || failure is! ProfileDownloadFailure || failure.certificateKey == null) return false;
  final key = failure.certificateKey!;
  final dialogs = ref.read(dialogNotifierProvider.notifier);
  final known = ref.read(TrustedServers.keys);
  final keys = ref.read(TrustedServers.keys.notifier);
  final trusted = await dialogs.show<bool>(
    TrustServerDialog(
      host: Uri.parse(link.trim()).host,
      certificateKey: key,
      changed: known[server] != null && known[server] != key,
    ),
  );
  if (trusted != true) return false;
  await keys.update({...known, server: key});
  return true;
}

/// Asks the user for the user name and password of the subscription at [link], whose server asks
/// for them (HTTP basic authentication); null when cancelled. A link that carries some already
/// had wrong ones.
Future<Credentials?> askSubscriptionCredentials(Ref ref, String link) {
  final given = ProfileCredentials.basicAuthOf(link);
  final c = ref.read(translationsProvider).requireValue.pages.profiles.credentials;
  return ref
      .read(dialogNotifierProvider.notifier)
      .show<Credentials>(
        CredentialsDialog(
          title: c.subscriptionTitle,
          message: c.subscriptionMsg,
          username: given?.username,
          error: given == null ? null : c.wrong,
        ),
      );
}

/// Asks the user for the password the content of a subscription is locked with, and tells that it is kept with the
/// profile; null when cancelled, or when the user left while it was downloading.
Future<String?> _askOpeningPassword(Ref ref, {required bool wrong}) async {
  if (!ref.mounted) return null;
  final p = ref.read(translationsProvider).requireValue.pages.profiles.protection;
  return await ref
      .read(dialogNotifierProvider.notifier)
      .show<String>(PasswordDialog(message: p.subscriptionLocked, error: wrong ? p.wrongPassword : null));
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

/// Tells that a profile was saved: [saved], or, when some links of it could not be read, that they are missing,
/// with a button that lists them; and the [deviceFields] of a config, which the core left out of it.
void _showSaved(Ref ref, String saved, SkippedLinks? skipped, [Set<String> deviceFields = const {}]) {
  final notification = ref.read(inAppNotificationControllerProvider);
  final t = ref.read(translationsProvider).requireValue;
  final done = deviceFields.isEmpty
      ? saved
      : '$saved\n${t.pages.configEditor.deviceFields(fields: deviceFields.join(', '))}';
  if (skipped == null) {
    return deviceFields.isEmpty ? notification.showSuccessToast(done) : notification.showInfoToast(done);
  }
  // read now: the toast outlives the provider this runs in
  final dialogs = ref.read(dialogNotifierProvider.notifier);
  // why the first could not be read says little about the rest: the list behind the button has it for each
  final reason = skipped.links.isEmpty ? skipped.reason : '';
  final missing = t.pages.profiles.msg.skippedLinks(count: skipped.count, reason: reason).trim();
  notification.showInfoToast(
    "$done\n$missing",
    action: skipped.links.isEmpty
        ? null
        : (label: t.errors.download.details, onPressed: () => unawaited(dialogs.showSkippedLinks(skipped))),
  );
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
      final skipped = _skipped;
      final deviceFields = _deviceFields;
      if (!next.isLoading) {
        _skipped = null;
        _deviceFields = const {};
      }
      switch (next) {
        case AsyncData(value: final _?):
          _showSaved(ref, t.pages.profiles.msg.save.success, skipped, deviceFields);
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

  /// The links left out of what the add under way adds, one profile or several files.
  SkippedLinks? _skipped;

  /// The file being added, when it is one of several: the links left out of it are numbered in it.
  String? _file;

  /// The fields of the configs added that the core leaves out ([deviceFieldsOf]).
  var _deviceFields = const <String>{};

  void _onSkipped(SkippedLinks skipped) => _skipped = (
    count: (_skipped?.count ?? 0) + skipped.count,
    reason: _skipped?.reason ?? skipped.reason,
    links: [
      ...?_skipped?.links,
      for (final link in skipped.links) (file: _file, number: link.number, name: link.name, reason: link.reason),
    ],
  );

  /// Asks, once for one add, what to do when the link is already a profile: the answer holds for the
  /// downloads after it too, such as the one with the credentials its server asks for.
  DuplicateProfileCallback _askDuplicate() {
    Future<DuplicateProfileChoice?>? answer;
    return (existing) => answer ??= ref
        .read(dialogNotifierProvider.notifier)
        .show<DuplicateProfileChoice>(DuplicateProfileDialog(name: existing.name));
  }

  /// The most subscription links one text may add: each becomes a profile, and the text may be a stranger's.
  static const maxLinks = 20;

  /// The profiles the lists of links in the add under way added, beyond the one a text is counted as, and the
  /// links of them that failed.
  var _moreAdded = 0;
  var _failedLinks = const <({String name, Object error})>[];

  /// Adds the profile [rawInput] is, or, when it is a list of subscription links and nothing else, a profile for
  /// each. Every text the user adds comes here or to [addFiles], whichever way it came.
  Future<void> addClipboard(String rawInput) async {
    if (state.isLoading) return;
    final cancelled = _start();
    final result = await AsyncValue.guard(() => _addText(rawInput, cancelled));
    if (_replaced(cancelled)) return;
    state = result;
    _tellFailed(added: 1, failed: const []);
  }

  /// Starts an add. The answer tells, from then on, whether the user cancelled it: the sheet's Cancel invalidates
  /// this provider, which ends the download under way, and the add must not go on with its next item.
  bool Function() _start() {
    var cancelled = false;
    ref.onDispose(() => cancelled = true);
    state = const AsyncLoading();
    _moreAdded = 0;
    _failedLinks = const [];
    return () => cancelled;
  }

  /// Whether an add that was [cancelled] ends when another one runs already, whose state is not its to set.
  bool _replaced(bool Function() cancelled) => cancelled() && (!ref.mounted || state.isLoading);

  /// Names what failed of an add that succeeded for the rest: the [failed] ones, and links of a list. It is called
  /// after the state is set: the success toast the new state shows would replace this one.
  void _tellFailed({required int added, required List<({String name, Object error})> failed}) {
    final all = [...failed, ..._failedLinks];
    if (all.isEmpty || !ref.mounted) return;
    final t = ref.read(translationsProvider).requireValue;
    ref
        .read(inAppNotificationControllerProvider)
        .showErrorToast(
          t.pages.profiles.msg.add.filesPartial(
            added: added + _moreAdded,
            failed: all.length,
            names: all.map((f) => f.name).join(', '),
          ),
        );
  }

  /// Fails with the first failure of [result] when nothing was added.
  static void _throwIfNoneAdded(ProfilesAddResult result) {
    if (result.added == 0) throw result.failed.firstOrNull?.error ?? const ProfileFailure.cancelByUser();
  }

  /// Adds the [files] the user picked, one after another, each as [addClipboard] would or, a zip, as
  /// one profile of all its files. The sheet shows the loading view until the last one ends. When some
  /// were added the add succeeds and a toast names the ones that failed; when none was, it fails with
  /// the first failure.
  Future<void> addFiles(List<ProfileFile> files) async {
    if (files.isEmpty || state.isLoading) return;
    final cancelled = _start();
    var failed = const <({String name, Object error})>[];
    var added = 0;
    final outcome = await AsyncValue.guard(() async {
      void begin(ProfileFile file) => _file = files.length > 1 ? file.name : null;
      final result = await addProfileFiles(
        files,
        addText: (file) {
          begin(file);
          return _addText(decodeTextBytes(file.bytes), cancelled);
        },
        addArchive: (file) {
          begin(file);
          return _addArchive(file.bytes, name: zipProfileName(file));
        },
        cancelled: cancelled,
      );
      _throwIfNoneAdded(result);
      failed = result.failed;
      added = result.added;
      return unit;
    });
    if (_replaced(cancelled)) return;
    state = outcome;
    _file = null;
    _tellFailed(added: added, failed: failed);
  }

  /// Adds what [rawInput] holds: a profile, or one for each link of a list of subscription links ([LinkParser.list]).
  /// A list with an HTTP proxy in it is a list of servers: one profile.
  Future<Unit> _addText(String rawInput, bool Function() cancelled) async {
    // an encodify text is decoded first (a password asked for when it is locked), as the invisible characters
    // that [LinkParser.list] drops may be what holds it
    final input = await _unwrapEncoded(rawInput);
    final links = LinkParser.list(input);
    if (links.length == 1) return _addOne(links.single);
    if (links.isEmpty || links.any(HttpProxyLink.mayBeProxy)) return _addOne(input);
    if (links.length > maxLinks) throw ProfileFailure.tooManyLinks(count: links.length, max: maxLinks);
    if (LinkParser.nameMayHoldLink(input)) {
      final choice = await ref
          .read(dialogNotifierProvider.notifier)
          .show<SeveralLinksChoice>(SeveralLinksDialog(hosts: [for (final link in links) _hostOf(link)]));
      switch (choice) {
        case null:
          throw const ProfileFailure.cancelByUser();
        case SeveralLinksChoice.one:
          return _addOne(input);
        case SeveralLinksChoice.all:
      }
    }
    return _addLinks(links, cancelled);
  }

  // the host alone: the rest of a link holds the user's token
  static String _hostOf(String link) => Uri.tryParse(LinkParser.parse(link)!.url)?.host ?? '';

  /// Adds a remote profile for each of [links]; the first that is added becomes the active one. A link that is a
  /// profile already is updated, with no question for each.
  Future<Unit> _addLinks(List<String> links, bool Function() cancelled) async {
    final file = _file;
    String nameOf((int, String) link) => '${link.$1 + 1}. ${_hostOf(link.$2)}';
    var activate = true;
    final result = await addEach(
      links.indexed.toList(),
      nameOf: nameOf,
      add: (link) async {
        ref.read(addProfileRetryProvider.notifier).set(null);
        _file = [?file, nameOf(link)].join(', ');
        await _addOne(link.$2, activate: activate, askDuplicate: false);
        activate = false;
      },
      cancelled: cancelled,
    );
    _file = file;
    _throwIfNoneAdded(result);
    _moreAdded += result.added - 1;
    _failedLinks = [..._failedLinks, ...result.failed];
    return unit;
  }

  /// Adds the one profile [input] is: a subscription link, or a config's content.
  Future<Unit> _addOne(String input, {bool activate = true, bool askDuplicate = true}) async {
    // final activeProfile = await ref.read(activeProfileProvider.future);
    // final markAsActive = activeProfile == null || ref.read(Preferences.markNewProfileActive);
    final TaskEither<ProfileFailure, Unit> task;
    // a link encrypted with the app key is a subscription the core alone opens
    if (isEncryptedLink(input) && await _isEncryptedLink(input)) {
      loggy.debug("adding remote profile, encrypted link");
      task = _profilesRepo.upsertRemote(
        input.trim(),
        cancelToken: _cancelToken = CancelToken(),
        activate: true,
        onDuplicate: _askDuplicate(),
        onRetry: _onRetry,
        onSkipped: _onSkipped,
        completeContent: _withSubscriptionCredentials,
        askPassword: _askPassword,
      );
    } else if (LinkParser.parse(input) case (final rs)?) {
      loggy.debug("adding remote profile");
      final userOverride = rs.name.isNotEmpty ? UserOverride(name: rs.name) : null;
      final onDuplicate = askDuplicate ? _askDuplicate() : null;
      final download = _withBasicAuth(
        rs.url,
        (link, replaces) => _profilesRepo.upsertRemote(
          link,
          replaces: replaces,
          userOverride: userOverride,
          cancelToken: _cancelToken = CancelToken(),
          activate: activate,
          onDuplicate: onDuplicate,
          onRetry: _onRetry,
          onSkipped: _onSkipped,
          completeContent: _withSubscriptionCredentials,
          askPassword: _askPassword,
        ),
      );
      // an http(s) link the user gave, not the subscription of a deep link, may be an HTTP(S) proxy.
      // It is given to the core as the user wrote it: rs.url went through Uri, which drops :80 and :443
      final proxyLink = input.trim();
      task = LinkParser.simple(input) == null
          ? download
          : HttpProxyLink.orAsProxy(proxyLink, download, () {
              loggy.debug("the link could not be downloaded, adding it as an HTTP proxy");
              return _profilesRepo.addLocal(proxyLink, userOverride: userOverride).map((_) => unit);
            });
    } else {
      loggy.debug("adding profile, content");
      final content = await _withOvpnCredentials(safeDecodeBase64(input));
      // told with the success: the core leaves these out and says it only in its log
      _deviceFields = {..._deviceFields, ...deviceFieldsOf(content)};
      task = _profilesRepo.addLocal(content, onSkipped: _onSkipped).map((_) => unit);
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
  }

  /// [download] of the subscription at [url]; while its server asks for a user name and password
  /// (HTTP basic authentication), asks the user for them and downloads it again with them in the
  /// link, which the profile then keeps. Cancelling ends with the failure. [download] is told the
  /// link the one it downloads replaces, [url] as it was given, null the first time: a profile that is
  /// there with that link takes the new one when its download succeeds, so adding the link of a
  /// profile again does not add a second profile, and credentials that are refused do not take the
  /// place of its link.
  TaskEither<ProfileFailure, Unit> _withBasicAuth(
    String url,
    TaskEither<ProfileFailure, Unit> Function(String url, String? replaces) download,
  ) => TaskEither(() async {
    var link = url;
    String? replaces;
    while (true) {
      final result = await download(link, replaces).run();
      final failure = result.getLeft().toNullable();
      if (await askToTrustServer(ref, link, failure)) continue;
      if (failure is! ProfileDownloadFailure || failure.problem != DownloadProblem.authRequired) return result;
      // a link encrypted with the app key is the core's alone to open: credentials can not be put in it
      if (isEncryptedLink(link)) return result;
      final credentials = await askSubscriptionCredentials(ref, link);
      if (credentials == null) return result;
      loggy.debug("the subscription asks for basic authentication, trying with the user's credentials");
      replaces ??= link;
      link = ProfileCredentials.withBasicAuth(link, credentials);
    }
  });

  Future<String?> _askPassword({required bool wrong}) => _askOpeningPassword(ref, wrong: wrong);

  /// [_withOvpnCredentials] for the [content] of a subscription being added. One with several servers without
  /// credentials is added as it is: they may not share an account, and one answer would go to all of them.
  /// `OvpnPrompt` then asks for each server that refuses the connection.
  Future<String> _withSubscriptionCredentials(String content) async {
    // the user left while it was downloading: nobody is there to answer
    if (!ref.mounted || ProfileCredentials.vpnJsonCountWithoutCredentials(content) > 1) return content;
    return _withOvpnCredentials(content);
  }

  /// [content] with the user name and password the user gives, when it is an OpenVPN profile that
  /// asks for them (auth-user-pass), or a sing-box config with an OpenVPN, SSTP or OpenConnect endpoint, and
  /// does not carry them; as it is otherwise. Cancelling adds it without them: the app then asks again
  /// when the server refuses the connection.
  Future<String> _withOvpnCredentials(String content) async {
    final t = ref.read(translationsProvider).requireValue;
    final c = t.pages.profiles.credentials;
    if (ProfileCredentials.vpnJsonNeedsCredentials(content)) {
      final (:server, :type) = ProfileCredentials.vpnJsonServer(content);
      final credentials = await ref
          .read(dialogNotifierProvider.notifier)
          .show<Credentials>(
            CredentialsDialog(title: vpnSignInTitle(t, vpnServerOf(type)), message: c.openvpnMsg(name: server)),
          );
      if (credentials == null) return content;
      return ProfileCredentials.vpnJsonWithCredentials(content, credentials);
    }
    if (!ProfileCredentials.ovpnNeedsCredentials(content)) return content;
    final credentials = await ref
        .read(dialogNotifierProvider.notifier)
        .show<Credentials>(
          CredentialsDialog(title: c.openvpnTitle, message: c.openvpnMsg(name: ProfileCredentials.ovpnServer(content))),
        );
    if (credentials == null) return content;
    return ProfileCredentials.ovpnWithCredentials(content, credentials);
  }

  /// [input] decoded when it is an encodify text, trying this device's HWID, then asking for a
  /// password while it is locked; anything else as it is. Cancelling the password ends the add.
  Future<String> _unwrapEncoded(String input) async {
    if (LinkParser.parse(input) != null) return input;
    final core = ref.read(hiddifyCoreServiceProvider);
    final hwid = ref.read(SubscriptionPreferences.hwid);
    // the core answers not-encoded for any other text; failing to reach it is the add's failure,
    // or a locked text went on undecoded and failed later for another reason
    var response = await core.encodifyDecode(input, [hwid]);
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
  Future<Unit> _addArchive(Uint8List zipBytes, {required String name}) async {
    final text = readZipText(zipBytes);
    if (text.isEmpty) throw const ProfileFailure.invalidConfig();
    return await _profilesRepo
        .addLocal(text, userOverride: UserOverride(name: name), onSkipped: _onSkipped)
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
  }

  /// Adds a config the user built in the config editor as a local profile named [name].
  Future<void> addConfig(String content, {required String name}) async {
    if (state.isLoading) return;
    final cancelled = _start();
    final result = await AsyncValue.guard(() async {
      return await _profilesRepo
          .addLocal(content, userOverride: UserOverride(name: name), onSkipped: _onSkipped)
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
    if (_replaced(cancelled)) return;
    state = result;
  }

  Future<void> addManual({required String url, required UserOverride userOverride}) async {
    if (state.isLoading) return;
    final cancelled = _start();
    final result = await AsyncValue.guard(() async {
      final onDuplicate = _askDuplicate();
      final task = _withBasicAuth(
        url,
        (link, replaces) => _profilesRepo.upsertRemote(
          link,
          replaces: replaces,
          userOverride: userOverride,
          cancelToken: _cancelToken = CancelToken(),
          activate: true,
          onDuplicate: onDuplicate,
          onRetry: _onRetry,
          onSkipped: _onSkipped,
          completeContent: _withSubscriptionCredentials,
          askPassword: _askPassword,
        ),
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
    if (_replaced(cancelled)) return;
    state = result;
  }
}

@riverpod
class UpdateProfileNotifier extends _$UpdateProfileNotifier with AppLogger {
  static const _idleDelay = Duration(minutes: 1);

  Timer? _resetTimer;

  @override
  AsyncValue<Unit?> build(String id) {
    ref.disposeDelay(_idleDelay);
    ref.onDispose(() => _resetTimer?.cancel());
    return const AsyncData(null);
  }

  ProfileRepository get _profilesRepo => ref.read(profileRepositoryProvider).requireValue;

  /// The links left out of the profile by the update under way.
  SkippedLinks? _skipped;

  /// Updates [profile]; while its server asks for a user name and password, asks the user for them
  /// and keeps them in its link once the update with them succeeds: the link stays as it is when
  /// they are refused. A content locked with a password that the profile does not keep asks for it too. A bulk
  /// update runs unattended and does not ask, unless the user taps the profile's own update meanwhile ([_byUser]).
  TaskEither<ProfileFailure, Unit> _update(RemoteProfileEntity profile) => TaskEither(() async {
    var url = profile.url;
    while (true) {
      final result = await _profilesRepo
          .upsertRemote(
            url,
            profileId: profile.id,
            onSkipped: (s) => _skipped = s,
            askPassword: ({required wrong}) async => _byUser ? await _askOpeningPassword(ref, wrong: wrong) : null,
          )
          .run();
      final failure = result.getLeft().toNullable();
      // a link encrypted with the app key is the core's alone to open: credentials can not be put in it
      if (!_byUser || isEncryptedLink(url)) return result;
      if (await askToTrustServer(ref, url, failure)) continue;
      if (failure is! ProfileDownloadFailure || failure.problem != DownloadProblem.authRequired) return result;
      final credentials = await askSubscriptionCredentials(ref, url);
      if (credentials == null) return result;
      url = ProfileCredentials.withBasicAuth(url, credentials);
    }
  });

  /// The update under way, if any.
  Future<void>? _running;

  /// Whether the user waits for the update under way: they started it, or tapped the profile's update while
  /// a bulk one had it. It then asks them what it needs and tells how it ended.
  bool _byUser = false;

  /// Updates [profile]. While an update of it is already under way, waits for that one instead of
  /// starting another: once this returns, [state] holds the outcome, which "update all" reads.
  Future<void> updateProfile(RemoteProfileEntity profile, {bool isBulk = false}) {
    if (_running case final running?) {
      if (!isBulk && !_byUser) {
        _byUser = true;
        unawaited(ref.read(hapticServiceProvider.notifier).lightImpact());
      }
      return running;
    }
    _byUser = !isBulk;
    return _running = _updateProfile(profile).whenComplete(() => _running = null);
  }

  Future<void> _updateProfile(RemoteProfileEntity profile) async {
    // The bulk update reads this provider with no listener, so its disposeDelay runs from the start,
    // and a download that takes longer (slow or filtered networks, retries and fallbacks) would
    // find the provider disposed and fail on its next `ref` use.
    await ref.keepAliveWhile(() => _updateAndReport(profile), linger: _idleDelay);
  }

  Future<void> _updateAndReport(RemoteProfileEntity profile) async {
    _resetTimer?.cancel();
    _skipped = null;
    state = const AsyncLoading();
    if (_byUser) await ref.read(hapticServiceProvider.notifier).lightImpact();
    state = await AsyncValue.guard(() async {
      return await _update(profile)
          .match(
            (err) {
              loggy.warning("failed to update profile", err);
              throw err;
            },
            (_) async {
              loggy.info('successfully updated profile');

              final active = await ref.read(activeProfileProvider.future);
              if (active != null && active.id == profile.id) {
                // the profile as stored now, so what its new headers override is sent to the core,
                // which leaves a connection whose config did not change alone
                final updated = (await _profilesRepo.getById(profile.id).run()).toNullable();
                await ref.read(connectionNotifierProvider.notifier).reconnect(updated ?? active);
              }
              return unit;
            },
          )
          .run();
    });

    // A single update the user started reports its result: a failure in a dialog, a success in a
    // toast, as the button's flash is easy to miss (on the home card it is the only sign). A bulk
    // run stays silent here: its own dialog shows each profile's result.
    if (_byUser) {
      final t = ref.read(translationsProvider).requireValue;
      if (state case AsyncError(:final error)) {
        showProfileFailure(ref, t, error, action: t.pages.profiles.msg.update.failure, updated: profile);
      } else {
        _showSaved(ref, t.pages.profiles.msg.update.success, _skipped);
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
    // In the core: it trusts the roots it ships, which an old Android (7.0 has no ISRG Root X1)
    // lacks, it does not take a filter's reset of Dart's handshake, and where GitHub is blocked it
    // tries jsDelivr and the user's GitHub proxy. When none answers, the page asks the user to
    // connect to a proxy and try again.
    // a GitHub proxy set (or a core restarted) after a failure loads the list again
    ref.watch(ConfigOptions.githubProxy);
    ref.watch(hiddifyCoreServiceProvider);
    final rs = await fetchFromGithub(ref, _url);
    if (rs.statusCode == 200) return _parse(utf8.decode(rs.body));
    loggy.error('download of the free profiles failed: HTTP ${rs.statusCode}');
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
