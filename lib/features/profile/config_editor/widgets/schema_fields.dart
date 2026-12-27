import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:gap/gap.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/features/profile/config_editor/model/config_document.dart';
import 'package:hiddify/features/profile/config_editor/model/config_schema.dart';
import 'package:hiddify/features/profile/config_editor/model/field_docs.dart';
import 'package:material_ui/material_ui.dart';

/// What every field of one item's form shares: the item's protocol, the docs, the tags a detour can name, and
/// the callback that tells the form a value changed. Fields change the item's maps in place.
class FormScope {
  const FormScope({required this.type, required this.docs, required this.tags, required this.onChanged, required this.t});

  final String type;
  final FieldDocs docs;

  /// The other items' tags.
  final List<String> tags;
  final VoidCallback onChanged;
  final Translations t;

  String label(List<PathSegment> path) => docs.label(type, path);
  String? description(List<PathSegment> path) => docs.description(type, path);
  bool isRequired(List<PathSegment> path) => docs.isRequired(type, path);
}

/// The path as the docs and [nestedPinned] key it: `transport[ws].path`.
String pathKey(List<PathSegment> path) =>
    path.map((s) => s.variant == null ? s.name : '${s.name}[${s.variant}]').join('.');

/// The fields a nested object shows even when they are not set, by the object's path.
const nestedPinned = <String, List<String>>{
  'tls': ['server_name', 'utls', 'alpn', 'insecure'],
  'tls.utls': ['fingerprint'],
  'tls.reality': ['public_key', 'short_id'],
  'multiplex': ['protocol', 'max_connections', 'padding'],
  'transport[ws]': ['path', 'headers'],
  'transport[grpc]': ['service_name'],
  'transport[http]': ['host', 'path'],
  'transport[httpupgrade]': ['host', 'path'],
  'transport[xhttp]': ['mode', 'host', 'path'],
  'peers': ['address', 'port', 'public_key', 'pre_shared_key', 'allowed_ips'],
  'portBindings': ['protocol', 'port', 'portRange'],
};

/// The editor of one property of [parent], built from its [node]: a switch, a text field, chips, a nested
/// section or JSON text, as the schema says.
class SchemaField extends StatelessWidget {
  const SchemaField({
    super.key,
    required this.scope,
    required this.parent,
    required this.name,
    required this.node,
    required this.path,
    this.removable = true,
    this.pinned,
    this.isRequired,
  });

  final FormScope scope;
  final Map<String, dynamic> parent;
  final String name;
  final SchemaNode node;
  final List<PathSegment> path;

  /// Whether the form does not go on without the field; what the docs say by default.
  final bool? isRequired;

  /// Whether the field has a button that unsets it.
  final bool removable;

  /// The fields a nested object shows even when unset; [nestedPinned] by default.
  final List<String>? pinned;

  Object? get value => parent[name];

  void _set(Object? value) {
    if (value == null) {
      parent.remove(name);
    } else {
      parent[name] = value;
    }
    scope.onChanged();
  }

  @override
  Widget build(BuildContext context) => _build(context, node);

