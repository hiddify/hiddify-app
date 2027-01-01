import 'package:go_router/go_router.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// The advanced menu of the settings: the internal panel, and tools that analyse the user's network.
class AdvancedPage extends ConsumerWidget {
  const AdvancedPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    return Scaffold(
      appBar: AppBar(title: Text(t.pages.settings.advanced.title)),
      body: ListView(
        children: [
          ListTile(
            leading: const Icon(Icons.wifi_tethering_rounded),
            title: Text(t.pages.settings.panel.title),
            subtitle: Text(t.pages.settings.panel.off),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => context.goNamed('panel'),
          ),
          ListTile(
            leading: const Icon(Icons.troubleshoot_rounded),
            title: Text(t.pages.filternet.title),
            subtitle: Text(t.pages.filternet.entrySubtitle),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => context.goNamed('filternet'),
          ),
        ],
      ),
    );
  }
}
