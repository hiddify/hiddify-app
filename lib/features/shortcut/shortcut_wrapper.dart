import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:hiddify/core/router/bottom_sheets/bottom_sheets_notifier.dart';
import 'package:hiddify/core/router/go_router/go_router_notifier.dart';
import 'package:hiddify/core/widget/arrow_keys_leave_text_field.dart';
import 'package:hiddify/features/window/notifier/window_notifier.dart';
import 'package:hiddify/utils/platform_utils.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class ShortcutWrapper extends HookConsumerWidget {
  const ShortcutWrapper(this.child, {super.key});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Shortcuts(
      shortcuts: {
        // Android TV D-pad select support
        LogicalKeySet(LogicalKeyboardKey.select): const ActivateIntent(),
        if (!kIsWeb) ...{
          if (PlatformUtils.isLinux) ...{
            // quit app using Control+Q on Linux
            const SingleActivator(LogicalKeyboardKey.keyQ, control: true): QuitAppIntent(),
          },
          if (PlatformUtils.isMacOS) ...{
            // close window using Command+W on macOS
            const SingleActivator(LogicalKeyboardKey.keyW, meta: true): CloseWindowIntent(),

            // open settings using Command+, on macOS
            const SingleActivator(LogicalKeyboardKey.comma, meta: true): OpenSettingsIntent(),
          },
        },
        // try adding profile using Command+V and Control+V
        const SingleActivator(LogicalKeyboardKey.keyV, meta: true): PasteIntent(),
        const SingleActivator(LogicalKeyboardKey.keyV, control: true): PasteIntent(),
      },
      child: Actions(
        actions: {
          CloseWindowIntent: CallbackAction(
            onInvoke: (_) async {
              await ref.read(windowNotifierProvider.notifier).hide();
              return null;
            },
          ),
          QuitAppIntent: CallbackAction(
            onInvoke: (_) async {
              await ref.read(windowNotifierProvider.notifier).exit();
              return null;
            },
          ),
          OpenSettingsIntent: CallbackAction(
            onInvoke: (_) {
              if (rootNavKey.currentContext != null) {
                // const SettingsRoute().go(rootNavigatorKey.currentContext!);
              }
              return null;
            },
          ),
          PasteIntent: CallbackAction(
            onInvoke: (_) async {
              // the sheet reads the clipboard as its clipboard button does: the text, else on desktop the
              // image of a QR code
              if (rootNavKey.currentContext != null) {
                unawaited(ref.read(bottomSheetsNotifierProvider.notifier).showAddProfile(paste: true));
              }
              return null;
            },
          ),
        },
        // a TV remote's arrows leave a text field once the caret cannot move, as in an Android EditText
        child: ArrowKeysLeaveTextField(enabled: !kIsWeb && PlatformUtils.isAndroid, child: child),
      ),
    );
  }
}

class CloseWindowIntent extends Intent {}

class QuitAppIntent extends Intent {}

class OpenSettingsIntent extends Intent {}

class PasteIntent extends Intent {}
