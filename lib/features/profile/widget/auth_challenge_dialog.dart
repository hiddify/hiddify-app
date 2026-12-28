import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/model/constants.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Shows the form a VPN server waits with during the login ([challenge]): a one-time code, a group, or
/// only its message. Pops the answers by the key of their field, or null when cancelled.
/// Once [withdrawn] completes, the login that waited is gone, and it closes as if cancelled.
class AuthChallengeDialog extends HookConsumerWidget {
  const AuthChallengeDialog({
    super.key,
    required this.title,
    required this.name,
    required this.challenge,
    this.withdrawn,
  });

  final String title;
  final String name;
  final AuthChallenge challenge;
  final Future<void>? withdrawn;

  static bool _isSelect(AuthField field) => field.kind == 'select';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final theme = Theme.of(context);
    final values = useRef({for (final field in challenge.fields) field.key: field.value});
    final typed = challenge.fields.where((field) => !_isSelect(field)).toList();
    // the first empty one is what the user has to type: the user name may be filled in already
    final first = typed.where((field) => field.value.isEmpty).firstOrNull;
    useEffect(() {
      withdrawn?.then((_) {
        if (!context.mounted) return;
        // this route, not the top one: the choices of a field may be open over it
        final route = ModalRoute.of(context);
        if (route != null && route.isActive) Navigator.of(context).removeRoute(route);
      });
      return null;
    }, const []);
    // a field may be left empty: some servers send the code after an empty answer, or have fields that
    // not every user has. The server says so when it wants more
    void submit() => Navigator.of(context).pop<Map<String, String>>(values.value);

    return AlertDialog(
      title: Text(title),
      content: ConstrainedBox(
        constraints: AlertDialogConst.boxConstraints,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(t.pages.profiles.credentials.challengeMsg(name: name)),
              if (challenge.message.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(challenge.message, style: theme.textTheme.titleSmall),
              ],
              if (challenge.error.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(challenge.error, style: TextStyle(color: theme.colorScheme.error)),
              ],
              for (final field in challenge.fields) ...[
                const SizedBox(height: 12),
                if (_isSelect(field))
                  _Choice(field: field, onChanged: (value) => values.value[field.key] = value)
                else
                  _Answer(
                    field: field,
                    autofocus: field == first,
                    last: field == typed.last,
                    onChanged: (value) => values.value[field.key] = value,
                    onSubmitted: submit,
                  ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(child: Text(t.common.cancel), onPressed: () => Navigator.of(context).pop()),
        TextButton(onPressed: submit, child: Text(t.common.kContinue)),
      ],
    );
  }
}

/// The server's label of [field], without the colon it ends with; null when it has none.
String? _labelOf(AuthField field) {
  final label = field.label.trim().replaceFirst(RegExp(r'\s*:$'), '');
  return label.isEmpty ? null : label;
}

class _Choice extends StatelessWidget {
  const _Choice({required this.field, required this.onChanged});

  final AuthField field;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      initialValue: field.options.any((option) => option.value == field.value) ? field.value : null,
      isExpanded: true,
      decoration: InputDecoration(labelText: _labelOf(field) ?? field.name),
      items: [
        for (final option in field.options)
          DropdownMenuItem(
            value: option.value,
            child: Text(option.label.isEmpty ? option.value : option.label, overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: (value) {
        if (value != null) onChanged(value);
      },
    );
  }
}

class _Answer extends HookConsumerWidget {
  const _Answer({
    required this.field,
    required this.autofocus,
    required this.last,
    required this.onChanged,
    required this.onSubmitted,
  });

  final AuthField field;
  final bool autofocus;
  final bool last;
  final ValueChanged<String> onChanged;
  final VoidCallback onSubmitted;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final p = t.pages.profiles.protection;
    final controller = useTextEditingController(text: field.value);
    final secret = field.kind == 'password';
    final revealed = useState(false);
    return TextField(
      controller: controller,
      autofocus: autofocus,
      obscureText: secret && !revealed.value,
      enableSuggestions: false,
      autocorrect: false,
      autofillHints: secret ? const [AutofillHints.oneTimeCode] : null,
      keyboardType: secret ? TextInputType.visiblePassword : TextInputType.text,
      textInputAction: last ? TextInputAction.done : TextInputAction.next,
      onChanged: onChanged,
      onSubmitted: last ? (_) => onSubmitted() : null,
      decoration: InputDecoration(
        labelText: _labelOf(field) ?? t.pages.profiles.credentials.challengeAnswer,
        suffixIcon: secret
            ? IconButton(
                tooltip: revealed.value ? p.hidePassword : p.showPassword,
                icon: Icon(revealed.value ? Icons.visibility_off_rounded : Icons.visibility_rounded),
                onPressed: () => revealed.value = !revealed.value,
              )
            : null,
      ),
    );
  }
}
