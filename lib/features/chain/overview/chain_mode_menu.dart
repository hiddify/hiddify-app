import 'package:go_router/go_router.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/widget/adaptive_menu.dart';
import 'package:hiddify/features/chain/model/chain_enum.dart';
import 'package:hiddify/features/chain/notifier/active_chain.dart';
import 'package:hiddify/features/chain/notifier/chain_switch.dart';
import 'package:hiddify/features/chain/overview/chain_mode_icon.dart';
import 'package:hiddify/singbox/model/singbox_config_enum.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class ChainModeMenu extends HookConsumerWidget {
  const ChainModeMenu(this.builder, {super.key, this.child, required this.type, required this.showConfiguration});

  final ChainType type;
  final bool showConfiguration;
  final AdaptiveMenuBuilder builder;
  final Widget? child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    // the current choice carries a check, so the menu also says what is set
    final chain = ref.watch(activeChainProvider);
    final on = type.isEnable(chain.status);
    final current = chain.modeOf(type);
    const check = Icon(Icons.check_rounded, size: 16);

    final menuItems = [
      AdaptiveMenuItem(
        leadingIcon: const Icon(Icons.block, size: 16),
        title: t.common.disable,
        trailingIcon: on ? null : check,
        onTap: () async {
          if (type.isEnable(ref.read(activeChainProvider).status)) {
            await ref.read(chainSwitchProvider).set(ChainStatus.off);
          }
        },
      ),
      ...ChainMode.selectable.map((e) {
        return AdaptiveMenuItem(
          leadingIcon: ChainModeIcon(mode: e),
          title: e.present(t),
          trailingIcon: on && current == e ? check : null,
          divider: e == ChainMode.selectable.last && showConfiguration,
          // the provider's terms are asked for as the mode is chosen, not later at connect
          onTap: () => turnOnChain(ref, type, e),
        );
      }),
      if (showConfiguration)
        AdaptiveMenuItem(
          title: t.common.configuration,
          trailingIcon: const Icon(Icons.arrow_right, size: 16),
          onTap: () {
            context.pop();
            context.goNamed('chainOptions');
          },
        ),
    ];

    return AdaptiveMenu(builder: builder, items: menuItems, child: child);
  }
}
