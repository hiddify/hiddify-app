import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:gap/gap.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/notification/in_app_notification_controller.dart';
import 'package:hiddify/core/router/dialog/dialog_notifier.dart';
import 'package:hiddify/features/profile/add/phone_import/phone_import_notifier.dart';
import 'package:hiddify/features/profile/config_editor/config_editor_data.dart';
import 'package:hiddify/features/profile/config_editor/model/config_document.dart';
import 'package:hiddify/features/profile/config_editor/model/config_schema.dart';
import 'package:hiddify/features/profile/config_editor/model/device_fields.dart';
import 'package:hiddify/features/profile/config_editor/model/field_docs.dart';
import 'package:hiddify/features/profile/config_editor/model/profile_filter.dart';
import 'package:hiddify/features/profile/config_editor/pages/aether_wizard_page.dart';
import 'package:hiddify/features/profile/config_editor/pages/protocol_picker_page.dart';
import 'package:hiddify/features/profile/config_editor/pages/proxy_editor_page.dart';
import 'package:hiddify/features/profile/config_editor/pages/proxy_wizard_page.dart';
import 'package:hiddify/features/profile/config_editor/widgets/protocol_avatar.dart';
import 'package:hiddify/features/profile/details/json_editor.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/proxy/data/single_proxy_config.dart';
import 'package:hiddify/features/proxy/widget/insecure_proxy.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service_provider.dart';
import 'package:hiddify/utils/platform_utils.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// The proxies and endpoints of a config as a list: a tap edits one in a form built from the core's schema, and
/// "Add proxy" takes proxy links from a QR code or the clipboard, or picks a protocol and walks through a short
/// wizard. [onChanged] gets the whole config as JSON after every change.
class ConfigEditor extends HookConsumerWidget {
  const ConfigEditor({
    super.key,
    required this.json,
    required this.onChanged,
    this.padding = EdgeInsets.zero,
    this.canShare = true,
    this.searching,
    this.userOverride,
  });

  /// The config as it was when the editor opened; later changes come from the editor itself.
  final String json;
  final ValueChanged<String> onChanged;
  final EdgeInsetsGeometry padding;

  /// Whether a proxy may be shared from its menu: not for a protected profile (ProfileLock.canShareConfig),
  /// whose provider did not let its proxies be shared or copied.
  final bool canShare;

  /// Whether the search is open, for a page that needs it too, to give the results its room. The editor opens
  /// and closes it, and keeps it itself when the page gives none.
  final ValueNotifier<bool>? searching;

  /// The settings of the profile the config is of, whose filter leaves some of its proxies out when the core
  /// runs it. The list still has them all, as it is what a save writes; those are marked.
  final UserOverride? userOverride;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final s = t.pages.configEditor;
    final data = ref.watch(configEditorDataProvider);
    final document = useState(useMemoized(() => ConfigDocument.tryParse(json) ?? ConfigDocument.empty()));
    final query = useState('');
    final ownSearching = useState(false);
    final searching = useListenable(this.searching ?? ownSearching);
    // closed by the page too (ProfileDetailsPage, to show an error): a list still filtered by a search nobody sees
    // looks as if proxies were missing
    useEffect(() {
      void clear() {
        if (!searching.value) query.value = '';
      }

      searching.addListener(clear);
      return () => searching.removeListener(clear);
    }, [searching]);
    final edits = useState(0);
    final doc = document.value;
    final docs = data.value?.docs ?? FieldDocs.empty;

    void commit() {
      edits.value++;
      onChanged(doc.encode());
    }

    List<String> tagsExcept(String? tag) => doc.tags.where((t) => t != tag).toList();

    Future<void> edit(ConfigItemKind kind, int index) async {
      final item = doc.items(kind)[index];
      final edited = await ProxyEditorPage.open(
        context,
        kind: kind,
        item: item,
        otherTags: tagsExcept(textOf(item['tag'])),
      );
      if (edited == null) return;
      doc.edit(kind, index, edited);
      commit();
    }

