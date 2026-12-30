import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:gap/gap.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/features/profile/config_editor/config_editor_data.dart';
import 'package:hiddify/features/profile/config_editor/model/config_document.dart';
import 'package:hiddify/features/profile/config_editor/model/config_schema.dart';
import 'package:hiddify/features/profile/config_editor/model/field_docs.dart';
import 'package:hiddify/features/profile/config_editor/widgets/protocol_avatar.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

typedef PickedProtocol = ({ConfigItemKind kind, String type});

/// The protocols the core knows, grouped and searchable; pops with the one picked.
class ProtocolPickerPage extends HookConsumerWidget {
  const ProtocolPickerPage({super.key, required this.data});

  final ConfigEditorData data;

  static Future<PickedProtocol?> open(BuildContext context, ConfigEditorData data) => Navigator.of(
    context,
  ).push<PickedProtocol>(MaterialPageRoute(fullscreenDialog: true, builder: (_) => ProtocolPickerPage(data: data)));

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final s = t.pages.configEditor;
    final query = useState('');
    final theme = Theme.of(context);
    final docs = data.docs;
    final all = <PickedProtocol>[
      for (final kind in ConfigItemKind.values)
        for (final type in (kind == ConfigItemKind.outbound ? data.schema.outbounds : data.schema.endpoints).keys)
          if (!hiddenProtocols.contains(type)) (kind: kind, type: type),
      (kind: ConfigItemKind.endpoint, type: aetherType),
    ];
    final q = query.value.trim().toLowerCase();
    bool matches(PickedProtocol p) {
      if (q.isEmpty) return true;
      final info = _describe(p, docs, t);
      return p.type.contains(q) ||
          info.name.toLowerCase().contains(q) ||
          (info.description?.toLowerCase().contains(q) ?? false);
    }

    final byCategory = <ProtocolCategory, List<PickedProtocol>>{};
    for (final p in all.where(matches)) {
      byCategory.putIfAbsent(protocolCatalog[p.type] ?? ProtocolCategory.other, () => []).add(p);
    }
    for (final list in byCategory.values) {
      // the catalog's order inside a group, then by name
      list.sort((a, b) {
        final order = protocolCatalog.keys.toList();
        final ai = order.indexOf(a.type);
        final bi = order.indexOf(b.type);
        if (ai != bi) return (ai < 0 ? 999 : ai).compareTo(bi < 0 ? 999 : bi);
        return _describe(a, docs, t).name.compareTo(_describe(b, docs, t).name);
      });
    }
    String categoryName(ProtocolCategory c) => switch (c) {
      ProtocolCategory.popular => s.category.popular,
      ProtocolCategory.wireguard => s.category.wireguard,
      ProtocolCategory.unblock => s.category.unblock,
      ProtocolCategory.dnsTunnel => s.category.dnsTunnel,
      ProtocolCategory.other => s.category.other,
    };

    return Scaffold(
      appBar: AppBar(title: Text(s.pickTitle)),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 960),
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.pickSubtitle,
                        style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                      ),
                      const Gap(12),
                      SearchBar(
                        hintText: s.pickSearch,
                        elevation: const WidgetStatePropertyAll(0),
                        leading: const Icon(Icons.search_rounded),
                        onChanged: (v) => query.value = v,
                      ),
                    ],
                  ),
                ),
              ),
              for (final category in ProtocolCategory.values)
                if (byCategory[category] case final protocols?) ...[
                  SliverPadding(
                    padding: const EdgeInsetsDirectional.fromSTEB(20, 16, 20, 8),
                    sliver: SliverToBoxAdapter(
                      child: Text(
                        categoryName(category),
                        style: theme.textTheme.titleSmall?.copyWith(color: theme.colorScheme.primary),
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    sliver: SliverGrid(
                      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                        maxCrossAxisExtent: 320,
                        mainAxisExtent: 92,
                        crossAxisSpacing: 8,
                        mainAxisSpacing: 8,
                      ),
                      delegate: SliverChildBuilderDelegate(
                        (context, i) => _ProtocolTile(protocol: protocols[i], docs: docs, t: t),
                        childCount: protocols.length,
                      ),
                    ),
                  ),
                ],
              SliverToBoxAdapter(child: Gap(32 + MediaQuery.paddingOf(context).bottom)),
            ],
          ),
        ),
      ),
    );
  }
}

/// The name and description of a tile: the core's docs describe its types, and Aether is not one.
({String name, String? description}) _describe(PickedProtocol protocol, FieldDocs docs, Translations t) {
  if (protocol.type == aetherType) {
    final aether = t.pages.configEditor.aether;
    return (name: aether.title, description: aether.hint);
  }
  final info = docs.protocol(protocol.type);
  return (name: info.displayName, description: info.description);
}

class _ProtocolTile extends StatelessWidget {
  const _ProtocolTile({required this.protocol, required this.docs, required this.t});

  final PickedProtocol protocol;
  final FieldDocs docs;
  final Translations t;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final info = _describe(protocol, docs, t);
    return Material(
      color: scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: .5)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).pop(protocol),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ProtocolAvatar(type: protocol.type, label: info.name),
              const Gap(12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      info.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall,
                    ),
                    const Gap(2),
                    Text(
                      (info.description ?? protocol.type).replaceAll('`', ''),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
