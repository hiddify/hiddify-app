import 'package:go_router/go_router.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/preferences/actions_at_closing.dart';
import 'package:hiddify/core/widget/arrow_keys_move_focus.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class ActionsAtClosingDialog extends HookConsumerWidget {
  const ActionsAtClosingDialog({super.key, required this.selected});
  final ActionsAtClosing selected;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    return SimpleDialog(
      title: Text(t.pages.settings.general.actionAtClosing),
      children: [
        RadioGroup<ActionsAtClosing>(
          groupValue: selected,
          onChanged: context.pop,
          child: ArrowKeysMoveFocus(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: ActionsAtClosing.values
                  .map(
                    (e) =>
                        RadioListTile<ActionsAtClosing>(title: Text(e.present(t)), value: e, autofocus: e == selected),
                  )
                  .toList(),
            ),
          ),
        ),
      ],
    );
  }
}