    void duplicate(ConfigItemKind kind, int index) {
      final copy = deepCopy(doc.items(kind)[index])! as Map<String, dynamic>;
      copy['tag'] = doc.uniqueTag(textOf(copy['tag']) ?? textOf(copy['type']) ?? 'proxy');
      doc.insert(kind, index + 1, copy);
      commit();
    }

    Future<void> share(ConfigItemKind kind, int index) async {
      final item = doc.items(kind)[index];
      final name = baseTag(textOf(item['tag']) ?? textOf(item['type']) ?? 'proxy');
      final single = t.pages.proxies.single;
      await ref
          .read(dialogNotifierProvider.notifier)
          .showShareProxy(
            name: name,
            loadConfig: () async =>
                singleProxyConfigOf(doc.encode(), item) ?? (throw StateError('config is not valid JSON')),
            title: single.shareTitle,
            configHint: single.configHint,
          );
    }

    void remove(ConfigItemKind kind, int index) {
      final removed = doc.removeAt(kind, index);
      // the name its card shows, without the core's numbering of duplicates
      final name = baseTag(textOf(removed['tag']) ?? textOf(removed['type']) ?? '');
      final detached = doc.retarget(textOf(removed['tag']) ?? '', null);
      commit();
      ref
          .read(inAppNotificationControllerProvider)
          .showInfoToast(
            detached.isEmpty ? s.removed(name: name) : s.removedDetour(name: name),
            action: (
              label: t.common.undo,
              onPressed: () {
                // the toast shows above every page, so it can outlive the editor
                if (!context.mounted) return;
                doc.insert(kind, index, removed);
                for (final restore in detached) {
                  restore();
                }
                commit();
              },
            ),
          );
    }

    /// The config the core makes of [text], proxy links; null after a message when it makes none.
    Future<String?> readLinks(String? text) async {
      final toast = ref.read(inAppNotificationControllerProvider);
      if (text == null || text.trim().isEmpty) {
        toast.showErrorToast(s.importEmpty);
        return null;
      }
      final result = await ref.read(hiddifyCoreServiceProvider).parseContent(text.trim()).run();
      if (!context.mounted) return null;
      return result.match(
        (error) {
          toast.showErrorToast(s.importFailed(error: error));
          return null;
        },
        (json) {
          if (json == null) toast.showErrorToast(s.importProtected);
          return json;
        },
      );
    }

    void addImported(String json) {
      final toast = ref.read(inAppNotificationControllerProvider);
      final added = doc.importFrom(json);
      if (added == 0) {
        toast.showErrorToast(s.importEmpty);
        return;
      }
      commit();
      toast.showSuccessToast(s.imported(count: added));
    }

    /// Adds the proxies of [text], links from a QR code or the clipboard, as the core reads them.
    Future<void> importLinks(String? text) async {
      if (await readLinks(text) case final String json) addImported(json);
    }

    /// Opens [draft] in the editor, where a new proxy gets its other options, and adds what comes back.
    Future<void> addDraft(ConfigItemKind kind, Map<String, dynamic> draft) async {
      final added = await ProxyEditorPage.open(context, kind: kind, item: draft, otherTags: doc.tags, isNew: true);
      if (added == null) return;
      doc.add(kind, added);
      commit();
    }

    /// Aether's wizard makes a link, and the core the draft: one endpoint, or for a tunnel inside another two that
    /// belong together, which are added as they are.
    Future<void> addAether() async {
      final link = await AetherWizardPage.open(context);
      if (link == null || !context.mounted) return;
      final json = await readLinks(link);
      if (json == null || !context.mounted) return;
      final read = ConfigDocument.empty()..importFrom(json);
      final endpoints = read.items(ConfigItemKind.endpoint);
      if (read.count != 1 || endpoints.isEmpty) return addImported(json);
      final draft = endpoints.single;
      draft['tag'] = doc.uniqueTag(baseTag(textOf(draft['tag']) ?? aetherType));
      await addDraft(ConfigItemKind.endpoint, draft);
    }

