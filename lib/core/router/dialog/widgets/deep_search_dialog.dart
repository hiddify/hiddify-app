import 'package:go_router/go_router.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/model/constants.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// What the user chose in [DeepSearchDialog].
enum DeepSearchChoice { notNow, deepSearch, anyRegion }

/// Asks whether [name], whose search for a way through (WARP endpoint, Psiphon route) found nothing
/// in a few minutes, should search on with no time limit. With [region], the egress country the
/// user chose for Psiphon, it first offers any country instead: a deep search only tries the same
/// few servers of that country again (#2766). Pops a [DeepSearchChoice].
class DeepSearchDialog extends HookConsumerWidget {
  const DeepSearchDialog({super.key, required this.name, this.region});

  final String name;
  final String? region;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue.pages.proxies.deepSearch;
    final region = this.region;
    return AlertDialog(
      icon: const Icon(Icons.travel_explore_rounded),
      title: Text(region == null ? t.title : t.regionTitle(region: region)),
      content: ConstrainedBox(
        constraints: AlertDialogConst.boxConstraints,
        child: SingleChildScrollView(
          child: Text(region == null ? t.message(name: name) : t.regionMessage(name: name, region: region)),
        ),
      ),
      actions: [
        TextButton(onPressed: () => context.pop(DeepSearchChoice.notNow), child: Text(t.notNow)),
        if (region == null)
          FilledButton(onPressed: () => context.pop(DeepSearchChoice.deepSearch), child: Text(t.start))
        else ...[
          TextButton(onPressed: () => context.pop(DeepSearchChoice.deepSearch), child: Text(t.start)),
          FilledButton(onPressed: () => context.pop(DeepSearchChoice.anyRegion), child: Text(t.anyRegion)),
        ],
      ],
    );
  }
}