  Widget _build(BuildContext context, SchemaNode node) {
    final label = scope.label(path);
    final description = scope.description(path);
    final isRequired = this.isRequired ?? scope.isRequired(path);
    final onRemove = removable && parent.containsKey(name) ? () => _set(null) : null;
    FieldShell shell(Widget? child, {Widget? trailing}) => FieldShell(
      label: label,
      description: description,
      isRequired: isRequired,
      onRemove: onRemove,
      trailing: trailing,
      child: child,
    );

    // a value the provider encrypted (hiddify-core confenc): kept as it is, or replaced by a plain value
    if (value case final String v when v.startsWith('enc:')) {
      return shell(
        EncryptedValue(
          t: scope.t,
          onReplace: () => _set(node.kind == SchemaKind.string && node.enumValues.isEmpty ? '' : null),
        ),
      );
    }

    switch (node.kind) {
      case SchemaKind.constant:
        return const SizedBox.shrink();
      case SchemaKind.boolean:
        return shell(null, trailing: Switch(value: value == true, onChanged: _set));
      case SchemaKind.string || SchemaKind.integer || SchemaKind.number:
        if (node.enumValues.isNotEmpty) {
          return shell(EnumInput(values: node.enumValues, value: value, onChanged: _set, t: scope.t));
        }
        return shell(
          ScalarInput(
            key: ValueKey(pathKey(path)),
            node: node,
            value: value,
            isRequired: isRequired,
            suggestions: _suggestions(node),
            onChanged: _set,
            t: scope.t,
          ),
        );
      case SchemaKind.listable || SchemaKind.array:
        final element = node.kind == SchemaKind.listable ? node.listableElement! : node.items;
        if (element == null) break;
        if (element.isScalar || element.isScalarUnion) {
          return shell(
            ListInput(
              key: ValueKey(pathKey(path)),
              element: element,
              value: value,
              listable: node.kind == SchemaKind.listable,
              suggestions: _suggestions(element),
              onChanged: _set,
              t: scope.t,
            ),
          );
        }
        if (element.kind == SchemaKind.object || element.kind == SchemaKind.discriminated) {
          if (value is Map<String, dynamic>) {
            // a listable object written as one object: edited as that object
            return ObjectSection(scope: scope, parent: parent, name: name, node: element, path: path, removable: removable);
          }
          return ObjectListField(scope: scope, parent: parent, name: name, element: element, path: path, removable: removable);
        }
      case SchemaKind.object:
        return ObjectSection(
          scope: scope,
          parent: parent,
          name: name,
          node: node,
          path: path,
          removable: removable,
          pinned: pinned,
        );
      case SchemaKind.discriminated:
        return VariantSection(scope: scope, parent: parent, name: name, node: node, path: path, removable: removable);
      case SchemaKind.map:
        return shell(
          MapInput(
            key: ValueKey(pathKey(path)),
            value: value,
            onChanged: (map) => _set(map.isEmpty ? null : map),
            t: scope.t,
          ),
        );
      case SchemaKind.union:
        if (node.isScalarUnion && value is! Map && value is! List) {
          return shell(
            ScalarInput(
              key: ValueKey(pathKey(path)),
              node: node,
              value: value,
              isRequired: isRequired,
              onChanged: _set,
              t: scope.t,
            ),
          );
        }
        final option = value == null ? (node.anyOf.isNotEmpty ? node.anyOf : node.oneOf).first : node.unionOptionFor(value);
        if (option != null && option.kind != SchemaKind.union) return _build(context, option);
      case SchemaKind.any:
        break;
    }
    return shell(JsonInput(key: ValueKey(pathKey(path)), value: value, onChanged: _set, t: scope.t));
  }

  /// Values to pick from: the schema's examples, and the tags of the config where the field names one.
  List<String> _suggestions(SchemaNode node) => [
    for (final example in node.examples) '$example',
    if (node.tagReference == 'outbound' || node.tagReference == 'endpoint')
      ...scope.tags.where((tag) => tag != parent['tag']),
  ];
}

/// A value encrypted by the profile's provider: the app runs it but never shows it. Replace drops it,
/// so a plain value can be typed in its place.
class EncryptedValue extends StatelessWidget {
  const EncryptedValue({super.key, required this.t, required this.onReplace});

  final Translations t;
  final VoidCallback onReplace;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = t.pages.profiles.protection;
    return InputDecorator(
      decoration: const InputDecoration(isDense: true, enabled: false),
      child: Row(
        children: [
          Icon(Icons.lock_rounded, size: 16, color: theme.colorScheme.onSurfaceVariant),
          const Gap(8),
          Expanded(
            child: Text(p.encryptedValue, style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          ),
          TextButton(onPressed: onReplace, child: Text(p.replace)),
        ],
      ),
    );
  }
}

/// The label, the description and the input of one field.
class FieldShell extends StatelessWidget {
  const FieldShell({
    super.key,
    required this.label,
    this.description,
    this.isRequired = false,
    this.onRemove,
    this.trailing,
    this.child,
  });

  final String label;
  final String? description;
  final bool isRequired;
  final VoidCallback? onRemove;
  final Widget? trailing;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text.rich(
                  TextSpan(
                    text: label,
                    children: [
                      if (isRequired)
                        TextSpan(
                          text: ' *',
                          style: TextStyle(color: theme.colorScheme.error),
                        ),
                    ],
                  ),
                  style: theme.textTheme.titleSmall,
                ),
              ),
              ?trailing,
              if (onRemove != null)
                IconButton(
                  visualDensity: VisualDensity.compact,
                  iconSize: 18,
                  tooltip: MaterialLocalizations.of(context).deleteButtonTooltip,
                  onPressed: onRemove,
                  icon: const Icon(Icons.close_rounded),
                ),
            ],
          ),
          if (description != null) FieldDescription(description!),
          if (child != null) ...[const Gap(8), child!],
        ],
      ),
    );
  }
}

/// A field's description: two lines, all of it after a tap. `code` in it shows in a monospace font.
class FieldDescription extends HookWidget {
  const FieldDescription(this.text, {super.key, this.maxLines = 2});

