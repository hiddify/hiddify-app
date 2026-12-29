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
import 'package:hiddify/features/profile/config_editor/widgets/wizard_scaffold.dart';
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
    // OpenVPN, OpenConnect and MASQUE always run in TLS of their own: their `tls` has no `enabled` and no `utls`,
    // and the core refuses a config that has them
    final hasSecurity = tlsNode?.properties.containsKey('enabled') ?? false;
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
      if (hasSecurity) _Step.security,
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
        Navigator.of(context).pop(_withoutEmptyStrings(withUsedUtls(draft)));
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
          SchemaField(
            scope: scope,
            parent: draft,
            name: key,
            node: properties[key]!,
            path: at([key]),
            removable: false,
            // stepValid asks for the server and the port of every protocol
            isRequired: true,
          ),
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
        WizardChoice(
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
          WizardChoice(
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
          WizardChoice(
            icon: Icons.lock_open_rounded,
            title: w.securityNone,
            subtitle: w.securityNoneHint,
            selected: security == _Security.none,
            onTap: () {
              draft.remove('tls');
              changed();
            },
          ),
        WizardChoice(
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
          WizardChoice(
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
          ..._tlsFields(scope, draft['tls'] as Map<String, dynamic>, tlsNode, reality: security == _Security.reality, utls: _takesUtls(draft)),
      ],
      if (step == _Step.review) _Review(item: draft, docs: docs, t: t),
    ];

    return WizardScaffold(
      title: s.newItem(protocol: info.displayName),
      avatar: ProtocolAvatar(type: type, label: info.displayName, size: 32),
      index: index.value,
      total: steps.length,
      stepTitle: title,
      stepSubtitle: subtitle,
      error: showErrors.value && !stepValid() ? w.missing : null,
      onBack: () => index.value--,
      onNext: next,
      t: t,
      children: content,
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

/// The protocols whose TLS is not a browser's to imitate: it is QUIC's, or naive's own. The core refuses `utls` there.
const _withoutUtls = {'hysteria', 'hysteria2', 'tuic', 'juicity', 'shadowquic', 'naive'};

bool _takesUtls(Map<String, dynamic> draft) =>
    !_withoutUtls.contains(draft['type']) && !(draft['transport'] is Map && (draft['transport'] as Map)['type'] == 'quic');

/// [draft] with `utls` only where the core takes it and a fingerprint was picked. REALITY does not work without it
/// ("uTLS is required by reality client"), so there it takes Chrome's when none was.
@visibleForTesting
Map<String, dynamic> withUsedUtls(Map<String, dynamic> draft) {
  final tls = draft['tls'];
  if (tls is! Map<String, dynamic> || tls['utls'] is! Map) return draft;
  final fingerprint = (tls['utls'] as Map)['fingerprint'];
  if (_takesUtls(draft) && fingerprint is String && fingerprint.isNotEmpty) return draft;
  if (tls['reality'] case {'enabled': true}) {
    return {
      ...draft,
      'tls': {
        ...tls,
        'utls': {...tls['utls'] as Map<String, dynamic>, 'enabled': true, 'fingerprint': 'chrome'},
      },
    };
  }
  return {...draft, 'tls': {...tls}..remove('utls')};
}

/// The TLS fields the wizard asks for: the server name and fingerprint, and REALITY's key and short ID or TLS's
/// ALPN and insecure switch.
List<Widget> _tlsFields(FormScope scope, Map<String, dynamic> tls, SchemaNode tlsNode, {required bool reality, required bool utls}) {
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
  // the field needs it in the draft; withUsedUtls settles it when no fingerprint is picked
  final fingerprint = utls ? tls.putIfAbsent('utls', () => <String, dynamic>{'enabled': true}) as Map<String, dynamic> : null;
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
          if (fingerprint != null)
            field(fingerprint, utlsNode?.properties['fingerprint'], 'fingerprint', ['tls', 'utls', 'fingerprint']),
          if (!reality) ...[
            field(tls, tlsNode.properties['alpn'], 'alpn', ['tls', 'alpn']),
            field(tls, tlsNode.properties['insecure'], 'insecure', ['tls', 'insecure']),
          ],
        ],
      ),
    ),
  ];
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
