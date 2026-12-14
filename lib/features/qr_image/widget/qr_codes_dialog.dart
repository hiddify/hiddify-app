import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/model/constants.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// The QR codes read from one picked area of the screen, when there is more than one: the user picks
/// which to add. Pops the picked codes, or null on cancel.
class ScreenQrCodesDialog extends HookConsumerWidget {
  const ScreenQrCodesDialog({super.key, required this.codes});
  final List<String> codes;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final texts = t.pages.profiles.fromScreen;
    final theme = Theme.of(context);
    final picked = useState(<int>{for (var i = 0; i < codes.length; i++) i});
    return AlertDialog(
      title: Text(texts.found(n: codes.length)),
      // long links can be taller than the window
      scrollable: true,
      contentPadding: const EdgeInsets.only(top: 8, bottom: 8),
      content: ConstrainedBox(
        constraints: AlertDialogConst.boxConstraints,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (i, code) in codes.indexed)
              CheckboxListTile(
                value: picked.value.contains(i),
                onChanged: (on) => picked.value = on! ? {...picked.value, i} : ({...picked.value}..remove(i)),
                contentPadding: const EdgeInsetsDirectional.only(start: 12, end: 24),
                controlAffinity: ListTileControlAffinity.leading,
                // two lines show enough of a link to tell it from the others
                titleAlignment: ListTileTitleAlignment.top,
                // a link reads left to right in every language, in monospace as elsewhere in the app:
                // the Persian font would draw its digits as Persian ones
                title: Text(
                  code,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textDirection: TextDirection.ltr,
                  style: theme.textTheme.bodyMedium?.copyWith(fontFamily: 'monospace'),
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => context.pop(), child: Text(t.common.cancel)),
        TextButton(
          onPressed: picked.value.isEmpty
              ? null
              : () => context.pop([
                  for (final (i, code) in codes.indexed)
                    if (picked.value.contains(i)) code,
                ]),
          // says what it adds: the count follows the checkboxes
          child: Text(texts.add(n: picked.value.length)),
        ),
      ],
    );
  }
}