  final String text;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    final expanded = useState(false);
    final theme = Theme.of(context);
    final style = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant, height: 1.35);
    final span = TextSpan(children: codeSpans(text, theme), style: style);
    return LayoutBuilder(
      builder: (context, box) {
        final painter = TextPainter(
          text: span,
          maxLines: maxLines,
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
        )..layout(maxWidth: box.maxWidth);
        final overflows = painter.didExceedMaxLines;
        final text = Text.rich(
          span,
          maxLines: expanded.value ? null : maxLines,
          overflow: expanded.value ? null : TextOverflow.ellipsis,
        );
        if (!overflows) return Padding(padding: const EdgeInsets.only(top: 2), child: text);
        return InkWell(
          borderRadius: BorderRadius.circular(6),
          onTap: () => expanded.value = !expanded.value,
          child: Padding(
            padding: const EdgeInsets.only(top: 2, bottom: 2),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                text,
                Icon(
                  expanded.value ? Icons.expand_less_rounded : Icons.expand_more_rounded,
                  size: 16,
                  color: theme.colorScheme.primary,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// [text] with its `code` parts in a monospace font.
List<InlineSpan> codeSpans(String text, ThemeData theme) {
  final parts = text.split('`');
  return [
    for (final (i, part) in parts.indexed)
      if (i.isOdd)
        TextSpan(
          text: part,
          style: TextStyle(
            fontFamily: 'monospace',
            fontFamilyFallback: const ['Menlo', 'Consolas', 'Courier New'],
            backgroundColor: theme.colorScheme.surfaceContainerHighest,
          ),
        )
      else
        TextSpan(text: part),
  ];
}

/// How every text field and menu of the editor looks.
InputDecoration fieldDecoration(BuildContext context, {String? hint, String? error, Widget? suffix}) =>
    InputDecoration(
      isDense: true,
      hintText: hint,
      errorText: error,
      errorMaxLines: 3,
      suffixIcon: suffix,
      filled: true,
      fillColor: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: .5),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
    );

Map<String, dynamic>? _mapOf(Object? value) => value is Map<String, dynamic> ? value : null;

bool _isDuration(SchemaNode node) => node.pattern?.contains('ms|') ?? false;

/// A text field for a string or a number, which checks the value against the schema.
class ScalarInput extends HookWidget {
  const ScalarInput({
    super.key,
    required this.node,
    required this.value,
    required this.onChanged,
    required this.t,
    this.isRequired = false,
    this.suggestions = const [],
  });

  final SchemaNode node;
  final Object? value;
  final ValueChanged<Object?> onChanged;
  final Translations t;
  final bool isRequired;
  final List<String> suggestions;

  bool get _integer =>
      node.kind == SchemaKind.integer || (node.isScalarUnion && node.anyOf.every((o) => o.kind == SchemaKind.integer));

  bool get _number => node.kind == SchemaKind.number;

  bool get _acceptsInteger => node.kind == SchemaKind.integer || node.anyOf.any((o) => o.kind == SchemaKind.integer);

  String? _validate(String text) {
    final s = t.pages.configEditor;
    if (text.isEmpty) return isRequired ? s.required : null;
    if (_integer || _number) {
      final number = _integer ? int.tryParse(text) : num.tryParse(text);
      if (number == null) return s.invalidNumber;
      final min = node.minimum;
      final max = node.maximum;
      if ((min != null && number < min) || (max != null && number > max)) {
        return s.outOfRange(min: '${min ?? '…'}', max: '${max ?? '…'}');
      }
      return null;
    }
    final pattern = node.pattern;
    if (pattern != null && !RegExp(pattern).hasMatch(text)) {
      return _isDuration(node) ? '${s.invalidFormat} ${s.durationHint}' : s.invalidFormat;
    }
    return null;
  }

  Object? _parse(String text) {
    if (text.isEmpty) return null;
    if (_integer) return int.tryParse(text);
    if (_number) return num.tryParse(text);
    // a number or a string: a number when it is one
    if (node.isScalarUnion && _acceptsInteger) return int.tryParse(text) ?? text;
    return text;
  }

  @override
  Widget build(BuildContext context) {
    final controller = useTextEditingController(text: value == null ? '' : '$value');
    useEffect(() {
      // a value changed elsewhere (a suggestion, the JSON view) shows here
      final text = value == null ? '' : '$value';
      if (_parse(controller.text) != value && controller.text != text) controller.text = text;
      return null;
    }, [value]);
    // an empty required field is marked once the user has been in it, not on a fresh form
    final touched = useState(value != null);
    final error = useListenableSelector(controller, () {
      final error = _validate(controller.text);
      return controller.text.isEmpty && !touched.value ? null : error;
    });
    final long = node.kind == SchemaKind.string && node.pattern == null;
    final hint = node.examples.isNotEmpty
        ? '${node.examples.first}'
        : _isDuration(node)
        ? t.pages.configEditor.durationHint
        : null;
    return TextField(
      controller: controller,
      minLines: 1,
      maxLines: long ? 4 : 1,
      keyboardType: _integer || _number ? TextInputType.number : TextInputType.text,
      inputFormatters: _integer ? [FilteringTextInputFormatter.allow(RegExp('[0-9-]'))] : null,
      decoration: fieldDecoration(
        context,
        hint: hint,
        error: error,
        suffix: suggestions.isEmpty
            ? null
            : SuggestionsButton(
                suggestions: suggestions,
                onSelected: (picked) {
                  controller.text = picked;
                  onChanged(_parse(picked));
                },
              ),
      ),
      onChanged: (text) {
        touched.value = true;
        final parsed = _parse(text);
        // a number that does not parse yet stays in the field, and the value keeps its last good one
        if (text.isNotEmpty && parsed == null) return;
        onChanged(parsed);
      },
    );
  }
}

/// A menu of values to fill a field with.
class SuggestionsButton extends StatelessWidget {
  const SuggestionsButton({super.key, required this.suggestions, required this.onSelected});

  final List<String> suggestions;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) => PopupMenuButton<String>(
    icon: const Icon(Icons.arrow_drop_down_rounded),
    onSelected: onSelected,
    itemBuilder: (_) => [for (final s in suggestions.toSet()) PopupMenuItem(value: s, child: Text(s))],
  );
}

/// The values of an enum as chips, or a menu when there are many. No chip picked is the default.
class EnumInput extends StatelessWidget {
  const EnumInput({super.key, required this.values, required this.value, required this.onChanged, required this.t});

  final List<Object?> values;
  final Object? value;
  final ValueChanged<Object?> onChanged;
  final Translations t;

  @override
  Widget build(BuildContext context) {
    final s = t.pages.configEditor;
    String display(Object? v) => v == null || v == '' ? s.defaultValue : '$v';
    final options = [null, ...values.where((v) => v != '')];
    if (options.length <= 7) {
      return Wrap(
        spacing: 8,
        runSpacing: 4,
        children: [
          for (final option in options)
            ChoiceChip(
              label: Text(display(option)),
              selected: option == null ? (value == null || value == '') : value == option,
              onSelected: (_) => onChanged(option),
            ),
        ],
      );
    }
    return DropdownButtonFormField<Object?>(
      initialValue: options.contains(value) ? value : null,
      isExpanded: true,
      decoration: fieldDecoration(context),
      items: [for (final option in options) DropdownMenuItem(value: option, child: Text(display(option)))],
      onChanged: onChanged,
    );
  }
}

/// A list of strings or numbers as chips, with a field to add more. A listable field with one value keeps it
/// as one value, as the config had it.
class ListInput extends HookWidget {
  const ListInput({
    super.key,
    required this.element,
    required this.value,
    required this.listable,
    required this.onChanged,
    required this.t,
    this.suggestions = const [],
  });

  final SchemaNode element;
  final Object? value;
  final bool listable;
  final ValueChanged<Object?> onChanged;
  final Translations t;
  final List<String> suggestions;

  List<Object?> get _values => switch (value) {
    null => const [],
    final List<dynamic> list => list,
    final other => [other],
  };

  void _write(List<Object?> values) {
    if (values.isEmpty) return onChanged(null);
    if (listable && values.length == 1 && value is! List) return onChanged(values.single);
    onChanged(values);
  }

  Object? _parse(String text) => switch (element.kind) {
    SchemaKind.integer => int.tryParse(text),
    SchemaKind.number => num.tryParse(text),
    _ => text,
  };

  @override
  Widget build(BuildContext context) {
    final controller = useTextEditingController();
    final values = _values;
    final theme = Theme.of(context);
    if (element.enumValues.isNotEmpty) {
      return Wrap(
        spacing: 8,
        runSpacing: 4,
        children: [
          for (final option in element.enumValues.where((v) => v != ''))
            FilterChip(
              label: Text('$option'),
              selected: values.contains(option),
              onSelected: (on) => _write(on ? [...values, option] : values.where((v) => v != option).toList()),
            ),
        ],
      );
    }
    void add(String text) {
      final added = text
          .split(RegExp(r'[,\n]'))
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .map(_parse)
          .whereType<Object>()
          .where((v) => !values.contains(v));
      if (added.isEmpty) return;
      controller.clear();
      _write([...values, ...added]);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (values.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final (i, v) in values.indexed)
                  InputChip(
                    label: Text('$v', style: theme.textTheme.bodyMedium),
                    visualDensity: VisualDensity.compact,
                    onDeleted: () => _write([...values]..removeAt(i)),
                  ),
              ],
            ),
          ),
        TextField(
          controller: controller,
          keyboardType: element.kind == SchemaKind.string ? TextInputType.text : TextInputType.number,
          decoration: fieldDecoration(
            context,
            hint: t.pages.configEditor.addValueHint,
            suffix: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (suggestions.isNotEmpty) SuggestionsButton(suggestions: suggestions, onSelected: add),
                IconButton(
                  icon: const Icon(Icons.add_rounded),
                  tooltip: t.common.add,
                  onPressed: () => add(controller.text),
                ),
              ],
            ),
          ),
          onSubmitted: add,
        ),
      ],
    );
  }
}

