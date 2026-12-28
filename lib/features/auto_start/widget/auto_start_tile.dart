import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/features/auto_start/notifier/auto_start_notifier.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// The "Start at login" switch of the desktop app: on the General page, and on the Inbound page in
/// router mode, where a device that serves a network has to come back by itself.
class AutoStartTile extends ConsumerWidget {
  const AutoStartTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = ref.watch(translationsProvider).requireValue.pages.settings.general;
    final enabled = ref.watch(autoStartNotifierProvider).value;
    final notifier = ref.read(autoStartNotifierProvider.notifier);
    return SwitchListTile.adaptive(
      title: Text(text.autoStart),
      subtitle: Text(text.autoStartMsg),
      secondary: const Icon(Icons.auto_mode_rounded),
      value: enabled ?? false,
      onChanged: enabled == null ? null : (value) => value ? notifier.enable() : notifier.disable(),
    );
  }
}
