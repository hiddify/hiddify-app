import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// The switch of `psiphon-keep-server`: every Psiphon, the chain hop or the profile's own, waits
/// longer for the server of its last tunnel, so the exit IP stays the same after a reconnect.
class PsiphonKeepServerTile extends ConsumerWidget {
  const PsiphonKeepServerTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    return SwitchListTile.adaptive(
      title: Text(t.pages.settings.chain.psiphon.keepServer),
      subtitle: Text(t.pages.settings.chain.psiphon.keepServerMsg),
      secondary: const Icon(Icons.push_pin_rounded),
      value: ref.watch(ConfigOptions.psiphonKeepServer),
      onChanged: ref.read(ConfigOptions.psiphonKeepServer.notifier).update,
    );
  }
}