/// Names and values, such as HTTP headers. A value that was a list shows its items joined by commas.
class MapInput extends HookWidget {
  const MapInput({super.key, required this.value, required this.onChanged, required this.t});

  final Object? value;
  final ValueChanged<Map<String, dynamic>> onChanged;
  final Translations t;

  @override
  Widget build(BuildContext context) {
    final rows = useState<List<(TextEditingController, TextEditingController)>>([
      for (final MapEntry(:key, :value) in ((value as Map?) ?? const {}).entries)
        (
          TextEditingController(text: '$key'),
          TextEditingController(text: value is List ? value.join(', ') : '${value ?? ''}'),
        ),
    ]);
    useEffect(
      () => () {
        for (final (k, v) in rows.value) {
          k.dispose();
          v.dispose();
        }
      },
      const [],
    );
    void write() => onChanged({
      for (final (k, v) in rows.value)
        if (k.text.trim().isNotEmpty) k.text.trim(): v.text,
    });
    final s = t.pages.configEditor;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, (k, v)) in rows.value.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                Expanded(
                  flex: 2,
                  child: TextField(
                    controller: k,
                    decoration: fieldDecoration(context, hint: s.entryName),
                    onChanged: (_) => write(),
                  ),
                ),
                const Gap(8),
                Expanded(
                  flex: 3,
                  child: TextField(
                    controller: v,
                    decoration: fieldDecoration(context, hint: s.entryValue),
                    onChanged: (_) => write(),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.remove_circle_outline_rounded),
                  tooltip: MaterialLocalizations.of(context).deleteButtonTooltip,
                  onPressed: () {
                    final removed = rows.value[i];
                    rows.value = [...rows.value]..removeAt(i);
                    write();
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      removed.$1.dispose();
                      removed.$2.dispose();
                    });
                  },
                ),
              ],
            ),
          ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            icon: const Icon(Icons.add_rounded),
            label: Text(s.addEntry),
            onPressed: () => rows.value = [...rows.value, (TextEditingController(), TextEditingController())],
          ),
        ),
      ],
    );
  }
}

