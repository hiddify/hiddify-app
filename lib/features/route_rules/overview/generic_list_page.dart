import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:gap/gap.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/router/dialog/dialog_notifier.dart';
import 'package:hiddify/features/app_based_routing/data/desktop_app_data_providers.dart';
import 'package:hiddify/features/app_based_routing/model/desktop_app_catalog.dart';
import 'package:hiddify/features/app_based_routing/model/desktop_app_program.dart';
import 'package:hiddify/features/app_based_routing/overview/desktop_app_sheet.dart';
import 'package:hiddify/features/route_rules/notifier/generic_list_notifier.dart';
import 'package:hiddify/features/route_rules/notifier/rule_notifier.dart';
import 'package:hiddify/hiddifycore/generated/v2/config/route_rule.pb.dart';
import 'package:hiddify/utils/utils.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:text_scroll/text_scroll.dart';

class GenericListPage extends HookConsumerWidget {
  const GenericListPage({super.key, this.ruleListOrder, required this.ruleEnum});

  final int? ruleListOrder;
  final RuleEnum ruleEnum;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final provider = genericListNotifierProvider(ruleListOrder, ruleEnum);
    final list = ref.watch(provider);

    Future<void> addNewValue() async {
      final result = await ref
          .read(dialogNotifierProvider.notifier)
          .showSettingText(
            lable: t.pages.settings.routing.routeRule.genericList.addNew,
            validator: ruleEnum.validator(t),
          );
      if (result is String) ref.read(provider.notifier).add(result);
    }

    // on desktop a program's name or path can also come from the file picker, through a FAB menu
    final programs = PlatformUtils.isDesktop && (ruleEnum == RuleEnum.processName || ruleEnum == RuleEnum.processPath);
    final menuOpen = useState(false);
    Future<void> browse() async {
      final found = await pickDesktopPrograms(ref, DesktopProgramSource.browse, wholeApp: false);
      for (final program in found?.programs ?? const <DesktopAppProgram>[]) {
        ref
            .read(provider.notifier)
            .add(ruleEnum == RuleEnum.processName ? DesktopAppCatalog.fileName(program.value) : program.value);
      }
    }

    // App-based routing's rules come before this one: the first of them a program meets decides, and one that
    // sends it direct keeps it outside the VPN (Include's last rule meets every connection)
    final appRules = programs ? ref.watch(desktopAppRouteRulesProvider).value ?? const <Rule>[] : const <Rule>[];
    bool outsideVpn(String value) {
      for (final rule in appRules) {
        final values = ruleEnum == RuleEnum.processName ? rule.processNames : rule.processPaths;
        if (values.contains(value) || rule.portRanges.isNotEmpty) return rule.outbound == Outbound.direct;
      }
      return false;
    }

    final desktop = t.pages.settings.routing.appBasedRouting.desktop;
    final scheme = Theme.of(context).colorScheme;
    Widget menuItem(IconData icon, String label, Future<void> Function() onTap) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: scheme.primaryContainer,
        shape: const StadiumBorder(),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: () {
            menuOpen.value = false;
            onTap();
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, color: scheme.onPrimaryContainer),
                const Gap(12),
                Text(label, style: Theme.of(context).textTheme.titleMedium?.copyWith(color: scheme.onPrimaryContainer)),
              ],
            ),
          ),
        ),
      ),
    );
    final onAdd = programs ? () => menuOpen.value = true : addNewValue;

    return Scaffold(
      appBar: AppBar(
        title: Text(ruleEnum.present(t)),
        actions: [
          IconButton(
            onPressed: list.isEmpty
                ? null
                : () async {
                    final result = await ref
                        .read(dialogNotifierProvider.notifier)
                        .showConfirmation(
                          title: t.pages.settings.routing.routeRule.genericList.clearList,
                          message: t.pages.settings.routing.routeRule.genericList.clearListMsg,
                        );
                    if (result == true) ref.read(provider.notifier).reset();
                  },
            icon: const Icon(Icons.clear_all),
          ),
          const Gap(8),
        ],
      ),
      floatingActionButton: menuOpen.value
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                menuItem(Icons.folder_open_rounded, desktop.browse, browse),
                menuItem(Icons.keyboard_rounded, desktop.typeName, addNewValue),
                const Gap(4),
                FloatingActionButton(
                  onPressed: () => menuOpen.value = false,
                  shape: const CircleBorder(),
                  child: const Icon(Icons.close_rounded),
                ),
              ],
            )
          : list.isNotEmpty
          ? FloatingActionButton(onPressed: onAdd, child: const Icon(Icons.add_rounded))
          : FloatingActionButton.extended(
              onPressed: onAdd,
              label: Text(t.pages.settings.routing.routeRule.genericList.addNew),
              icon: const Icon(Icons.add_rounded),
            ),
      body: Stack(
        children: [
          ListView.builder(
            itemBuilder: (context, index) => GenericListTile(
              value: list[index],
              outsideVpn: programs && outsideVpn('${list[index]}'),
              onRemove: () => ref.read(provider.notifier).remove(index),
              onUpdate: () async {
                final result = await ref
                    .read(dialogNotifierProvider.notifier)
                    .showSettingText(
                      lable: t.pages.settings.routing.routeRule.genericList.update,
                      value: '${list[index]}',
                      validator: ruleEnum.validator(t),
                    );
                if (result is String) ref.read(provider.notifier).update(index, result);
              },
            ),
            itemCount: list.length,
          ),
          // the list dims while the menu is open, and a tap on it closes the menu
          if (menuOpen.value)
            Positioned.fill(
              child: GestureDetector(
                onTap: () => menuOpen.value = false,
                child: ColoredBox(color: scheme.scrim.withValues(alpha: .45)),
              ),
            ),
        ],
      ),
    );
  }
}

class GenericListTile extends ConsumerWidget {
  const GenericListTile({
    super.key,
    required this.value,
    required this.onRemove,
    required this.onUpdate,
    this.outsideVpn = false,
  });

  final dynamic value;

  /// App-based routing keeps this program outside the VPN, so the rule won't apply to it: marked as on Package name.
  final bool outsideVpn;
  final VoidCallback? onRemove;
  final VoidCallback? onUpdate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = TextScroll(
      '$value',
      mode: TextScrollMode.bouncing,
      velocity: const Velocity(pixelsPerSecond: Offset(30, 0)),
      pauseOnBounce: const Duration(seconds: 2),
      pauseBetween: const Duration(seconds: 2),
    );
    if (!outsideVpn) return ListTile(onTap: onUpdate, title: text, trailing: _remove);
    final theme = Theme.of(context);
    final appBasedRouting = ref.watch(translationsProvider).requireValue.pages.settings.routing.appBasedRouting;
    return ListTile(
      onTap: onUpdate,
      title: Row(
        children: [
          Flexible(child: text),
          const Gap(4),
          Tooltip(
            message: appBasedRouting.outsideVpn,
            child: Icon(Icons.remove_moderator_outlined, size: 16, color: theme.colorScheme.error),
          ),
        ],
      ),
      subtitle: Text(
        appBasedRouting.ruleWontApply,
        style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: _remove,
    );
  }

  Widget get _remove => IconButton(onPressed: onRemove, icon: const Icon(Icons.remove));
}
