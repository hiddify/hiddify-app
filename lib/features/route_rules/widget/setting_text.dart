import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/router/dialog/dialog_notifier.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class SettingText extends ConsumerWidget {
  const SettingText({
    super.key,
    required this.title,
    required this.value,
    required this.setValue,
    this.defaultValue,
    this.validator,
    this.hint,
  });

  final String title;
  final String value;
  final Function(String value) setValue;
  final String? defaultValue;
  final FormFieldValidator<String>? validator;

  /// Shown in place of "empty" while there is no value.
  final String? hint;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    return ListTile(
      title: Text(title),
      subtitle: Text(value.isEmpty ? hint ?? t.common.empty : value),
      onTap: () async {
        final result = await ref
            .read(dialogNotifierProvider.notifier)
            .showSettingText(lable: title, value: value, defaultValue: defaultValue, validator: validator);
        if (result is String) setValue(result);
      },
    );
  }
}
