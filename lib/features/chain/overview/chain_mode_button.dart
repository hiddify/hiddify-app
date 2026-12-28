import 'package:gap/gap.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/features/chain/model/chain_enum.dart';
import 'package:hiddify/features/chain/notifier/active_chain.dart';
import 'package:hiddify/features/chain/overview/chain_mode_icon.dart';
import 'package:hiddify/features/chain/overview/chain_mode_menu.dart';
import 'package:hiddify/features/common/custom_text_scroll.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class ChainModeButton extends HookConsumerWidget {
  const ChainModeButton({super.key, required this.type, required this.showConfiguration});

  const ChainModeButton.extraSecurity({super.key, this.showConfiguration = false}) : type = ChainType.extraSecurity;

  const ChainModeButton.unblocker({super.key, this.showConfiguration = false}) : type = ChainType.unblocker;

  final ChainType type;
  final bool showConfiguration;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final theme = Theme.of(context);
    final chain = ref.watch(activeChainProvider);
    final isDisable = type.isDisable(chain.status);
    final mode = chain.modeOf(type);
    final bColor = isDisable ? theme.colorScheme.secondaryContainer : theme.colorScheme.primaryContainer;
    final fColor = isDisable ? theme.colorScheme.onSecondaryContainer : theme.colorScheme.onPrimaryContainer;
    return ChainModeMenu(
      (context, toggleVisibility, child) => Material(
        color: bColor,
        borderRadius: BorderRadius.circular(100),
        child: InkWell(
          onTap: toggleVisibility,
          borderRadius: BorderRadius.circular(100),
          child: Container(
            height: 32,
            padding: const EdgeInsetsDirectional.only(start: 12, end: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 4),
                  child: isDisable ? const SizedBox() : ChainModeIcon(mode: mode),
                ),
                Flexible(
                  child: CustomTextScroll(
                    isDisable ? t.common.disable : mode.present(t),
                    style: theme.textTheme.labelMedium?.copyWith(color: fColor),
                  ),
                ),
                const Gap(4),
                Icon(Icons.arrow_drop_down_rounded, size: 16, color: fColor),
              ],
            ),
          ),
        ),
      ),
      type: type,
      showConfiguration: showConfiguration,
    );
  }
}
