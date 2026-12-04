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
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

enum _Step { basics, credentials, transport, security, review }

enum _Security { none, tls, reality }

/// A few steps that ask for what every proxy of [type] needs: the server, the account, the transport and the
/// security. Pops with a draft for the editor, where every other option can be set.
class ProxyWizardPage extends HookConsumerWidget {
  const ProxyWizardPage({super.key, required this.kind, required this.type, required this.tags, required this.data});

  final ConfigItemKind kind;
  final String type;

  /// The tags of the config, which the new one must differ from.
  final List<String> tags;
  final ConfigEditorData data;

  static Future<Map<String, dynamic>?> open(
    BuildContext context, {
    required ConfigItemKind kind,
    required String type,
    required List<String> tags,
    required ConfigEditorData data,
  }) => Navigator.of(context).push<Map<String, dynamic>>(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => ProxyWizardPage(kind: kind, type: type, tags: tags, data: data),
    ),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final s = t.pages.configEditor;
    final w = s.wizard;
    final docs = data.docs;
    final node = data.schema.protocol(kind, type)!;
    final info = docs.protocol(type);
    final properties = node.properties;
    final tlsNode = properties['tls'];
    final transportNode = properties['transport'];
    final hasTransport = transportNode?.kind == SchemaKind.discriminated;
    final tlsRequired = tlsRequiredProtocols.contains(type);

    final draft = useMemoized(() {
      final base = info.displayName.toLowerCase().replaceAll(RegExp('[^a-z0-9]+'), '-');
      final taken = tags.toSet();
      var tag = base;
      for (var i = 2; taken.contains(tag); i++) {
        tag = '$base-$i';
      }
      return <String, dynamic>{
        'type': type,
        'tag': tag,
        if (tlsRequired && tlsNode != null) 'tls': <String, dynamic>{'enabled': true},
      };
    });
    final edits = useState(0);
    final showErrors = useState(false);
    void changed() => edits.value++;
    final scope = FormScope(type: type, docs: docs, tags: tags, onChanged: changed, t: t);

    final essentials = essentialsOf(type, node, docs);
    final basics = essentials.where((k) => k == 'server' || k == 'server_port').toList();
    final credentials = essentials.where((k) => !basics.contains(k)).toList();
    final steps = [
      _Step.basics,
      if (credentials.isNotEmpty) _Step.credentials,
      if (hasTransport) _Step.transport,
      if (tlsNode != null) _Step.security,
      _Step.review,
    ];
    final index = useState(0);
    final step = steps[index.value.clamp(0, steps.length - 1)];

    final security = switch (draft['tls']) {
      {'enabled': true, 'reality': {'enabled': true}} => _Security.reality,
      {'enabled': true} => _Security.tls,
      _ => _Security.none,
    };

    bool missing(String key) => switch (draft[key]) {
      null => true,
      final String text => text.trim().isEmpty,
      final List<dynamic> list => list.isEmpty,
      _ => false,
    };
    bool stepValid() => switch (step) {
      _Step.basics =>
        !missing('tag') && !tags.contains(draft['tag']) && basics.every((k) => !missing(k)),
      _Step.credentials => credentials.where((k) => docs.isRequired(type, [(name: k, variant: null)])).every((k) => !missing(k)),
      _ => true,
    };

    void next() {
      if (!stepValid()) {
        showErrors.value = true;
        return;
      }
      showErrors.value = false;
      if (step == _Step.review) {
        Navigator.of(context).pop(_withoutEmptyStrings(draft));
        return;
      }
      index.value++;
    }

    List<PathSegment> at(List<String> names) => [for (final n in names) (name: n, variant: null)];
    final theme = Theme.of(context);
    final (title, subtitle) = switch (step) {
      _Step.basics => (w.basicsTitle, w.basicsSubtitle),
      _Step.credentials => (w.credentialsTitle, w.credentialsSubtitle),
      _Step.transport => (w.transportTitle, w.transportSubtitle),
      _Step.security => (w.securityTitle, w.securitySubtitle),
      _Step.review => (w.reviewTitle, w.reviewSubtitle),
    };

