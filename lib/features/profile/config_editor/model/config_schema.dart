import 'dart:convert';

import 'package:hiddify/features/profile/config_editor/model/device_fields.dart';

/// The part of hiddify-sing-box's JSON schema the config editor needs: the `Outbound` and `Endpoint` defs and
/// every def they refer to (assets/config_editor/config_schema.json, made by `make config-editor-assets`).
class ConfigSchema {
  ConfigSchema._(this._defs) {
    outbounds = _variantsOf('Outbound');
    endpoints = _variantsOf('Endpoint');
  }

  factory ConfigSchema.fromJson(Map<String, dynamic> json) =>
      ConfigSchema._((json[r'$defs'] as Map? ?? const {}).cast<String, dynamic>());

  factory ConfigSchema.decode(String text) => ConfigSchema.fromJson(jsonDecode(text) as Map<String, dynamic>);

  final Map<String, dynamic> _defs;

  /// The outbound protocols by their `type`, each the object schema of that protocol.
  late final Map<String, SchemaNode> outbounds;

  /// The endpoint protocols by their `type`.
  late final Map<String, SchemaNode> endpoints;

  SchemaNode node(Map<String, dynamic> raw) => SchemaNode._(this, _resolve(raw));

  SchemaNode? def(String name) => switch (_defs[name]) {
    final Map<String, dynamic> raw => node(raw),
    _ => null,
  };

  /// The schema of the protocol [type] of [kind], or null when the core does not know it.
  SchemaNode? protocol(ConfigItemKind kind, String type) =>
      (kind == ConfigItemKind.endpoint ? endpoints : outbounds)[type];

  Map<String, dynamic> _resolve(Map<String, dynamic> raw) {
    var current = raw;
    // a ref to a ref resolves too; a loop ends after a few steps
    for (var i = 0; i < 8; i++) {
      final ref = current[r'$ref'];
      if (ref is! String || !ref.startsWith(r'#/$defs/')) return current;
      final target = _defs[ref.substring(r'#/$defs/'.length)];
      if (target is! Map<String, dynamic>) return current;
      current = target;
    }
    return current;
  }

  Map<String, SchemaNode> _variantsOf(String defName) {
    final root = def(defName);
    if (root == null) return const {};
    final result = <String, SchemaNode>{};
    void collect(SchemaNode node) {
      final options = node.oneOf.isNotEmpty ? node.oneOf : node.anyOf;
      if (options.isNotEmpty && node.properties.isEmpty) {
        // a variant may be a oneOf of its own (the outbounds the core gates behind one build tag)
        options.forEach(collect);
        return;
      }
      final type = node.properties['type']?.discriminatorValue;
      if (type != null && type != 'hinvalid') result[type] = node;
    }

    collect(root);
    return result;
  }
}

/// Whether an item of the config is an outbound or an endpoint: the two lists of the config.
enum ConfigItemKind {
  outbound('outbounds'),
  endpoint('endpoints');

  const ConfigItemKind(this.key);

  /// The config's top-level key of the list.
  final String key;
}

/// How the editor shows a value of a schema node.
enum SchemaKind {
  /// A fixed value (`const`), such as a variant's type.
  constant,
  boolean,
  string,
  integer,
  number,

  /// An object with known properties.
  object,

  /// An object whose keys are free and whose values share one schema (HTTP headers).
  map,

  /// An array of one schema.
  array,

  /// One value or a list of them (`anyOf: [X, {type: array, items: X}]`).
  listable,

  /// One of several objects picked by their `type` (V2Ray transport).
  discriminated,

  /// One of several unrelated shapes (a number or a string, a string or an object).
  union,

  /// Any JSON: the editor shows it as JSON text.
  any,
}

/// A node of the schema with its `$ref` resolved.
class SchemaNode {
  SchemaNode._(this.schema, this.raw);

  final ConfigSchema schema;
  final Map<String, dynamic> raw;

  SchemaNode _child(Object? value) => switch (value) {
    final Map<String, dynamic> map => schema.node(map),
    _ => schema.node(const {}),
  };

  String? get type => switch (raw['type']) {
    final String type => type,
    final List<dynamic> types => types.whereType<String>().where((t) => t != 'null').firstOrNull,
    _ => null,
  };

  Object? get constValue => raw['const'];

  bool get hasConst => raw.containsKey('const');

  List<Object?> get enumValues => (raw['enum'] as List?)?.cast<Object?>() ?? const [];

  List<Object?> get examples => (raw['examples'] as List?)?.cast<Object?>() ?? const [];

  String? get pattern => raw['pattern'] as String?;

  num? get minimum => raw['minimum'] as num?;

  num? get maximum => raw['maximum'] as num?;

  bool get deprecated => raw['deprecated'] == true;

  /// The kind of tag the value names (`outbound`, `dns_server`, ...), from `x-tag-reference`.
  String? get tagReference => raw['x-tag-reference'] as String?;

  /// A server address, credential, key or certificate, which a provider may encrypt (`x-sensitive`).
  bool get isSensitive => raw['x-sensitive'] == true;

  /// The fields of an object, without those the core takes out of every profile ([reachesDevice]).
  late final Map<String, SchemaNode> properties = () {
    final all = (raw['properties'] as Map?)?.cast<String, dynamic>() ?? const <String, dynamic>{};
    final nodes = {for (final MapEntry(:key, :value) in all.entries) key: _child(value)};
    return nodes..removeWhere(
      (name, node) =>
          reachesDevice(name, isSwitch: node.type == 'boolean', besideSystem: all.containsKey('system')),
    );
  }();