/// Any JSON value as text, for what the schema cannot describe as a form.
class JsonInput extends HookWidget {
  const JsonInput({super.key, required this.value, required this.onChanged, required this.t});

  final Object? value;
  final ValueChanged<Object?> onChanged;
  final Translations t;

  @override
  Widget build(BuildContext context) {
    final controller = useTextEditingController(
      text: value == null ? '' : const JsonEncoder.withIndent('  ').convert(value),
    );
    final error = useState<String?>(null);
    return TextField(
      controller: controller,
      minLines: 1,
      maxLines: 12,
      style: const TextStyle(fontFamily: 'monospace', fontFamilyFallback: ['Menlo', 'Consolas'], fontSize: 13),
      decoration: fieldDecoration(context, hint: '{ }', error: error.value),
      onChanged: (text) {
        if (text.trim().isEmpty) {
          error.value = null;
          return onChanged(null);
        }
        try {
          final parsed = jsonDecode(text);
          error.value = null;
          onChanged(parsed);
        } on FormatException catch (e) {
          error.value = t.pages.configEditor.invalidJson(error: e.message);
        }
      },
    );
  }
}

/// A rounded panel that groups the fields of one object.
class SectionCard extends StatelessWidget {
  const SectionCard({super.key, required this.child, this.padding = const EdgeInsets.fromLTRB(16, 8, 8, 8)});

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: .5)),
    ),
    child: Padding(padding: padding, child: child),
  );
}

