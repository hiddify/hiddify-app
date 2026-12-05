import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/model/constants.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Asks for a password; pops it, or null when cancelled. [error] is shown under the field, for a
/// wrong password.
class PasswordDialog extends HookConsumerWidget {
  const PasswordDialog({super.key, required this.message, this.title, this.error});

  final String? title;
  final String message;
  final String? error;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final p = t.pages.profiles.protection;
    final controller = useTextEditingController();
    final revealed = useState(false);
    void submit() {
      if (controller.text.isEmpty) return;
      context.pop(controller.text);
    }

    return AlertDialog(
      title: title == null ? null : Text(title!),
      content: ConstrainedBox(
        constraints: AlertDialogConst.boxConstraints,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(message),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              autofocus: true,
              obscureText: !revealed.value,
              enableSuggestions: false,
              autocorrect: false,
              keyboardType: TextInputType.visiblePassword,
              onSubmitted: (_) => submit(),
              decoration: InputDecoration(
                labelText: p.password,
                errorText: error,
                suffixIcon: IconButton(
                  tooltip: revealed.value ? p.hidePassword : p.showPassword,
                  icon: Icon(revealed.value ? Icons.visibility_off_rounded : Icons.visibility_rounded),
                  onPressed: () => revealed.value = !revealed.value,
                ),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(child: Text(t.common.cancel), onPressed: () => context.pop()),
        TextButton(onPressed: submit, child: Text(t.common.ok)),
      ],
    );
  }
}
