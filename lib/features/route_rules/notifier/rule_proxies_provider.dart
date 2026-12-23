import 'package:hiddify/features/profile/notifier/active_profile_notifier.dart';
import 'package:hiddify/features/proxy/keep_top/keep_top.dart';
import 'package:hiddify/features/proxy/overview/proxies_overview_notifier.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'rule_proxies_provider.g.dart';

/// A proxy a rule can name: its [name], and its [types] (several when proxies share the name).
typedef RuleProxy = ({String name, Set<String> types});

/// [proxies] by the name a rule matches, in their order. The core compares the text before the
/// first `§` without regard to case (hiddify-core ChainTagDisplay, proxyOutbound), so proxies that
/// share it ("name", "name § 2") are one entry: a rule cannot tell them apart.
List<RuleProxy> ruleProxiesOf(Iterable<({String tag, String type})> proxies) {
  final byName = <String, RuleProxy>{};
  for (final proxy in proxies) {
    final name = proxy.tag.split('§').first.trim();
    if (name.isEmpty) continue;
    byName.putIfAbsent(name.toLowerCase(), () => (name: name, types: {})).types.add(proxy.type);
  }
  return byName.values.toList();
}

/// The proxies of the active profile a rule can name. They come from the profile's config, so they
/// are there without connecting; for a config the app cannot read (an encrypted one), from the list
/// of the running core. Empty when neither is known.
@riverpod
Future<List<RuleProxy>> ruleProxies(Ref ref) async {
  final profileId = ref.watch(activeProfileProvider.select((profile) => profile.value?.id));
  if (profileId == null) return const [];
  final saved = await ref.watch(profileProxyListProvider(profileId).future);
  if (saved.isNotEmpty) return ruleProxiesOf(saved.map((p) => (tag: p.tag, type: p.type)));
  ref.watch(proxiesOverviewNotifierProvider);
  final running = ref.read(proxiesOverviewNotifierProvider.notifier).mainGroup;
  return ruleProxiesOf([
    for (final p in running?.items ?? const <OutboundInfo>[])
      if (!p.isGroup && isUserProxy(p.tag, p.type)) (tag: p.tag, type: p.type),
  ]);
}