/// A nested object, such as TLS or multiplex: a panel with its fields. An object with an `enabled` switch shows
/// the switch in its header and its fields only while it is on.
class ObjectSection extends StatelessWidget {
  const ObjectSection({
    super.key,
    required this.scope,
    required this.parent,
    required this.name,
    required this.node,
    required this.path,
    this.removable = true,
    this.pinned,
    this.flat = false,
  });

  final FormScope scope;
  final Map<String, dynamic> parent;
  final String name;
  final SchemaNode node;
  final List<PathSegment> path;
  final bool removable;

  /// The fields shown even when unset; [nestedPinned] by default.
  final List<String>? pinned;

  /// Without the panel, for an object the page already frames.
  final bool flat;

  @override
  Widget build(BuildContext context) {
    final value = _mapOf(parent[name]);
    final hasSwitch = node.properties['enabled']?.kind == SchemaKind.boolean;
    final on = hasSwitch ? (value?['enabled'] == true) : value != null;
    void setOn(bool enable) {
      if (enable) {
        parent[name] = {...?value, if (hasSwitch) 'enabled': true};
      } else if (hasSwitch && value != null && value.length > 1) {
        // the other settings stay, for when it is turned on again
        value['enabled'] = false;
      } else {
        parent.remove(name);
      }
      scope.onChanged();
    }

    final body = on
        ? ObjectFields(
            scope: scope,
            node: node,
            value: value!,
            path: path,
            pinned: pinned ?? nestedPinned[pathKey(path)] ?? const [],
            exclude: {if (hasSwitch) 'enabled'},
          )
        : null;
    final header = FieldShell(
      label: scope.label(path),
      description: scope.description(path),
      isRequired: scope.isRequired(path),
      onRemove: removable && value != null && !hasSwitch ? () => setOn(false) : null,
      trailing: Switch(value: on, onChanged: setOn),
    );
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        header,
        AnimatedSize(
          duration: const Duration(milliseconds: 200),
          alignment: Alignment.topCenter,
          child: body ?? const SizedBox(width: double.infinity),
        ),
      ],
    );
    if (flat) return content;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: SectionCard(child: content),
    );
  }
}

/// The fields of an object: the [pinned] ones, then the others that are set, and a button that adds one more.
/// Keys the schema does not know show as JSON, so nothing in the config is hidden.
class ObjectFields extends StatelessWidget {
  const ObjectFields({
    super.key,
    required this.scope,
    required this.node,
    required this.value,
    required this.path,
    this.pinned = const [],
    this.exclude = const {},
    this.showAdd = true,
  });

  final FormScope scope;
  final SchemaNode node;
  final Map<String, dynamic> value;
  final List<PathSegment> path;
  final List<String> pinned;
  final Set<String> exclude;
  final bool showAdd;

  @override
  Widget build(BuildContext context) {
    final properties = node.properties;
    bool shown(String key) => key != 'type' && !exclude.contains(key);
    final keys = [
      ...pinned.where((k) => properties.containsKey(k) && shown(k)),
      ...properties.keys.where((k) => value.containsKey(k) && !pinned.contains(k) && shown(k)),
    ];
    final unknown = value.keys.where((k) => !properties.containsKey(k) && shown(k)).toList();
    final addable = properties.keys.where((k) => !keys.contains(k) && shown(k) && !properties[k]!.deprecated).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final key in keys)
          SchemaField(
            key: ValueKey('${pathKey(path)}.$key'),
            scope: scope,
            parent: value,
            name: key,
            node: properties[key]!,
            path: [...path, (name: key, variant: null)],
            removable: !pinned.contains(key),
          ),
        for (final key in unknown)
          FieldShell(
            label: key,
            onRemove: () {
              value.remove(key);
              scope.onChanged();
            },
            child: JsonInput(
              value: value[key],
              onChanged: (v) {
                value[key] = v;
                scope.onChanged();
              },
              t: scope.t,
            ),
          ),
        if (showAdd && addable.isNotEmpty)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: AddOptionButton(scope: scope, node: node, value: value, path: path, keys: addable),
          ),
      ],
    );
  }
}

/// A button that lists the options an object does not set yet, with their descriptions, and adds the one picked.
class AddOptionButton extends StatelessWidget {
  const AddOptionButton({
    super.key,
    required this.scope,
    required this.node,
    required this.value,
    required this.path,
    required this.keys,
    this.filled = false,
  });