    Future<void> addManually() async {
      final editorData = await ref.read(configEditorDataProvider.future);
      if (!context.mounted) return;
      final picked = await ProtocolPickerPage.open(context, editorData);
      if (picked == null || !context.mounted) return;
      if (picked.type == aetherType) return addAether();
      final draft = await ProxyWizardPage.open(
        context,
        kind: picked.kind,
        type: picked.type,
        tags: doc.tags,
        data: editorData,
      );
      if (draft == null || !context.mounted) return;
      await addDraft(picked.kind, draft);
    }

    Future<void> add() async {
      // isAndroidTelevision asks dart:io's Platform, which a web build does not have
      final canScan = !PlatformUtils.isDesktop && !(PlatformUtils.isMobile && await isAndroidTelevision());
      if (!context.mounted) return;
      final source = await showModalBottomSheet<_AddSource>(
        context: context,
        showDragHandle: true,
        builder: (_) => _AddSourceSheet(canScan: canScan, t: t),
      );
      if (!context.mounted) return;
      switch (source) {
        case null:
          return;
        case _AddSource.qrCode:
          final scanned = await ref.read(dialogNotifierProvider.notifier).showQrScanner();
          // a closed scanner is no choice, not an empty code
          if (scanned == null || !context.mounted) return;
          await importLinks(scanned);
        case _AddSource.clipboard:
          String? text;
          try {
            text = (await Clipboard.getData(Clipboard.kTextPlain))?.text;
          } on PlatformException {
            text = null;
          }
          if (!context.mounted) return;
          await importLinks(text);
        case _AddSource.manual:
          await addManually();
      }
    }

    Future<void> editJson() async {
      final text = await Navigator.of(context).push<String>(
        MaterialPageRoute(builder: (_) => _ConfigJsonPage(json: doc.encode(), t: t)),
      );
      if (text == null) return;
      final parsed = ConfigDocument.tryParse(text);
      if (parsed == null) return;
      document.value = parsed;
      edits.value++;
      onChanged(parsed.encode());
      if (deviceFieldsOf(text) case final fields when fields.isNotEmpty) {
        ref.read(inAppNotificationControllerProvider).showInfoToast(s.deviceFields(fields: fields.join(', ')));
      }
    }

    // read again only when the config or the schema changed, not at each rebuild (a letter typed in
    // the search): it walks every proxy, which is slow for a profile with thousands of them
    final schema = data.value?.schema;
    final problems = useMemoized(() => ConfigProblems.of(doc, schema: schema), [doc, edits.value, schema]);
    final filter = useMemoized(() => filterProfile(doc, userOverride), [doc, edits.value, userOverride]);

    bool matches(Map<String, dynamic> item) {
      final q = query.value.trim().toLowerCase();
      if (q.isEmpty) return true;
      return [
        item['tag'],
        item['type'],
        serverAddress(item),
        protocolSummary(item, docs),
      ].whereType<String>().any((v) => v.toLowerCase().contains(q));
    }

