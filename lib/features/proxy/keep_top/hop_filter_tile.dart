import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/features/chain/model/chain_enum.dart';
import 'package:hiddify/features/chain/notifier/chain_profile_notifier.dart';
import 'package:hiddify/features/proxy/keep_top/keep_top.dart';
import 'package:hiddify/features/proxy/keep_top/keep_top_dialog.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// In the chain settings, under the profile [hop] takes its proxies from: which of them it runs, in a
/// line. A tap opens the one dialog that sets it (KeepTopDialog), connected or not.
class HopFilterTile extends ConsumerWidget {
  const HopFilterTile(this.hop, {super.key});

  final ChainType hop;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final profile = ref.watch(chainProfileNotifierProvider(hop)).value?.asHop;
    if (profile == null) return const SizedBox.shrink();
    return ListTile(
      leading: Icon(profile.filters ? Icons.filter_alt_rounded : Icons.filter_alt_outlined),
      title: Text(t.pages.proxies.filter.title),
      subtitle: Text(keepTopSummary(t, profile), maxLines: 2, overflow: TextOverflow.ellipsis),
      onTap: () => ref.read(keepTopNotifierProvider.notifier).choose(profile, hop: hop),
    );
  }
}
