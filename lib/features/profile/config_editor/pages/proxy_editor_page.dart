import 'dart:convert';

import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:gap/gap.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/features/profile/config_editor/config_editor_data.dart';
import 'package:hiddify/features/profile/config_editor/model/config_document.dart';
import 'package:hiddify/features/profile/config_editor/model/config_schema.dart';
import 'package:hiddify/features/profile/config_editor/model/field_docs.dart';
import 'package:hiddify/features/profile/config_editor/widgets/protocol_avatar.dart';
import 'package:hiddify/features/profile/config_editor/widgets/schema_fields.dart';
import 'package:hiddify/features/proxy/widget/insecure_proxy.dart';
import 'package:hiddify/utils/uri_utils.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// The objects of an item that get a panel of their own, in the order the editor shows them.
const _sections = ['tls', 'transport', 'multiplex'];

/// Edits one outbound or endpoint as a form built from the core's schema, or as JSON. Pops with the edited item,
/// or with nothing when the user discards it.
class ProxyEditorPage extends HookConsumerWidget {
  const ProxyEditorPage({super.key, required this.kind, required this.item, required this.otherTags, this.isNew = false});

  final ConfigItemKind kind;
  final Map<String, dynamic> item;

  /// The tags of the config's other items: a detour can name them, and this item's tag must differ from them.
  final List<String> otherTags;

  /// A draft from the wizard: the page adds it instead of saving it.
  final bool isNew;

  static Future<Map<String, dynamic>?> open(
    BuildContext context, {
    required ConfigItemKind kind,
    required Map<String, dynamic> item,
    required List<String> otherTags,
    bool isNew = false,
  }) => Navigator.of(context).push<Map<String, dynamic>>(
    MaterialPageRoute(
      fullscreenDialog: isNew,
      builder: (_) => ProxyEditorPage(kind: kind, item: item, otherTags: otherTags, isNew: isNew),
    ),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final s = t.pages.configEditor;
    final persian = t.$meta.locale.languageCode == 'fa';
    final data = ref.watch(configEditorDataProvider);
    final draft = useMemoized(() => deepCopy(item)! as Map<String, dynamic>);
    final dirty = useState(isNew);
    final jsonView = useState(false);
    // bumped when the JSON view replaced the item, so the form's fields start again from its values
    final generation = useState(0);
    // the fields change the draft in place; this rebuilds the page around them
    final edits = useState(0);
    void changed() {
      dirty.value = true;
      edits.value++;
    }

    final docs = data.value?.docs ?? FieldDocs.empty;
    final type = textOf(draft['type']) ?? '';
    final info = docs.protocol(type);
    final title = isNew ? s.newItem(protocol: info.displayName) : (textOf(draft['tag']) ?? s.editItem);

    Future<void> close() async {
      if (!dirty.value || await _confirmDiscard(context, t)) {
        if (context.mounted) Navigator.of(context).pop();
      }
    }

    return PopScope(
      canPop: !dirty.value,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) close();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.close_rounded),
            tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
            onPressed: close,
          ),
          titleSpacing: 0,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
              Text(
                protocolSummary(draft, docs),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
              ),
            ],
          ),
          actions: [
            IconButton(
              tooltip: jsonView.value ? s.formView : s.jsonView,
              isSelected: jsonView.value,
              icon: const Icon(Icons.data_object_rounded),
              onPressed: () {
                if (jsonView.value) generation.value++;
                jsonView.value = !jsonView.value;
              },
            ),
            const Gap(4),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(draft),
              child: Text(isNew ? t.common.add : t.common.done),
            ),
            const Gap(12),
          ],
        ),
        body: switch (data) {
          AsyncData(value: final data) => Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: jsonView.value || data.schema.protocol(kind, type) == null
                  ? _ItemJson(
                      item: draft,
                      onChanged: changed,
                      t: t,
                      note: jsonView.value ? null : s.unknownProtocol(type: type),
                    )
                  : KeyedSubtree(
                      key: ValueKey(generation.value),
                      child: _ItemForm(
                        kind: kind,
                        item: draft,
                        node: data.schema.protocol(kind, type)!,
                        scope: FormScope(type: type, docs: data.docs, tags: otherTags, onChanged: changed, t: t),
                        info: info,
                        persian: persian,
                        otherTags: otherTags,
                      ),
                    ),
            ),
          ),
          AsyncError(:final error) => Center(child: Text(s.loadFailed(error: '$error'))),
          _ => const Center(child: CircularProgressIndicator()),
        },
      ),
    );
  }
}