  final FormScope scope;
  final SchemaNode node;
  final Map<String, dynamic> value;
  final List<PathSegment> path;
  final List<String> keys;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final s = scope.t.pages.configEditor;
    Future<void> pick() async {
      final key = await showOptionPicker(
        context,
        title: path.isEmpty ? s.addOption : '${s.addOption} · ${scope.label(path)}',
        options: [
          for (final key in keys)
            (
              key: key,
              label: scope.label([...path, (name: key, variant: null)]),
              description: scope.description([...path, (name: key, variant: null)]),
            ),
        ],
        searchHint: s.searchOptions,
      );
      if (key == null) return;
      value[key] = node.properties[key]!.defaultValue();
      scope.onChanged();
    }

    if (filled) {
      return FilledButton.tonalIcon(onPressed: pick, icon: const Icon(Icons.add_rounded), label: Text(s.addOption));
    }
    return TextButton.icon(onPressed: pick, icon: const Icon(Icons.add_rounded), label: Text(s.addOption));
  }
}

typedef OptionChoice = ({String key, String label, String? description});

/// A searchable sheet of options with their descriptions; the key of the one picked.
Future<String?> showOptionPicker(
  BuildContext context, {
  required String title,
  required List<OptionChoice> options,
  required String searchHint,
}) => showModalBottomSheet<String>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  builder: (context) => _OptionPicker(title: title, options: options, searchHint: searchHint),
);

class _OptionPicker extends HookWidget {
  const _OptionPicker({required this.title, required this.options, required this.searchHint});

  final String title;
  final List<OptionChoice> options;
  final String searchHint;

  @override
  Widget build(BuildContext context) {
    final query = useState('');
    final theme = Theme.of(context);
    final q = query.value.toLowerCase();
    final shown = options
        .where(
          (o) =>
              q.isEmpty ||
              o.key.toLowerCase().contains(q) ||
              o.label.toLowerCase().contains(q) ||
              (o.description?.toLowerCase().contains(q) ?? false),
        )
        .toList();
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: .7,
      maxChildSize: .95,
      builder: (context, scrollController) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Row(children: [Expanded(child: Text(title, style: theme.textTheme.titleLarge))]),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              autofocus: options.length > 8,
              decoration: fieldDecoration(context, hint: searchHint).copyWith(prefixIcon: const Icon(Icons.search)),
              onChanged: (v) => query.value = v,
            ),
          ),
          const Gap(8),
          Expanded(
            child: ListView.builder(
              controller: scrollController,
              itemCount: shown.length,
              itemBuilder: (context, i) {
                final option = shown[i];
                return ListTile(
                  title: Text(option.label),
                  subtitle: option.description == null
                      ? Text(option.key, style: const TextStyle(fontFamily: 'monospace'))
                      : Text.rich(
                          TextSpan(children: codeSpans(option.description!, theme)),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                  trailing: const Icon(Icons.add_circle_outline_rounded),
                  onTap: () => Navigator.of(context).pop(option.key),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// An object that is one of several kinds picked by its `type`, such as the V2Ray transport: chips for the kinds,
/// then the fields of the one picked.
class VariantSection extends StatelessWidget {
  const VariantSection({
    super.key,
    required this.scope,
    required this.parent,
    required this.name,
    required this.node,
    required this.path,
    this.removable = true,
    this.noneLabel,
    this.flat = false,
  });

  final FormScope scope;
  final Map<String, dynamic> parent;
  final String name;
  final SchemaNode node;
  final List<PathSegment> path;
  final bool removable;

  /// The chip that unsets the object; none when it cannot be unset.
  final String? noneLabel;
  final bool flat;

  @override
  Widget build(BuildContext context) {
    final value = _mapOf(parent[name]);
    final content = VariantBody(
      scope: scope,
      node: node,
      value: value,
      path: path,
      label: scope.label(path),
      description: scope.description(path),
      noneLabel: removable ? (noneLabel ?? scope.t.pages.configEditor.none) : null,
      onReplace: (map) {
        if (map == null) {
          parent.remove(name);
        } else {
          parent[name] = map;
        }
        scope.onChanged();
      },
    );
    if (flat) return content;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: SectionCard(child: content),
    );
  }
}

/// The kind chips and the fields of a discriminated object [value]; [onReplace] swaps the object for another
/// kind, keeping the settings the new kind has too.
class VariantBody extends StatelessWidget {
  const VariantBody({
    super.key,
    required this.scope,
    required this.node,
    required this.value,
    required this.path,
    required this.label,
    required this.onReplace,
    this.description,
    this.noneLabel,
    this.labels = const {},
  });

  final FormScope scope;
  final SchemaNode node;
  final Map<String, dynamic>? value;
  final List<PathSegment> path;
  final String label;
  final String? description;
  final String? noneLabel;
  final Map<String, String> labels;
  final ValueChanged<Map<String, dynamic>?> onReplace;

  @override
  Widget build(BuildContext context) {
    final variants = node.variants;
    final current = textOf(value?['type']);
    final variant = current == null ? null : variants[current];
    final variantPath = [
      ...path.take(path.length - 1),
      if (path.isNotEmpty) (name: path.last.name, variant: current),
    ];
    String display(String type) => labels[type] ?? (path.lastOrNull?.name == 'transport' ? transportName(type) : type);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FieldShell(
          label: label,
          description: description,
          child: Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              if (noneLabel != null)
                ChoiceChip(label: Text(noneLabel!), selected: current == null, onSelected: (_) => onReplace(null)),
              for (final type in variants.keys)
                ChoiceChip(
                  label: Text(display(type)),
                  selected: current == type,
                  onSelected: (_) {
                    if (current == type) return;
                    final next = variants[type]!;
                    onReplace({
                      'type': type,
                      // the settings the new kind shares with the old one stay: path, host, headers
                      for (final MapEntry(:key, :value) in (value ?? const {}).entries)
                        if (key != 'type' && next.properties.containsKey(key)) key: value,
                    });
                  },
                ),
            ],
          ),
        ),
        if (variant != null && value != null)
          ObjectFields(
            key: ValueKey('${pathKey(path)}[$current]'),
            scope: scope,
            node: variant,
            value: value!,
            path: variantPath,
            pinned: nestedPinned[pathKey(variantPath)] ?? const [],
          )
        else if (current != null && variant == null)
          JsonInput(value: value, onChanged: (v) => onReplace(v as Map<String, dynamic>?), t: scope.t),
      ],
    );
  }
}

