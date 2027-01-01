import 'dart:convert';
import 'dart:isolate';

import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/model/failures.dart';
import 'package:hiddify/core/notification/in_app_notification_controller.dart';
import 'package:hiddify/core/router/dialog/dialog_notifier.dart';
import 'package:hiddify/features/connection/notifier/connection_notifier.dart';
import 'package:hiddify/features/profile/config_editor/model/config_document.dart';
import 'package:hiddify/features/profile/config_editor/model/device_fields.dart';
import 'package:hiddify/features/profile/data/profile_data_providers.dart';
import 'package:hiddify/features/profile/data/profile_repository.dart';
import 'package:hiddify/features/profile/details/profile_details_state.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/profile/model/profile_failure.dart';
import 'package:hiddify/features/profile/notifier/active_profile_notifier.dart';
import 'package:hiddify/utils/utils.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'profile_details_notifier.g.dart';

@riverpod
class ProfileDetailsNotifier extends _$ProfileDetailsNotifier with AppLogger {
  ProfileRepository get _profilesRepo => ref.read(profileRepositoryProvider).requireValue;

  /// The config while it loads; save waits for it.
  late Future<EditableConfig> _config;

  @override
  Future<ProfileDetailsState> build(String id) async {
    final prof = (await _profilesRepo.getById(id).run()).match((l) => throw l, (prof) {
      if (prof == null) {
        loggy.warning('profile with id: [$id] does not exist');
        throw const ProfileNotFoundFailure();
      }
      return prof;
    });
    _savedOverride = prof.profileOverride();
    _opened = prof;
    // The page opens at once with the profile; only the editor waits for the config.
    var disposed = false;
    ref.onDispose(() => disposed = true);
    final config = _config = _loadConfig(id);
    void show(AsyncValue<EditableConfig> config) {
      if (disposed) return;
      if (state case AsyncData(value: final ProfileDetailsState data)) {
        state = AsyncData(data.copyWith(config: config));
      }
    }

    config.then((config) => show(AsyncData(config)), onError: (Object e, StackTrace st) => show(AsyncError(e, st)));
    return ProfileDetailsState(
      loadingState: const AsyncData(null),
      profile: prof,
      config: const AsyncLoading(),
      isDetailsChanged: false,
    );
  }

  Future<EditableConfig> _loadConfig(String id) async {
    String content;
    // read before the core does, which writes the profile again without them
    final raw = (await _profilesRepo.getRawConfig(id).run()).getOrElse((_) => '');
    try {
      content = (await _profilesRepo.generateConfig(id).run()).match(
        (l) => throw Exception('Failed to generate config: $l'),
        (content) => content,
      );
    } catch (e, st) {
      loggy.error('Error generating config for profile $id', e, st);
      content = raw;
    }
    // decoding and encoding a large config takes long: off the UI thread
    final (config, fields) = await Isolate.run(() => (_editableConfig(content), deviceFieldsOf(raw)));
    if (fields.isNotEmpty && ref.mounted) {
      final t = await ref.read(translationsProvider.future);
      ref
          .read(inAppNotificationControllerProvider)
          .showInfoToast(t.pages.configEditor.deviceFields(fields: fields.join(', ')));
    }
    return config;
  }

  Future<T?> doAsync<T>(Future<T> Function() operation) async {
    if (state case AsyncData(value: final ProfileDetailsState data)) {
      state = AsyncData(data.copyWith(loadingState: const AsyncLoading()));
      final T? result = await operation();
      state = AsyncData(data.copyWith(loadingState: const AsyncData(null)));
      return result;
    }
    return null;
  }

  void setUserOverride(UserOverride userOverride) {
    if (state case AsyncData(value: final ProfileDetailsState data)) {
      state = AsyncData(
        data.copyWith(profile: data.profile.copyWith(userOverride: userOverride), isDetailsChanged: true),
      );
    }
  }

  void setContent(String configContent) {
    if (state case AsyncData(value: final ProfileDetailsState data)) {
      final isJson = data.config.value?.isJson ?? false;
      state = AsyncData(
        data.copyWith(config: AsyncData((text: configContent, isJson: isJson)), isDetailsChanged: true),
      );
    }
  }

  /// What the profile makes the core do (keep top, its filter), as last saved, to tell when a save
  /// changed it.
  String _savedOverride = '';

  /// The profile the page's edits started from: as it was opened, or as the page last saved it.
  ProfileEntity? _opened;

  /// The config as last saved, null until a save.
  String? _savedContent;

  /// Applies what a save changed of [profile] at once when it is the active one, its proxies ([content])
  /// or its keep top and filter: the core reads them each time it builds the config, which a save alone
  /// does not make it do.
  Future<void> _applySaved(ProfileEntity profile, String content) async {
    final override = profile.profileOverride();
    final before = _savedContent ?? (await _config).text;
    if (override == _savedOverride && content == before) return;
    _savedOverride = override;
    _savedContent = content;
    final active = await ref.read(activeProfileProvider.future);
    if (active?.id == profile.id) await ref.read(connectionNotifierProvider.notifier).reconnect(profile);
  }

  Future<bool> save() async {
    bool success = false;
    var content = '';
    if (state case AsyncData(:final value)) {
      if (value.loadingState case AsyncLoading()) return false;

      success =
          await doAsync<bool>(() async {
            final t = await ref.read(translationsProvider.future);
            // a rename saved before the config loaded waits for it, so the config is never lost
            final config = value.config.value ?? await _config;
            content = config.text;
            return (await _profilesRepo.offlineUpdate(value.profile, config.text, opened: _opened).run()).match(
              (l) async {
                await ref
                    .read(dialogNotifierProvider.notifier)
                    .showCustomAlertFromErr(
                      t.presentError(l, action: t.pages.profiles.msg.update.failureNamed(name: value.profile.name)),
                    );
                return false;
              },
              (r) {
                ref.read(inAppNotificationControllerProvider).showSuccessToast(t.pages.profiles.msg.update.success);
                return true;
              },
            );
          }) ??
          false;
      if (success) {
        _opened = value.profile;
        // with what was changed elsewhere while the page was open, which the page does not show
        final saved = (await _profilesRepo.getById(value.profile.id).run()).getOrElse((_) => null);
        await _applySaved(saved ?? value.profile, content);
      }
    }
    return success;
  }
}

/// The outbounds and endpoints of a generated config, the part the user edits; content that is
/// not such JSON as it is.
EditableConfig _editableConfig(String content) {
  try {
    final jsonObject = jsonDecode(content);
    final List<Map<String, dynamic>> outbounds = [];
    if (jsonObject is Map<String, dynamic> && jsonObject['outbounds'] is List) {
      for (final outbound in jsonObject['outbounds'] as List<dynamic>) {
        if (outbound is Map<String, dynamic> && isEditableOutbound(outbound)) outbounds.add(outbound);
      }
    }
    // ignore: avoid_dynamic_calls
    final endpoints = jsonObject['endpoints'] as List? ?? [];
    return (text: '{"outbounds": ${json.encode(outbounds)},"endpoints":${json.encode(endpoints)} }', isJson: true);
  } catch (_) {
    return (text: content, isJson: false);
  }
}