Future<bool> _confirmDiscard(BuildContext context, Translations t) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(t.pages.configEditor.discardTitle),
        content: Text(t.pages.configEditor.discardBody),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(t.common.cancel)),
          FilledButton(onPressed: () => Navigator.of(context).pop(true), child: Text(t.common.discard)),
        ],
      ),
    ) ??
    false;

class _ItemForm extends StatelessWidget {
  const _ItemForm({
    required this.kind,
    required this.item,
    required this.node,
    required this.scope,
    required this.info,
    required this.persian,
    required this.otherTags,
  });

  final ConfigItemKind kind;
  final Map<String, dynamic> item;
  final SchemaNode node;
  final FormScope scope;
  final ProtocolInfo info;
  final bool persian;
  final List<String> otherTags;

  @override
  Widget build(BuildContext context) {
    final s = scope.t.pages.configEditor;
    final type = scope.type;
    final properties = node.properties;
    final essentials = essentialsOf(type, node, scope.docs);
    final sections = _sections.where(properties.containsKey).toList();
    final top = {'type', 'tag', ...essentials, ...sections};
    final dial = properties.keys.where(dialFields.contains).toSet();
    final others = properties.keys.where((k) => !top.contains(k) && !dial.contains(k)).toSet();
    final tag = textOf(item['tag']);
    final tagTaken = tag != null && tag.isNotEmpty && otherTags.contains(tag);
    final reality = realityProtocols.contains(type) || (item['tls'] is Map && (item['tls'] as Map).containsKey('reality'));
    List<PathSegment> at(String key) => [(name: key, variant: null)];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      children: [
        _ProtocolHeader(kind: kind, info: info, item: item, persian: persian, t: scope.t),
        _SectionTitle(s.general),
        SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (properties['tag'] case final tagNode?)
                SchemaField(scope: scope, parent: item, name: 'tag', node: tagNode, path: at('tag'), removable: false),
              if (tagTaken)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    s.tagTaken,
                    style: TextStyle(color: Theme.of(context).colorScheme.error),
                  ),
                ),
              for (final key in essentials)
                SchemaField(
                  key: ValueKey(key),
                  scope: scope,
                  parent: item,
                  name: key,
                  node: properties[key]!,
                  path: at(key),
                  removable: false,
                ),
            ],
          ),
        ),
        if (sections.isNotEmpty) _SectionTitle(s.security),
        for (final key in sections)
          if (key == 'transport' && properties[key]!.kind == SchemaKind.discriminated)
            VariantSection(
              scope: scope,
              parent: item,
              name: key,
              node: properties[key]!,
              path: at(key),
              noneLabel: scope.t.pages.configEditor.wizard.transportNone,
            )
          else
            SchemaField(
              scope: scope,
              parent: item,
              name: key,
              node: properties[key]!,
              path: at(key),
              removable: false,
              pinned: key == 'tls' ? [...nestedPinned['tls']!, if (reality) 'reality'] : null,
            ),
        if (others.any(item.containsKey)) ...[
          _SectionTitle(s.otherOptions),
          SectionCard(
            child: ObjectFields(
              scope: scope,
              node: node,
              value: item,
              path: const [],
              exclude: {...top, ...dial},
              showAdd: false,
            ),
          ),
        ],
        if (dial.isNotEmpty) ...[
          const Gap(16),
          SectionCard(
            padding: EdgeInsets.zero,
            child: Theme(
              data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                initiallyExpanded: dial.any(item.containsKey),
                shape: const Border(),
                leading: const Icon(Icons.alt_route_rounded),
                title: Text(s.connectionOptions),
                subtitle: Text(s.connectionOptionsHint, maxLines: 2, overflow: TextOverflow.ellipsis),
                childrenPadding: const EdgeInsets.fromLTRB(16, 0, 8, 8),
                children: [
                  ObjectFields(
                    scope: scope,
                    node: node,
                    value: item,
                    path: const [],
                    exclude: properties.keys.where((k) => !dial.contains(k)).toSet(),
                  ),
                ],
              ),
            ),
          ),
        ],
        if (others.any((k) => !item.containsKey(k) && !properties[k]!.deprecated)) ...[
          const Gap(16),
          Center(
            child: AddOptionButton(
              scope: scope,
              node: node,
              value: item,
              path: const [],
              keys: others.where((k) => !item.containsKey(k) && !properties[k]!.deprecated).toList(),
              filled: true,
            ),
          ),
        ],
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.fromSTEB(4, 20, 4, 8),
    child: Text(
      text,
      style: Theme.of(context).textTheme.titleSmall?.copyWith(color: Theme.of(context).colorScheme.primary),
    ),
  );
}