    final content = <Widget>[
      if (step == _Step.basics) ...[
        if (properties['tag'] case final tagNode?)
          FieldShell(
            label: w.nameLabel,
            description: w.nameHint,
            isRequired: true,
            child: ScalarInput(
              key: const ValueKey('tag'),
              node: tagNode,
              value: draft['tag'],
              isRequired: true,
              onChanged: (v) {
                if (v == null) {
                  draft.remove('tag');
                } else {
                  draft['tag'] = v;
                }
                changed();
              },
              t: t,
            ),
          ),
        if (tags.contains(draft['tag'])) Text(s.tagTaken, style: TextStyle(color: theme.colorScheme.error)),
        for (final key in basics)
          SchemaField(scope: scope, parent: draft, name: key, node: properties[key]!, path: at([key]), removable: false),
      ],
      if (step == _Step.credentials)
        for (final key in credentials)
          SchemaField(
            key: ValueKey(key),
            scope: scope,
            parent: draft,
            name: key,
            node: properties[key]!,
            path: at([key]),
            removable: false,
          ),
      if (step == _Step.transport) ...[
        _ChoiceCard(
          icon: Icons.cable_rounded,
          title: w.transportNone,
          subtitle: w.transportNoneHint,
          selected: draft['transport'] == null,
          onTap: () {
            draft.remove('transport');
            changed();
          },
        ),
        for (final variant in wizardTransports.where(transportNode!.variants.containsKey))
          _ChoiceCard(
            icon: _transportIcons[variant] ?? Icons.swap_horiz_rounded,
            title: transportName(variant),
            subtitle: switch (variant) {
              'ws' => w.transportWs,
              'grpc' => w.transportGrpc,
              'httpupgrade' => w.transportHttpupgrade,
              'xhttp' => w.transportXhttp,
              'http' => w.transportHttp,
              'quic' => w.transportQuic,
              _ => '',
            },
            selected: (draft['transport'] as Map?)?['type'] == variant,
            onTap: () {
              final old = (draft['transport'] as Map<String, dynamic>?) ?? const {};
              final next = transportNode.variants[variant]!;
              draft['transport'] = <String, dynamic>{
                'type': variant,
                for (final MapEntry(:key, :value) in old.entries)
                  if (key != 'type' && next.properties.containsKey(key)) key: value,
              };
              changed();
            },
          ),
        if (draft['transport'] case {'type': final String variant} && final Map<String, dynamic> transport)
          if (transportNode.variants[variant] case final variantNode?) ...[
            const Gap(8),
            SectionCard(
              child: ObjectFields(
                key: ValueKey('transport[$variant]'),
                scope: scope,
                node: variantNode,
                value: transport,
                path: [(name: 'transport', variant: variant)],
                pinned: nestedPinned['transport[$variant]'] ?? const [],
                showAdd: false,
              ),
            ),
          ],
      ],
      if (step == _Step.security) ...[
        if (!tlsRequired)
          _ChoiceCard(
            icon: Icons.lock_open_rounded,
            title: w.securityNone,
            subtitle: w.securityNoneHint,
            selected: security == _Security.none,
            onTap: () {
              draft.remove('tls');
              changed();
            },
          ),
        _ChoiceCard(
          icon: Icons.lock_rounded,
          title: w.securityTls,
          subtitle: w.securityTlsHint,
          selected: security == _Security.tls,
          onTap: () {
            final tls = <String, dynamic>{...?(draft['tls'] as Map<String, dynamic>?), 'enabled': true}
              ..remove('reality');
            draft['tls'] = tls;
            changed();
          },
        ),
        if (realityProtocols.contains(type))
          _ChoiceCard(
            icon: Icons.theater_comedy_outlined,
            title: w.securityReality,
            subtitle: w.securityRealityHint,
            selected: security == _Security.reality,
            onTap: () {
              draft['tls'] = <String, dynamic>{
                ...?(draft['tls'] as Map<String, dynamic>?),
                'enabled': true,
                // REALITY needs a browser's fingerprint
                'utls': <String, dynamic>{'enabled': true, 'fingerprint': 'chrome'},
                'reality': <String, dynamic>{'enabled': true},
              };
              // Vision is what REALITY servers on plain TCP expect
              if (type == 'vless' && draft['transport'] == null && missing('flow')) draft['flow'] = 'xtls-rprx-vision';
              changed();
            },
          ),
        if (security != _Security.none && tlsNode != null)
          ..._tlsFields(scope, draft['tls'] as Map<String, dynamic>, tlsNode, reality: security == _Security.reality),
      ],
      if (step == _Step.review) _Review(item: draft, docs: docs, t: t),
    ];

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(s.newItem(protocol: info.displayName)),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4),
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: (index.value + 1) / steps.length),
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOutCubic,
            builder: (_, value, _) => LinearProgressIndicator(value: value, minHeight: 4),
          ),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  transitionBuilder: (child, animation) => FadeTransition(
                    opacity: animation,
                    child: SlideTransition(
                      position: Tween(begin: const Offset(.04, 0), end: Offset.zero).animate(animation),
                      child: child,
                    ),
                  ),
                  child: ListView(
                    key: ValueKey(step),
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                    children: [
                      Row(
                        children: [
                          ProtocolAvatar(type: type, label: info.displayName, size: 32),
                          const Gap(10),
                          Text(
                            w.step(n: index.value + 1, total: steps.length),
                            style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.primary),
                          ),
                        ],
                      ),
                      const Gap(16),
                      Text(title, style: theme.textTheme.headlineSmall),
                      const Gap(6),
                      Text(
                        subtitle,
                        style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                      ),
                      const Gap(20),
                      ...content,
                      if (showErrors.value && !stepValid()) ...[
                        const Gap(12),
                        Text(w.missing, style: TextStyle(color: theme.colorScheme.error)),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
          Material(
            color: theme.colorScheme.surfaceContainer,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Row(
                  children: [
                    if (index.value > 0)
                      TextButton.icon(
                        onPressed: () => index.value--,
                        icon: const Icon(Icons.arrow_back_rounded),
                        label: Text(w.back),
                      ),
                    const Spacer(),
                    FilledButton.icon(
                      onPressed: next,
                      icon: Icon(step == _Step.review ? Icons.check_rounded : Icons.arrow_forward_rounded),
                      label: Text(step == _Step.review ? w.createDraft : w.next),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

const _transportIcons = {
  'ws': Icons.language_rounded,
  'grpc': Icons.swap_vert_rounded,
  'httpupgrade': Icons.upgrade_rounded,
  'xhttp': Icons.http_rounded,
  'http': Icons.http_rounded,
  'quic': Icons.bolt_rounded,
};

/// The TLS fields the wizard asks for: the server name and fingerprint, and REALITY's key and short ID or TLS's
/// ALPN and insecure switch.
List<Widget> _tlsFields(FormScope scope, Map<String, dynamic> tls, SchemaNode tlsNode, {required bool reality}) {
  List<PathSegment> at(List<String> names) => [for (final n in names) (name: n, variant: null)];
  final utlsNode = tlsNode.properties['utls'];
  final realityNode = tlsNode.properties['reality'];
  Widget field(Map<String, dynamic> parent, SchemaNode? node, String name, List<String> path) => node == null
      ? const SizedBox.shrink()
      : SchemaField(
          key: ValueKey(path.join('.')),
          scope: scope,
          parent: parent,
          name: name,
          node: node,
          path: at(path),
          removable: false,
        );
  final utls = (tls['utls'] as Map<String, dynamic>?) ?? (tls['utls'] = <String, dynamic>{'enabled': true});
  return [
    const Gap(8),
    SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          field(tls, tlsNode.properties['server_name'], 'server_name', ['tls', 'server_name']),
          if (reality && realityNode != null) ...[
            field(tls['reality'] as Map<String, dynamic>, realityNode.properties['public_key'], 'public_key', [
              'tls',
              'reality',
              'public_key',
            ]),
            field(tls['reality'] as Map<String, dynamic>, realityNode.properties['short_id'], 'short_id', [
              'tls',
              'reality',
              'short_id',
            ]),
          ],
          field(utls, utlsNode?.properties['fingerprint'], 'fingerprint', ['tls', 'utls', 'fingerprint']),
          if (!reality) ...[
            field(tls, tlsNode.properties['alpn'], 'alpn', ['tls', 'alpn']),
            field(tls, tlsNode.properties['insecure'], 'insecure', ['tls', 'insecure']),
          ],
        ],
      ),
    ),
  ];
}

/// A large option with an icon, a title and what it means, picked like a radio button.
class _ChoiceCard extends StatelessWidget {
  const _ChoiceCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Semantics(
        selected: selected,
        button: true,
        child: Material(
          color: selected ? scheme.primaryContainer.withValues(alpha: .6) : scheme.surfaceContainerLow,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(
              color: selected ? scheme.primary : scheme.outlineVariant.withValues(alpha: .6),
              width: selected ? 1.5 : 1,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Icon(icon, color: selected ? scheme.primary : scheme.onSurfaceVariant),
                  const Gap(14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: theme.textTheme.titleSmall),
                        if (subtitle.isNotEmpty) ...[
                          const Gap(2),
                          Text(
                            subtitle,
                            style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const Gap(8),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 150),
                    child: Icon(
                      selected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                      key: ValueKey(selected),
                      color: selected ? scheme.primary : scheme.outline,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The draft as the list will show it, and its JSON.
class _Review extends StatelessWidget {
  const _Review({required this.item, required this.docs, required this.t});

  final Map<String, dynamic> item;
  final FieldDocs docs;
  final Translations t;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final type = item['type'] as String? ?? '';
    final info = docs.protocol(type);
    final address = serverAddress(item);
    final reason = insecureReason(item);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionCard(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              ProtocolAvatar(type: type, label: info.displayName, size: 48),
              const Gap(14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item['tag'] as String? ?? '', style: theme.textTheme.titleMedium),
                    Text(
                      protocolSummary(item, docs),
                      style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                    if (address != null)
                      Text(
                        address,
                        style: theme.textTheme.bodySmall?.copyWith(fontFamily: 'monospace', color: scheme.onSurfaceVariant),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (reason != null) ...[
          const Gap(12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: scheme.errorContainer, borderRadius: BorderRadius.circular(16)),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.lock_open_rounded, color: scheme.onErrorContainer),
                const Gap(10),
                Expanded(
                  child: Text(insecureReasonText(t, reason), style: TextStyle(color: scheme.onErrorContainer)),
                ),
              ],
            ),
          ),
        ],
        const Gap(16),
        Text(t.pages.configEditor.jsonView, style: theme.textTheme.titleSmall),
        const Gap(8),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: scheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(14)),
          child: SelectableText(
            const JsonEncoder.withIndent('  ').convert(_withoutEmptyStrings(item)),
            style: const TextStyle(fontFamily: 'monospace', fontFamilyFallback: ['Menlo', 'Consolas'], fontSize: 12.5),
          ),
        ),
      ],
    );
  }
}

/// A copy of [value] without the empty strings the wizard's fields leave, which the core would read as values.
Map<String, dynamic> _withoutEmptyStrings(Map<String, dynamic> value) {
  Object? clean(Object? v) => switch (v) {
    final Map<String, dynamic> map => {
      for (final MapEntry(:key, :value) in map.entries)
        if (value is! String || value.isNotEmpty) key: clean(value),
    },
    final List<dynamic> list => [for (final e in list) clean(e)],
    _ => v,
  };
  return clean(value)! as Map<String, dynamic>;
}
