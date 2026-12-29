import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// [at] as a short date and time, in the device's language and its 12- or 24-hour clock.
String shortDateTime(BuildContext context, DateTime at) {
  final local = MaterialLocalizations.of(context);
  // 14:05 on a device set to the 24-hour clock, which formatTimeOfDay alone does not follow
  final time = local.formatTimeOfDay(
    TimeOfDay.fromDateTime(at),
    alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
  );
  return '${local.formatShortDate(at)} $time';
}

/// What the core's automatic transfer check told of a proxy, and when: "Passed in 1.2 s · 29 Dec 14:05".
String transferCheckText(BuildContext context, Translations t, TransferCheck check) {
  final strings = t.pages.proxies.speedCheck;
  final result = check.passed ? strings.passed(seconds: (check.timeMs / 1000).toStringAsFixed(1)) : strings.failed;
  return '$result · ${shortDateTime(context, DateTime.fromMillisecondsSinceEpoch(check.at.toInt()))}';
}

/// The mark of a proxy whose speed was checked automatically (OutboundInfo.transfer_check), green
/// when it passed and red when not (hiddify-app #3157). The core checks only the fastest few, so
/// most proxies have none.
class TransferCheckBadge extends ConsumerWidget {
  const TransferCheckBadge(this.check, {super.key, this.faded = false});

  final TransferCheck check;
  final bool faded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final theme = Theme.of(context);
    final color = !check.passed
        ? theme.colorScheme.error
        : (theme.brightness == Brightness.dark ? Colors.lightGreen : Colors.green.shade700);
    return Tooltip(
      message: '${t.pages.proxies.speedCheck.title} · ${transferCheckText(context, t, check)}',
      // the tooltip is also what a screen reader says
      child: Padding(
        padding: const EdgeInsetsDirectional.only(end: 6, top: 2, bottom: 2),
        child: Icon(Icons.speed_rounded, size: 14, color: color.withValues(alpha: faded ? .4 : 1)),
      ),
    );
  }
}