/// A list of objects, such as WireGuard peers: a panel per object and a button that adds one.
class ObjectListField extends StatelessWidget {
  const ObjectListField({
    super.key,
    required this.scope,
    required this.parent,
    required this.name,
    required this.element,
    required this.path,
    this.removable = true,
  });

  final FormScope scope;
  final Map<String, dynamic> parent;
  final String name;
  final SchemaNode element;
  final List<PathSegment> path;
  final bool removable;

  @override
  Widget build(BuildContext context) {
    final list = switch (parent[name]) {
      final List<dynamic> list => list,
      _ => const <dynamic>[],
    };
    final theme = Theme.of(context);
    final s = scope.t.pages.configEditor;
    void write(List<dynamic> next) {
      if (next.isEmpty && removable) {
        parent.remove(name);
      } else {
        parent[name] = next;
      }
      scope.onChanged();
    }

    String titleOf(int i, Object? item) {
      if (item is Map) {
        for (final key in const ['address', 'server', 'tag', 'name', 'protocol', 'type']) {
          if (item[key] case final String text when text.isNotEmpty) return text;
        }
      }
      return '#${i + 1}';
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: SectionCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FieldShell(
              label: scope.label(path),
              description: scope.description(path),
              isRequired: scope.isRequired(path),
              onRemove: removable && parent.containsKey(name) ? () => write(const []) : null,
            ),
            for (final (i, item) in list.indexed)
              Padding(
                padding: const EdgeInsets.only(bottom: 8, right: 8),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                titleOf(i, item),
                                style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.primary),
                              ),
                            ),
                            IconButton(
                              iconSize: 20,
                              tooltip: s.remove,
                              icon: const Icon(Icons.delete_outline_rounded),
                              onPressed: () => write([...list]..removeAt(i)),
                            ),
                          ],
                        ),
                        if (item is Map<String, dynamic> && element.kind == SchemaKind.discriminated)
                          VariantBody(
                            scope: scope,
                            node: element,
                            value: item,
                            path: path,
                            label: scope.t.pages.configEditor.kind,
                            onReplace: (map) => write([...list]..[i] = map ?? <String, dynamic>{}),
                          )
                        else if (item is Map<String, dynamic>)
                          ObjectFields(
                            scope: scope,
                            node: element,
                            value: item,
                            path: path,
                            pinned: nestedPinned[pathKey(path)] ?? const [],
                          )
                        else
                          JsonInput(value: item, onChanged: (v) => write([...list]..[i] = v), t: scope.t),
                      ],
                    ),
                  ),
                ),
              ),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                icon: const Icon(Icons.add_rounded),
                label: Text(s.addItem),
                onPressed: () => write([...list, element.defaultValue()]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
