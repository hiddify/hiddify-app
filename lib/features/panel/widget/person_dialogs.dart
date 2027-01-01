import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:gap/gap.dart';
import 'package:grpc/grpc.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/features/panel/notifier/panel_notifier.dart';
import 'package:hiddify/singbox/model/singbox_config_option.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// What the core said about a refused change, without its own "panel: " mark.
String panelErrorText(Object error) =>
    (error is GrpcError ? error.message ?? error.codeName : error.toString()).replaceFirst('panel: ', '');

/// A person's initial, on a colour of the theme their name picks.
class PersonAvatar extends StatelessWidget {
  const PersonAvatar({super.key, required this.name, this.radius = 20});

  final String name;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final (background, foreground) = [
      (colors.primaryContainer, colors.onPrimaryContainer),
      (colors.tertiaryContainer, colors.onTertiaryContainer),
      (colors.secondaryContainer, colors.onSecondaryContainer),
    ][name.runes.fold(0, (hash, rune) => (hash * 5 + rune) % 3)];
    return ExcludeSemantics(
      child: CircleAvatar(
        radius: radius,
        backgroundColor: background,
        foregroundColor: foreground,
        child: Text(
          name.isEmpty ? '?' : name.characters.first.toUpperCase(),
          style: TextStyle(fontSize: radius * 0.9, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}

/// A strong password that is easy to read out: no letters that look alike.
String randomPersonPassword() {
  const letters = 'abcdefghijkmnpqrstuvwxyzABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  final random = Random.secure();
  return List.generate(16, (_) => letters[random.nextInt(letters.length)]).join();
}

/// Adds a person, by name alone (the password is made for them), or changes [user]. Pops the saved one.
class PersonDialog extends HookConsumerWidget {
  const PersonDialog({super.key, this.user});

  final SingboxPanelUser? user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final text = t.pages.settings.panel;
    final name = useTextEditingController(text: user?.name ?? '');
    final password = useTextEditingController(text: user?.password ?? useMemoized(randomPersonPassword));
    final error = useState<String?>(null);
    final saving = useState(false);
    useListenable(name);

    Future<void> save() async {
      if (saving.value || name.text.trim().isEmpty) return;
      saving.value = true;
      try {
        final saved = await ref
            .read(panelUsersNotifierProvider.notifier)
            .save(id: user?.id ?? '', name: name.text.trim(), password: password.text);
        if (context.mounted) Navigator.of(context).pop(saved);
      } catch (e) {
        if (!context.mounted) return;
        saving.value = false;
        error.value = panelErrorText(e);
      }
    }

    return AlertDialog(
      icon: user == null ? const Icon(Icons.person_add_rounded) : PersonAvatar(name: user!.name),
      title: Text(user == null ? text.addPerson : text.editPerson),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: name,
                autofocus: user == null,
                maxLength: 32,
                textInputAction: TextInputAction.done,
                inputFormatters: [FilteringTextInputFormatter.deny(RegExp(r'[\s:@/]'))],
                decoration: InputDecoration(
                  labelText: text.name,
                  border: const OutlineInputBorder(),
                  counterText: '',
                  errorText: error.value,
                  errorMaxLines: 4,
                ),
                onSubmitted: (_) => save(),
              ),
              if (user == null) ...[
                const Gap(12),
                Row(
                  children: [
                    Icon(Icons.auto_awesome_rounded, size: 16, color: Theme.of(context).colorScheme.primary),
                    const Gap(8),
                    Expanded(child: Text(text.passwordMade, style: Theme.of(context).textTheme.bodySmall)),
                  ],
                ),
              ] else ...[
                const Gap(16),
                TextField(
                  controller: password,
                  decoration: InputDecoration(
                    labelText: text.password,
                    helperText: text.passwordHint,
                    helperMaxLines: 2,
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      tooltip: text.newPassword,
                      onPressed: () => password.text = randomPersonPassword(),
                      icon: const Icon(Icons.casino_outlined),
                    ),
                  ),
                  onSubmitted: (_) => save(),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(t.common.cancel)),
        FilledButton(
          onPressed: name.text.trim().isEmpty || saving.value ? null : save,
          child: Text(user == null ? text.add : t.common.save),
        ),
      ],
    );
  }
}

/// Asks where people on the internet reach this device. Pops the address or name, without a scheme or port.
class InternetAddressDialog extends HookConsumerWidget {
  const InternetAddressDialog({super.key, required this.address});

  final String address;

  static final _name = RegExp(r'^(?=.{1,253}$)[A-Za-z0-9]([A-Za-z0-9-]*[A-Za-z0-9])?(\.[A-Za-z0-9]([A-Za-z0-9-]*[A-Za-z0-9])?)+$');

  /// [input] as an address, or null when it is none.
  static String? read(String input) {
    var value = input.trim();
    if (value.contains('://')) value = Uri.tryParse(value)?.host ?? '';
    return _name.hasMatch(value) ? value : null;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final text = t.pages.settings.panel;
    final controller = useTextEditingController(text: address);
    useListenable(controller);
    final value = read(controller.text);
    void save() {
      if (value != null) Navigator.of(context).pop(value);
    }

    return AlertDialog(
      icon: const Icon(Icons.public_rounded),
      title: Text(text.internetAddress),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(text.internetAddressHint),
              const Gap(16),
              TextField(
                controller: controller,
                autofocus: true,
                keyboardType: TextInputType.url,
                textDirection: TextDirection.ltr,
                decoration: const InputDecoration(hintText: '203.0.113.5', hintTextDirection: TextDirection.ltr, border: OutlineInputBorder()),
                onSubmitted: (_) => save(),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(t.common.cancel)),
        FilledButton(onPressed: value == null ? null : save, child: Text(t.common.save)),
      ],
    );
  }
}