  List<String> get required => (raw['required'] as List?)?.cast<String>() ?? const [];

  SchemaNode? get items => raw['items'] == null ? null : _child(raw['items']);

  SchemaNode? get additionalProperties => switch (raw['additionalProperties']) {
    final Map<String, dynamic> map => schema.node(map),
    _ => null,
  };

  late final List<SchemaNode> anyOf = [for (final v in (raw['anyOf'] as List?) ?? const []) _child(v)];

  late final List<SchemaNode> oneOf = [for (final v in (raw['oneOf'] as List?) ?? const []) _child(v)];

  /// The value a variant's discriminator takes: its `const`, or the first value of its `enum`.
  String? get discriminatorValue {
    if (constValue case final String value) return value;
    return enumValues.whereType<String>().where((v) => v.isNotEmpty).firstOrNull;
  }

  /// The variants of a [SchemaKind.discriminated] node by their `type`.
  late final Map<String, SchemaNode> variants = () {
    final result = <String, SchemaNode>{};
    void collect(List<SchemaNode> options) {
      for (final option in options) {
        if (option.properties.isEmpty && (option.oneOf.isNotEmpty || option.anyOf.isNotEmpty)) {
          collect(option.oneOf.isNotEmpty ? option.oneOf : option.anyOf);
          continue;
        }
        final value = option.properties['type']?.discriminatorValue;
        if (value != null) result[value] = option;
      }
    }

    collect(oneOf.isNotEmpty ? oneOf : anyOf);
    return result;
  }();

  /// The element of a [SchemaKind.listable] node.
  SchemaNode? get listableElement {
    if (anyOf.length != 2) return null;
    final [single, list] = anyOf;
    if (list.type != 'array' || list.items == null) return null;
    return jsonEncode(single.raw) == jsonEncode(list.items!.raw) ? single : null;
  }

  late final SchemaKind kind = () {
    if (hasConst) return SchemaKind.constant;
    if (oneOf.isNotEmpty || anyOf.isNotEmpty) {
      if (listableElement != null) return SchemaKind.listable;
      final options = oneOf.isNotEmpty ? oneOf : anyOf;
      if (options.every((o) => o.type == 'object' || o.oneOf.isNotEmpty) && variants.length >= 2) {
        return SchemaKind.discriminated;
      }
      return SchemaKind.union;
    }
    switch (type) {
      case 'boolean':
        return SchemaKind.boolean;
      case 'string':
        return SchemaKind.string;
      case 'integer':
        return SchemaKind.integer;
      case 'number':
        return SchemaKind.number;
      case 'array':
        return SchemaKind.array;
      case 'object':
        if (properties.isNotEmpty) return SchemaKind.object;
        if (additionalProperties != null) return SchemaKind.map;
        return SchemaKind.any;
    }
    return SchemaKind.any;
  }();

  /// Whether the value is a single number, string or boolean that one input edits.
  bool get isScalar => switch (kind) {
    SchemaKind.boolean || SchemaKind.string || SchemaKind.integer || SchemaKind.number => true,
    _ => false,
  };

  /// A union of scalars (`MemoryBytes`: a number or a string) edited as text.
  bool get isScalarUnion => kind == SchemaKind.union && anyOf.every((o) => o.isScalar);

  /// The value a field takes when the user adds it.
  Object? defaultValue() {
    if (enumValues.isNotEmpty) return enumValues.firstWhere((v) => v != '', orElse: () => enumValues.first);
    if (examples.isNotEmpty) return examples.first;
    return switch (kind) {
      SchemaKind.constant => constValue,
      // an added switch is meant to be on: off is what leaving it out already means
      SchemaKind.boolean => true,
      SchemaKind.string => '',
      SchemaKind.integer || SchemaKind.number => minimum ?? 0,
      SchemaKind.object => <String, dynamic>{
        if (properties['enabled']?.kind == SchemaKind.boolean) 'enabled': true,
      },
      SchemaKind.map => <String, dynamic>{},
      SchemaKind.array => <dynamic>[],
      SchemaKind.listable => <dynamic>[],
      SchemaKind.discriminated => <String, dynamic>{'type': variants.keys.first},
      SchemaKind.union => (anyOf.isNotEmpty ? anyOf : oneOf).first.defaultValue(),
      SchemaKind.any => <String, dynamic>{},
    };
  }

  /// The variant of a union that fits [value] best.
  SchemaNode? unionOptionFor(Object? value) {
    final options = oneOf.isNotEmpty ? oneOf : anyOf;
    for (final option in options) {
      final fits = switch (value) {
        bool() => option.kind == SchemaKind.boolean,
        int() => option.kind == SchemaKind.integer || option.kind == SchemaKind.number,
        num() => option.kind == SchemaKind.number,
        String() => option.kind == SchemaKind.string,
        List() => option.kind == SchemaKind.array || option.kind == SchemaKind.listable,
        Map() => {SchemaKind.object, SchemaKind.map, SchemaKind.discriminated, SchemaKind.any}.contains(option.kind),
        _ => false,
      };
      if (fits) return option;
    }
    return null;
  }
}
