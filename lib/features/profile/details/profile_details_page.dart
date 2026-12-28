import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/model/constants.dart';
import 'package:hiddify/core/model/failures.dart';
import 'package:hiddify/features/profile/config_editor/widgets/config_editor.dart';
import 'package:hiddify/features/profile/details/profile_chain_section.dart';
import 'package:hiddify/features/profile/details/profile_details_notifier.dart';
import 'package:hiddify/features/profile/details/profile_filter_section.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/profile/model/profile_protection.dart';
import 'package:hiddify/utils/utils.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class ProfileDetailsPage extends HookConsumerWidget with PresLogger {
  const ProfileDetailsPage({super.key, required this.id});

  final String id;

  String _genSliderText(Translations t, int sliderValue) {
    if (sliderValue == 0) {
      return t.common.auto;
    } else if (sliderValue < 24) {
      return t.common.interval.hour(n: sliderValue);
    }
    final day = t.common.interval.day(n: sliderValue ~/ 24);
    final hour = t.common.interval.hour(n: sliderValue % 24);
    return '$day $hour';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final t = ref.watch(translationsProvider).requireValue;
    final formKey = useMemoized(() => GlobalKey<FormState>());
    final provider = profileDetailsNotifierProvider(id);
    // the search in the editor is open: the details give their room to its results
    final searching = useState(false);
    // the lock as last read: a change to the profile (its name, a filter) reads it again, and the editor
    // stays meanwhile, with its undo, instead of a spinner taking its place
    final lastLock = useRef<ProfileLock?>(null);

    return ref
        .watch(profileDetailsNotifierProvider(id))
        .when(
          data: (data) {
            final isLoading = data.loadingState is AsyncLoading;
            // an encrypted config is run, never shown; an encrypted link is never shown
            final lock = ref.watch(profileLockProvider(data.profile)).value ?? lastLock.value;
            lastLock.value = lock;
            final userOverride = data.profile.userOverride ?? const UserOverride();
            final sliderFocusNode = useFocusNode(
              onKeyEvent: (node, event) {
                if (KeyboardConst.verticalArrows.contains(event.logicalKey) && event is KeyDownEvent) {
                  if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
                    node.previousFocus();
                  } else {
                    node.nextFocus();
                  }
                  return KeyEventResult.handled;
                }
                return KeyEventResult.ignored;
              },
            );
            return Scaffold(
              appBar: AppBar(
                title: Text(t.pages.profileDetails.title),
                actions: [
                  TextButton.icon(
                    onPressed: isLoading || !data.isDetailsChanged
                        ? null
                        : () async {
                            if (!formKey.currentState!.validate()) {
                              // the error is in the details, which an open search hides
                              searching.value = false;
                              return;
                            }
                            // save() shows its own success toast or error dialog; the page may be gone by
                            // the time it ends, so nothing here touches ref after the await
                            final success = await ref.read(provider.notifier).save();
                            if (success && context.mounted) context.pop();
                          },
                    icon: const Icon(Icons.check),
                    label: Text(t.common.save),
                  ),
                  const Gap(8),
                ],
              ),
              // The editor takes the room the details leave, so all of it is on screen: inside a page
              // that scrolled, the wheel over the editor scrolled only the editor and its end stayed
              // below the window. The details scroll on their own past half the height,
              // and hide while the editor searches: with a phone's keyboard open they left room for one
              // result. They stay in the tree, so the form keeps what was typed and Save can check it.
              body: LayoutBuilder(
                builder: (context, box) => Column(
                  children: [
                    Visibility(
                      visible: !searching.value,
                      maintainState: true,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(maxHeight: box.maxHeight / 2),
                        child: SingleChildScrollView(
                          child: Form(
                            key: formKey,
                            child: Column(
                              // the URL stood in the middle: a block narrower than the page starts at its edge
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                  child: CustomTextFormField(
                                    maxLines: 1,
                                    initialValue: userOverride.name ?? data.profile.name,
                                    validator: (value) =>
                                        (value?.isEmpty ?? true) ? t.pages.profileDetails.form.emptyName : null,
                                    onChanged: (value) => ref
                                        .read(profileDetailsNotifierProvider(id).notifier)
                                        .setUserOverride(userOverride.copyWith(name: value)),
                                    label: t.common.name,
                                    hint: t.pages.profileDetails.form.nameHint,
                                  ),
                                ),
                                if (data.profile case RemoteProfileEntity(:final url) when !isEncryptedLink(url))
                                  Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          t.common.url,
                                          style: theme.textTheme.labelMedium!.copyWith(
                                            color: theme.colorScheme.onSurface,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const Gap(4),
                                        SelectableText(
                                          url,
                                          // read left to right in every language, at the side its label is on
                                          textDirection: TextDirection.ltr,
                                          textAlign: Directionality.of(context) == TextDirection.rtl
                                              ? TextAlign.right
                                              : TextAlign.left,
                                          style: theme.textTheme.bodySmall!.copyWith(
                                            color: theme.colorScheme.onSurfaceVariant,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                if (lock?.content == ProfileProtection.fields)
                                  ListTile(
                                    leading: const Icon(Icons.lock_outline_rounded),
                                    subtitle: Text(t.pages.profiles.protection.fieldsMsg),
                                    dense: true,
                                  ),
                                const Divider(indent: 16, endIndent: 16),
                                // above the update settings, so it is in sight on a phone without a scroll
                                ProfileFilterSection(
                                  profile: data.profile,
                                  onChanged: ref.read(provider.notifier).setUserOverride,
                                ),
                                const Divider(indent: 16, endIndent: 16),
                                ProfileChainSection(
                                  profile: data.profile,
                                  onChanged: ref.read(provider.notifier).setUserOverride,
                                ),
                                const Divider(indent: 16, endIndent: 16),
                                if (data.profile case RemoteProfileEntity(:final options)) ...[
                                  SwitchListTile.adaptive(
                                    title: Text(
                                      t.pages.profileDetails.form.disableAutoUpdate,
                                      style: theme.textTheme.titleSmall!.copyWith(color: theme.colorScheme.onSurface),
                                    ),
                                    value: userOverride.isAutoUpdateDisable,
                                    onChanged: (value) => ref
                                        .read(profileDetailsNotifierProvider(id).notifier)
                                        .setUserOverride(userOverride.copyWith(isAutoUpdateDisable: value)),
                                  ),
                                  AnimatedSize(
                                    alignment: Alignment.topCenter,
                                    duration: const Duration(milliseconds: 300),
                                    curve: Curves.easeInOut,
                                    child: !userOverride.isAutoUpdateDisable
                                        ? Column(
                                            children: [
                                              const Divider(indent: 16, endIndent: 16),
                                              const Gap(12),
                                              Padding(
                                                padding: const EdgeInsets.symmetric(horizontal: 16),
                                                child: Row(
                                                  children: [
                                                    Expanded(
                                                      child: Text(
                                                        t.pages.profileDetails.form.autoUpdateInterval,
                                                        style: theme.textTheme.titleSmall!.copyWith(
                                                          color: theme.colorScheme.onSurface,
                                                        ),
                                                      ),
                                                    ),
                                                    Text(
                                                      _genSliderText(t, userOverride.updateInterval ?? 0),
                                                      style: theme.textTheme.labelSmall!.copyWith(
                                                        color: theme.colorScheme.onSurfaceVariant,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              const Gap(4),
                                              Padding(
                                                padding: const EdgeInsets.symmetric(horizontal: 10),
                                                child: Slider(
                                                  focusNode: sliderFocusNode,
                                                  value: _intervalSlider(userOverride, options).value,
                                                  // the subscription's own interval can be longer than
                                                  // the 96 hours offered (a week, 168): the slider is
                                                  // made long enough to show it, where a value past
                                                  // its end failed its assertion
                                                  max: _intervalSlider(userOverride, options).max,
                                                  divisions: _intervalSlider(userOverride, options).max.toInt(),
                                                  label: (userOverride.updateInterval ?? 0).toString(),
                                                  onChanged: (double value) => ref
                                                      .read(profileDetailsNotifierProvider(id).notifier)
                                                      .setUserOverride(
                                                        userOverride.copyWith(updateInterval: value.toInt()),
                                                      ),
                                                ),
                                              ),
                                            ],
                                          )
                                        : const SizedBox.shrink(),
                                  ),
                                  const Divider(indent: 16, endIndent: 16),
                                ],
                                if (PlatformUtils.isWindows || PlatformUtils.isLinux)
                                  ListTile(
                                    title: Text(t.pages.profileDetails.form.adminPreference),
                                    subtitle: Text(switch (userOverride.adminPreference) {
                                      UserAdminPreference.unset => t.pages.profileDetails.form.adminPreferenceAskEachTime,
                                      UserAdminPreference.preferAdmin =>
                                        t.pages.profileDetails.form.adminPreferencePreferAdmin,
                                      UserAdminPreference.preferNoAdmin =>
                                        t.pages.profileDetails.form.adminPreferencePreferNoAdmin,
                                    }),
                                    trailing: userOverride.adminPreference == UserAdminPreference.unset
                                        ? null
                                        : TextButton(
                                            onPressed: () => ref
                                                .read(profileDetailsNotifierProvider(id).notifier)
                                                .setUserOverride(
                                                  userOverride.copyWith(adminPreference: UserAdminPreference.unset),
                                                ),
                                            child: Text(t.pages.profileDetails.form.adminPreferenceReset),
                                          ),
                                    dense: true,
                                  ),
                                if (PlatformUtils.isWindows || PlatformUtils.isLinux) const Divider(indent: 16, endIndent: 16),
                                ListTile(
                                  title: Text(t.pages.profileDetails.lastUpdate),
                                  leading: const Icon(Icons.history_rounded),
                                  subtitle: Text(data.profile.lastUpdate.format()),
                                  dense: true,
                                ),
                                if (data.profile case RemoteProfileEntity(:final subInfo?)) ...[
                                  const Divider(indent: 16, endIndent: 16),
                                  Align(
                                    alignment: AlignmentDirectional.centerStart,
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text.rich(
                                            style: Theme.of(context).textTheme.bodySmall,
                                            TextSpan(
                                              children: [
                                                _buildSubProp(
                                                  Icons.vertical_align_top_rounded,
                                                  subInfo.upload.size(),
                                                  t.components.subscriptionInfo.upload,
                                                ),
                                                const TextSpan(text: "     "),
                                                _buildSubProp(
                                                  Icons.vertical_align_bottom_rounded,
                                                  subInfo.download.size(),
                                                  t.components.subscriptionInfo.download,
                                                ),
                                                const TextSpan(text: "     "),
                                                _buildSubProp(
                                                  Icons.swap_vert_rounded,
                                                  subInfo.total.size(),
                                                  t.components.subscriptionInfo.total,
                                                ),
                                              ],
                                            ),
                                          ),
                                          const Gap(12),
                                          Text.rich(
                                            style: Theme.of(context).textTheme.bodySmall,
                                            TextSpan(
                                              children: [
                                                _buildSubProp(
                                                  Icons.timer_off_outlined,
                                                  subInfo.hasNoExpiry
                                                      ? t.components.subscriptionInfo.remainingUnlimited
                                                      : subInfo.expire.format(),
                                                  t.components.subscriptionInfo.expireDate,
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                                const Divider(),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: switch (data.config) {
                        _ when lock == null => const Center(child: CircularProgressIndicator()),
                        _ when !lock.canEdit => Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.lock_rounded, size: 40),
                                const Gap(12),
                                Text(t.pages.profiles.protection.fullMsg, textAlign: TextAlign.center),
                              ],
                            ),
                          ),
                        ),
                        AsyncData(value: final config) =>
                          config.isJson
                              // the proxies as a list, each edited in a form built from the core's schema
                              ? ConfigEditor(
                                  json: config.text,
                                  canShare: lock.canShareConfig,
                                  searching: searching,
                                  userOverride: data.profile.userOverride,
                                  onChanged: (json) => ref.read(provider.notifier).setContent(json),
                                )
                              : TextFormField(
                                  initialValue: config.text,
                                  onChanged: (value) {
                                    ref.read(provider.notifier).setContent(value);
                                  },
                                  maxLines: null,
                                  expands: true,
                                  textAlignVertical: TextAlignVertical.top,
                                  decoration: const InputDecoration(
                                    border: InputBorder.none,
                                    contentPadding: EdgeInsets.only(left: 5, top: 8, bottom: 8),
                                  ),
                                ),
                        AsyncError(:final error) => Center(child: Text(t.presentShortError(error))),
                        // only the editor waits for a large config; the details above can be edited
                        _ => const Center(child: CircularProgressIndicator()),
                      },
                    ),
                  ],
                ),
              ),
            );
          },
          error: (error, stackTrace) => Scaffold(
            appBar: AppBar(title: Text(t.pages.profileDetails.title)),
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_rounded),
                  Text(t.presentShortError(error)),
                  Text(error.toString()),
                ],
              ),
            ),
          ),
          loading: () => Scaffold(
            appBar: AppBar(title: Text(t.pages.profileDetails.title)),
            body: const Center(child: CircularProgressIndicator()),
          ),
        );
  }

  InlineSpan _buildSubProp(IconData icon, String text, String semanticLabel) {
    return TextSpan(
      children: [
        WidgetSpan(child: Icon(icon, size: 16, semanticLabel: semanticLabel)),
        const TextSpan(text: " "),
        TextSpan(text: text),
      ],
    );
  }
}

/// The update interval slider's value and end, in hours: 96, or longer when the interval is.
({double value, double max}) _intervalSlider(UserOverride userOverride, ProfileOptions? options) {
  final value = (userOverride.updateInterval ?? options?.updateInterval.inHours ?? 0).toDouble();
  return (value: value, max: value > 96 ? value : 96);
}
