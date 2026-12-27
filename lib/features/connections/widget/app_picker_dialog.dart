import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:gap/gap.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/features/app_based_routing/data/installed_apps_list.dart';
import 'package:hiddify/features/app_based_routing/model/app_package_info.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Picks one app for the route test, with a search: pops with its package name on Android, else with the
/// name of its program. Apps that App-based routing keeps out of the VPN carry a mark: the rules never see
/// them, whatever the test says.
class AppPickerDialog extends HookConsumerWidget {
  const AppPickerDialog({super.key, required this.load});

  final Future<List<AppPackageInfo>> Function() load;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final localizations = MaterialLocalizations.of(context);
    final theme = Theme.of(context);
    final outsideVpn = ref.watch(appOutsideVpnProvider);
    final search = useState('');
    final apps = useFuture(useMemoized(load));
    final query = search.value.trim().toLowerCase();
    final shown = apps.data
        ?.where((app) => app.name.toLowerCase().contains(query) || app.packageName.toLowerCase().contains(query))
        .toList();

    return AlertDialog(
      title: Text(t.pages.connections.routeTest.chooseApp),
      contentPadding: const EdgeInsets.only(top: 16),
      content: SizedBox(
        width: 420,
        height: 480,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: TextField(
                autocorrect: false,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search_rounded),
                  hintText: localizations.searchFieldLabel,
                  isDense: true,
                  border: const OutlineInputBorder(),
                ),
                onChanged: (value) => search.value = value,
              ),
            ),
            const Gap(8),
            Expanded(
              child: apps.hasError
                  ? Center(child: Text(apps.error.toString(), textAlign: TextAlign.center))
                  : shown == null
                  ? const Center(child: CircularProgressIndicator())
                  : Material(
                      type: MaterialType.transparency,
                      child: ListView.builder(
                        itemCount: shown.length,
                        itemBuilder: (context, index) {
                          final app = shown[index];
                          final icon = app.icon;
                          return ListTile(
                            contentPadding: const EdgeInsets.symmetric(horizontal: 24),
                            leading: icon == null
                                ? const SizedBox.square(dimension: 40, child: Icon(Icons.apps_rounded))
                                : Image.memory(icon, width: 40, height: 40, cacheWidth: 80, cacheHeight: 80),
                            title: Text(app.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                            subtitle: app.name == app.packageName
                                ? null
                                : Text(app.packageName, maxLines: 1, overflow: TextOverflow.ellipsis),
                            trailing: outsideVpn(app.packageName)
                                ? Tooltip(
                                    message: t.pages.settings.routing.appBasedRouting.outsideVpn,
                                    child: Icon(
                                      Icons.remove_moderator_outlined,
                                      size: 16,
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  )
                                : null,
                            onTap: () => Navigator.of(context).pop(app.packageName),
                          );
                        },
                      ),
                    ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(localizations.cancelButtonLabel)),
      ],
    );
  }
}