    final total = doc.count;
    final theme = Theme.of(context);
    return Padding(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 4, 8, 4),
            child: Row(
              children: [
                Expanded(
                  child: searching.value
                      ? TextField(
                          autofocus: true,
                          decoration: InputDecoration(
                            hintText: s.search,
                            isDense: true,
                            border: InputBorder.none,
                          ),
                          onChanged: (v) => query.value = v,
                        )
                      : Text.rich(
                          TextSpan(
                            text: s.proxies,
                            children: [
                              if (total > 0)
                                TextSpan(
                                  text: '  $total',
                                  style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
                                ),
                            ],
                          ),
                          style: theme.textTheme.titleMedium,
                        ),
                ),
                // an open search can always be closed, also when removals left few proxies
                if (total > 4 || searching.value)
                  IconButton(
                    tooltip: s.search,
                    icon: Icon(searching.value ? Icons.close_rounded : Icons.search_rounded),
                    onPressed: () => searching.value = !searching.value,
                  ),
                // While searching, the field takes the row: beside these buttons a phone left
                // it a few pixels and the typed text could not be seen (#2997).
                if (!searching.value) ...[
                  IconButton(tooltip: s.editAsJson, icon: const Icon(Icons.data_object_rounded), onPressed: editJson),
                  const Gap(4),
                  FilledButton.tonalIcon(onPressed: add, icon: const Icon(Icons.add_rounded), label: Text(s.addProxy)),
                ],
              ],
            ),
          ),
          Expanded(
            child: switch (data) {
              AsyncError(:final error) => Center(
                child: Padding(padding: const EdgeInsets.all(24), child: Text(s.loadFailed(error: '$error'))),
              ),
              _ when total == 0 => _EmptyState(onAdd: add, t: t),
              _ => ListView(
                // scrolling the results gives them the keyboard's room too
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                padding: EdgeInsets.fromLTRB(12, 4, 12, 24 + MediaQuery.paddingOf(context).bottom),
                children: [
                  if (filter.noneLeft || filter.dropped.isNotEmpty)
                    _FilterNote(
                      text: filter.noneLeft
                          ? t.pages.profileDetails.filter.noneLeftNow
                          : t.pages.profileDetails.filter.filteredOutCount(
                              count: filter.dropped.length,
                              total: filter.total,
                            ),
                    ),
                  for (final kind in ConfigItemKind.values)
                    if (doc.items(kind).isNotEmpty) ...[
                      if (doc.items(ConfigItemKind.endpoint).isNotEmpty)
                        Padding(
                          padding: const EdgeInsetsDirectional.fromSTEB(8, 12, 8, 6),
                          child: Text(
                            kind == ConfigItemKind.outbound ? s.proxies : s.endpoints,
                            style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.primary),
                          ),
                        ),
                      for (final (i, item) in doc.items(kind).indexed)
                        if (matches(item))
                          _ItemCard(
                            key: ObjectKey(item),
                            item: item,
                            docs: docs,
                            t: t,
                            duplicateOf: problems.duplicates[(kind: kind, index: i)],
                            unreadable: problems.unreadable.contains((kind: kind, index: i)),
                            filteredOut: filter.dropped.contains((kind: kind, index: i)),
                            onTap: () => edit(kind, i),
                            onDuplicate: () => duplicate(kind, i),
                            onShare: canShare ? () => share(kind, i) : null,
                            onRemove: () => remove(kind, i),
                          ),
                    ],
                  if (query.value.isNotEmpty &&
                      !ConfigItemKind.values.any((kind) => doc.items(kind).any(matches)))
                    Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(s.noMatch(query: query.value), textAlign: TextAlign.center),
                    ),
                ],
              ),
            },
          ),
        ],
      ),
    );
  }
}

/// Above the list: what the profile's filter does to it.
class _FilterNote extends StatelessWidget {
  const _FilterNote({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(8, 4, 8, 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.filter_alt_outlined, size: 16, color: color),
          const Gap(8),
          Expanded(child: Text(text, style: theme.textTheme.bodySmall?.copyWith(color: color))),
        ],
      ),
    );
  }
}

/// One proxy: its protocol, name, summary and server, with its actions; a swipe removes it.
class _ItemCard extends StatelessWidget {
  const _ItemCard({
    super.key,
    required this.item,
    required this.docs,
    required this.t,
    required this.onTap,
    required this.onDuplicate,
    required this.onShare,
    required this.onRemove,
    this.duplicateOf,
    this.unreadable = false,
    this.filteredOut = false,
  });

  final Map<String, dynamic> item;

  /// The tag of the earlier proxy this one repeats, or null.
  final String? duplicateOf;

  /// The core cannot read it: no protocol, or one it does not know.
  final bool unreadable;

