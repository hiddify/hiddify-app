import 'package:go_router/go_router.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/model/constants.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// What to do with a line that is several subscription links, or one whose name holds a link.
enum SeveralLinksChoice {
  /// a profile for each link
  all,

  /// one profile: the rest is the name of the first link
  one,
}

/// Asks which of the two a text is, whose links go to [hosts]. Pops a [SeveralLinksChoice], null when cancelled.
class SeveralLinksDialog extends HookConsumerWidget {
  const SeveralLinksDialog({super.key, required this.hosts});

  final List<String> hosts;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final d = t.pages.profiles.severalLinks;
    return AlertDialog(
      icon: const Icon(Icons.link_rounded),
      title: Text(d.title(n: hosts.length)),
      content: ConstrainedBox(
        constraints: AlertDialogConst.boxConstraints,
        child: SingleChildScrollView(child: Text(d.message(hosts: hosts.join('\n')))),
      ),
      actions: [
        TextButton(onPressed: () => context.pop(), child: Text(t.common.cancel)),
        TextButton(onPressed: () => context.pop(SeveralLinksChoice.one), child: Text(d.one)),
        FilledButton(
          autofocus: true,
          onPressed: () => context.pop(SeveralLinksChoice.all),
          child: Text(d.all),
        ),
      ],
    );
  }
}
