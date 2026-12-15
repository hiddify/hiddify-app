import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:gap/gap.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/model/constants.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/features/settings/model/tun_excluded_range.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// The ranges the VPN leaves out (ConfigOptions.tunExcludeRanges): the row says how many are on and
/// opens the list, where each is turned on or off, removed, or a new one added. Greyed while the
/// kill switch is on, which keeps everything in the tunnel.
class TunExcludedRangesTile extends ConsumerWidget {
  const TunExcludedRangesTile({super.key, required this.killSwitch});

  final bool killSwitch;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final text = t.pages.settings.inbound.excludedRanges;
    final on = TunExcludedRange.enabledOf(ref.watch(ConfigOptions.tunExcludeRanges));
    return ListTile(
      enabled: !killSwitch,
      leading: const Icon(Icons.call_split_rounded),
      title: Text(text.title),
      subtitle: Text(
        killSwitch
            ? text.offByKillSwitch
            : on.isEmpty
            ? text.none
            : on.join(', '),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: () => showDialog<void>(context: context, builder: (_) => const TunExcludedRangesDialog()),
    );
  }
}

/// The list of excluded ranges, saved as it changes.
class TunExcludedRangesDialog extends HookConsumerWidget {
  const TunExcludedRangesDialog({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final text = t.pages.settings.inbound.excludedRanges;
    final theme = Theme.of(context);
    final stored = ref.watch(ConfigOptions.tunExcludeRanges);
    final ranges = [for (final entry in stored) ?TunExcludedRange.parse(entry)];
    final controller = useTextEditingController();
    final input = useValueListenable(controller).text.trim();
    final valid = TunExcludedRange.isRange(input) && !ranges.any((r) => r.range == input);

    Future<void> save(List<TunExcludedRange> value) =>
        ref.read(ConfigOptions.tunExcludeRanges.notifier).update([for (final r in value) r.stored]);

    Future<void> add() async {
      if (!valid) return;
      await save([...ranges, TunExcludedRange(input)]);
      controller.clear();
    }

    return AlertDialog(
      title: Text(text.title),
      content: ConstrainedBox(
        constraints: AlertDialogConst.boxConstraints,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(text.hint, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
            const Gap(8),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final (i, range) in ranges.indexed)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Directionality(textDirection: TextDirection.ltr, child: Text(range.range)),
                      subtitle: TunExcludedRange.tailscale.contains(range.range) ? Text(text.tailscale) : null,
                      leading: Switch.adaptive(
                        value: range.enabled,
                        onChanged: (value) => save([...ranges]..[i] = range.copyWith(enabled: value)),
                      ),
                      trailing: IconButton(
                        tooltip: t.common.delete,
                        icon: const Icon(Icons.delete_outline_rounded),
                        onPressed: () => save([...ranges]..removeAt(i)),
                      ),
                    ),
                ],
              ),
            ),
            const Gap(8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: controller,
                    autocorrect: false,
                    keyboardType: TextInputType.url,
                    textInputAction: TextInputAction.done,
                    decoration: InputDecoration(
                      hintText: text.addHint,
                      isDense: true,
                      border: const OutlineInputBorder(),
                      errorText: input.isNotEmpty && !TunExcludedRange.isRange(input) ? text.invalid : null,
                    ),
                    onSubmitted: (_) => add(),
                  ),
                ),
                const Gap(8),
                IconButton.filledTonal(
                  tooltip: t.common.add,
                  onPressed: valid ? add : null,
                  icon: const Icon(Icons.add_rounded),
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(t.common.close))],
    );
  }
}