/// The protocol, what it is, a link to its docs, and why the item is not secure when it is not.
class _ProtocolHeader extends StatelessWidget {
  const _ProtocolHeader({required this.kind, required this.info, required this.item, required this.persian, required this.t});

  final ConfigItemKind kind;
  final ProtocolInfo info;
  final Map<String, dynamic> item;
  final bool persian;
  final Translations t;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final uri = info.docUri(persian: persian);
    final reason = insecureReason(item);
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: [scheme.primaryContainer.withValues(alpha: .55), scheme.tertiaryContainer.withValues(alpha: .35)],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ProtocolAvatar(type: info.type, label: info.displayName, size: 48),
              const Gap(14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(info.displayName, style: theme.textTheme.titleLarge),
                        if (kind == ConfigItemKind.endpoint) _Badge(t.pages.configEditor.endpointBadge),
                      ],
                    ),
                    if (info.description != null) ...[
                      const Gap(4),
                      FieldDescription(info.description!, maxLines: 3),
                    ],
                  ],
                ),
              ),
            ],
          ),
          if (reason != null) ...[
            const Gap(12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: scheme.errorContainer.withValues(alpha: .7),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.lock_open_rounded, size: 18, color: scheme.onErrorContainer),
                  const Gap(8),
                  Expanded(
                    child: Text(
                      insecureReasonText(t, reason),
                      style: theme.textTheme.bodySmall?.copyWith(color: scheme.onErrorContainer),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (uri != null)
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton.icon(
                onPressed: () => UriUtils.tryLaunch(uri),
                icon: const Icon(Icons.menu_book_rounded, size: 18),
                label: Text(t.pages.configEditor.learnMore),
              ),
            ),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: scheme.surface.withValues(alpha: .7), borderRadius: BorderRadius.circular(8)),
      child: Text(text, style: Theme.of(context).textTheme.labelSmall),
    );
  }
}

/// The item as JSON text; a valid object replaces the item.
class _ItemJson extends HookWidget {
  const _ItemJson({required this.item, required this.onChanged, required this.t, this.note});

  final Map<String, dynamic> item;
  final VoidCallback onChanged;
  final Translations t;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final controller = useTextEditingController(text: const JsonEncoder.withIndent('  ').convert(item));
    final error = useState<String?>(null);
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (note != null)
            Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(note!)),
          Expanded(
            child: TextField(
              controller: controller,
              expands: true,
              maxLines: null,
              textAlignVertical: TextAlignVertical.top,
              style: const TextStyle(fontFamily: 'monospace', fontFamilyFallback: ['Menlo', 'Consolas'], fontSize: 13),
              decoration: InputDecoration(
                errorText: error.value,
                errorMaxLines: 3,
                filled: true,
                fillColor: scheme.surfaceContainerLow,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
              ),
              onChanged: (text) {
                try {
                  final parsed = jsonDecode(text);
                  if (parsed is! Map<String, dynamic>) {
                    error.value = t.pages.configEditor.notAnObject;
                    return;
                  }
                  // the form and the proxy list read these: the draft keeps its last good value
                  if (wrongTypeField(parsed) case final field?) {
                    error.value = '$field: ${t.pages.configEditor.invalidFormat}';
                    return;
                  }
                  error.value = null;
                  item
                    ..clear()
                    ..addAll(parsed);
                  onChanged();
                } on FormatException catch (e) {
                  error.value = t.pages.configEditor.invalidJson(error: e.message);
                }
              },
            ),
          ),
        ],
      ),
    );
  }
}
