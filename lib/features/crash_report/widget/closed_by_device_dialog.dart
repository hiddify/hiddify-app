import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/preferences/general_preferences.dart';
import 'package:hiddify/features/settings/notifier/battery_optimization/battery_optimizations_notifier.dart';
import 'package:hiddify/utils/custom_loggers.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

final _log = appLogger('ClosedByDevice');

const _platform = MethodChannel('com.hiddify.app/platform');

/// Shown on Android when the device itself closed Hiddify, and the VPN with it: swiped away from
/// recent apps on some phones, to save battery, or for memory. The app cannot prevent it, so this
/// says what the user can do. [onReport] opens the report for who wants to send one anyway.
class ClosedByDeviceDialog extends HookConsumerWidget {
  const ClosedByDeviceDialog({super.key, required this.onReport});

  final VoidCallback onReport;

  Future<void> _openAppSettings() async {
    try {
      await _platform.invokeMethod<bool>('open_app_settings');
    } on PlatformException catch (e) {
      _log.warning("opening Android's settings of the app failed", e);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final s = t.dialogs.crashReport.closedByDeviceSteps;
    final theme = Theme.of(context);
    // the button is offered only once it is known that the optimization is on
    final optimized = ref.watch(batteryOptimizationNotifierProvider).value == false;
    // it can be turned off on the settings page too
    useOnAppLifecycleStateChange((_, state) {
      if (state == AppLifecycleState.resumed) ref.invalidate(batteryOptimizationNotifierProvider);
    });
    return AlertDialog(
      icon: const Icon(Icons.power_off_outlined),
      title: Text(t.dialogs.crashReport.closedByDeviceTitle, textAlign: TextAlign.center),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                s.msg,
                style: theme.textTheme.bodyLarge?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
              const SizedBox(height: 18),
              _Step(icon: Icons.swipe_up_outlined, title: s.recents, msg: s.recentsMsg),
              _Step(
                icon: Icons.battery_saver_rounded,
                title: s.battery,
                msg: s.batteryMsg,
                button: optimized ? s.batteryButton : null,
                onPressed: () => unawaited(ref.read(batteryOptimizationNotifierProvider.notifier).requestToIgnore()),
              ),
              _Step(
                icon: Icons.restart_alt_rounded,
                title: s.autostart,
                msg: s.autostartMsg,
                button: s.appSettings,
                onPressed: () => unawaited(_openAppSettings()),
              ),
              TextButton(onPressed: onReport, child: Text(s.sendReport)),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () {
            unawaited(ref.read(Preferences.hideClosedByDevice.notifier).update(true));
            context.pop();
          },
          child: Text(s.dontShowAgain),
        ),
        FilledButton(onPressed: () => context.pop(), child: Text(t.dialogs.crashReport.trace.gotIt)),
      ],
    );
  }
}

/// One thing the user can do, with the button that takes them there, if there is one.
class _Step extends StatelessWidget {
  const _Step({required this.icon, required this.title, required this.msg, this.button, this.onPressed});

  final IconData icon;
  final String title;
  final String msg;
  final String? button;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: colors.primaryContainer,
            child: Icon(icon, size: 20, color: colors.onPrimaryContainer),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.titleSmall),
                Text(msg, style: theme.textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant)),
                if (button case final label?)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: FilledButton.tonal(onPressed: onPressed, child: Text(label)),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