  /// The profile's filter leaves it out: the core does not run it.
  final bool filteredOut;
  final FieldDocs docs;
  final Translations t;
  final VoidCallback onTap;
  final VoidCallback onDuplicate;
  /// Null when the profile is protected: no Share item.
  final VoidCallback? onShare;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final s = t.pages.configEditor;
    final type = textOf(item['type']) ?? '';
    final info = docs.protocol(type);
    // without the number that keeps tags apart, as the proxies page shows it
    final name = baseTag(textOf(item['tag']) ?? '');
    final address = serverAddress(item);
    final reason = insecureReason(item);
    final faded = filteredOut ? .5 : 1.0;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Dismissible(
        key: ObjectKey(item),
        direction: DismissDirection.endToStart,
        onDismissed: (_) => onRemove(),
        background: Container(
          alignment: AlignmentDirectional.centerEnd,
          padding: const EdgeInsets.symmetric(horizontal: 24),
          decoration: BoxDecoration(color: scheme.errorContainer, borderRadius: BorderRadius.circular(16)),
          child: Icon(Icons.delete_outline_rounded, color: scheme.onErrorContainer),
        ),
        child: Material(
          color: scheme.surfaceContainerLow,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: scheme.outlineVariant.withValues(alpha: .5)),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(12, 10, 4, 10),
              child: Row(
                children: [
                  Opacity(opacity: faded, child: ProtocolAvatar(type: type, label: info.displayName)),
                  const Gap(12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Opacity(
                          opacity: faded,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                name.isEmpty ? info.displayName : name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleSmall,
                              ),
                              const Gap(2),
                              Row(
                                children: [
                                  if (unreadable) ...[
                                    Tooltip(
                                      message: s.cleanUp.unreadableHint,
                                      child: Icon(Icons.error_outline_rounded, size: 14, color: scheme.error),
                                    ),
                                    const Gap(4),
                                  ],
                                  if (duplicateOf case final String first) ...[
                                    Tooltip(
                                      message: s.cleanUp.duplicateOf(name: first),
                                      child: Icon(Icons.copy_all_rounded, size: 14, color: scheme.tertiary),
                                    ),
                                    const Gap(4),
                                  ],
                                  if (reason != null) ...[
                                    Tooltip(
                                      message: insecureReasonText(t, reason),
                                      child: Icon(Icons.lock_open_rounded, size: 14, color: scheme.error),
                                    ),
                                    const Gap(4),
                                  ],
                                  Flexible(
                                    child: Text(
                                      protocolSummary(item, docs),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.bodySmall?.copyWith(
                                        color: reason != null ? scheme.error : scheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              if (address != null)
                                Text(
                                  address,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: scheme.onSurfaceVariant.withValues(alpha: .8),
                                    fontFamily: 'monospace',
                                    fontFamilyFallback: const ['Menlo', 'Consolas'],
                                  ),
                                ),
                            ],
                          ),
                        ),
                        if (filteredOut)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Row(
                              children: [
                                Icon(Icons.filter_alt_outlined, size: 14, color: scheme.onSurfaceVariant),
                                const Gap(4),
                                Flexible(
                                  child: Text(
                                    t.pages.profileDetails.filter.filteredOut,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.labelMedium?.copyWith(color: scheme.onSurfaceVariant),
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                  PopupMenuButton<VoidCallback>(
                    icon: const Icon(Icons.more_vert_rounded),
                    onSelected: (action) => action(),
                    itemBuilder: (_) => [
                      PopupMenuItem(
                        value: onTap,
                        child: ListTile(leading: const Icon(Icons.edit_outlined), title: Text(t.common.edit)),
                      ),
                      PopupMenuItem(
                        value: onDuplicate,
                        child: ListTile(leading: const Icon(Icons.copy_rounded), title: Text(s.duplicate)),
                      ),
                      if (onShare case final onShare?)
                        PopupMenuItem(
                          value: onShare,
                          child: ListTile(
                            leading: const Icon(Icons.ios_share_rounded),
                            title: Text(t.pages.proxies.single.share),
                          ),
                        ),
                      PopupMenuItem(
                        value: onRemove,
                        child: ListTile(
                          leading: Icon(Icons.delete_outline_rounded, color: scheme.error),
                          title: Text(s.remove, style: TextStyle(color: scheme.error)),
                        ),
                      ),
                    ],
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

enum _AddSource { qrCode, clipboard, manual }

/// Where a new proxy comes from: a QR code (where there is a camera to scan with), links in the clipboard, or
/// the protocol picker and its wizard.
class _AddSourceSheet extends StatelessWidget {
  const _AddSourceSheet({required this.canScan, required this.t});

  final bool canScan;
  final Translations t;

  @override
  Widget build(BuildContext context) {
    final s = t.pages.configEditor;
    void pick(_AddSource source) => Navigator.of(context).pop(source);
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(24, 0, 24, 8),
            child: Text(s.addProxy, style: Theme.of(context).textTheme.titleMedium),
          ),
          if (canScan)
            ListTile(
              key: const ValueKey('add_proxy_qr'),
              leading: const Icon(Icons.qr_code_scanner_rounded),
              title: Text(s.addFromQr),
              onTap: () => pick(_AddSource.qrCode),
            ),
          ListTile(
            key: const ValueKey('add_proxy_clipboard'),
            leading: const Icon(Icons.content_paste_rounded),
            title: Text(s.addFromClipboard),
            onTap: () => pick(_AddSource.clipboard),
          ),
          ListTile(
            key: const ValueKey('add_proxy_manual'),
            leading: const Icon(Icons.tune_rounded),
            title: Text(s.addManually),
            subtitle: Text(s.addManuallyHint),
            onTap: () => pick(_AddSource.manual),
          ),
          const Gap(8),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.onAdd, required this.t});

  final VoidCallback onAdd;
  final Translations t;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = t.pages.configEditor;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Icon(Icons.hub_outlined, size: 36, color: theme.colorScheme.onPrimaryContainer),
              ),
              const Gap(16),
              Text(s.emptyTitle, style: theme.textTheme.titleLarge, textAlign: TextAlign.center),
              const Gap(8),
              Text(
                s.emptyBody,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
              const Gap(20),
              FilledButton.icon(onPressed: onAdd, icon: const Icon(Icons.add_rounded), label: Text(s.addProxy)),
            ],
          ),
        ),
      ),
    );
  }
}

/// The whole config in the JSON tree and text editor; pops with the edited JSON, or nothing when closed.
class _ConfigJsonPage extends HookWidget {
  const _ConfigJsonPage({required this.json, required this.t});

  final String json;
  final Translations t;

  @override
  Widget build(BuildContext context) {
    final latest = useRef(json);
    final editor = useMemoized(JsonEditorController.new);
    // the last edit too, which the editor reports a moment later; a text that is no JSON stays open
    Future<void> done() async {
      if (await editor.flush() && context.mounted) Navigator.of(context).pop(latest.value);
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(t.pages.configEditor.jsonTitle),
        actions: [
          FilledButton(onPressed: done, child: Text(t.common.done)),
          const Gap(12),
        ],
      ),
      body: JsonEditor(
        controller: editor,
        json: json,
        expandedObjects: const ['outbounds', 'endpoints'],
        enableHorizontalScroll: true,
        labels: JsonEditorLabels(
          title: t.pages.configEditor.jsonEditor.title,
          results: (count) => t.pages.configEditor.jsonEditor.results(n: count),
          changeEditor: t.pages.configEditor.jsonEditor.changeEditor,
          tree: t.pages.configEditor.jsonEditor.tree,
          text: t.pages.configEditor.jsonEditor.text,
          expandAll: t.pages.configEditor.jsonEditor.expandAll,
          collapseAll: t.pages.configEditor.jsonEditor.collapseAll,
          format: t.pages.configEditor.jsonEditor.format,
          copy: t.pages.configEditor.jsonEditor.copy,
          select: (path) => t.pages.configEditor.jsonEditor.select(path: path),
          addObject: t.pages.configEditor.jsonEditor.addObject,
          insert: t.pages.configEditor.jsonEditor.insert,
          append: t.pages.configEditor.jsonEditor.append,
          string: t.pages.configEditor.jsonEditor.string,
          number: t.pages.configEditor.jsonEditor.number,
          boolean: t.pages.configEditor.jsonEditor.boolean,
          object: t.pages.configEditor.jsonEditor.object,
          list: t.pages.configEditor.jsonEditor.list,
          delete: t.pages.configEditor.jsonEditor.delete,
          search: t.pages.configEditor.jsonEditor.search,
          next: t.pages.configEditor.jsonEditor.next,
          previous: t.pages.configEditor.jsonEditor.previous,
        ),
        onChanged: (value) {
          if (value is Map) latest.value = const JsonEncoder.withIndent('  ').convert(value);
        },
      ),
    );
  }
}
