import 'package:flutter/services.dart';
import 'package:hiddify/features/profile/config_editor/model/config_schema.dart';
import 'package:hiddify/features/profile/config_editor/model/field_docs.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

/// The core's config schema and the English docs of its fields, which the config editor builds its forms from.
class ConfigEditorData {
  const ConfigEditorData(this.schema, this.docs);

  final ConfigSchema schema;
  final FieldDocs docs;

  static const schemaAsset = 'assets/config_editor/config_schema.json';
  static const docsAsset = 'assets/config_editor/config_field_docs.json';
}

/// Loaded once: the schema and the docs do not change while the app runs.
final configEditorDataProvider = FutureProvider<ConfigEditorData>((ref) async {
  final (schemaText, docsText) = await (rootBundle.loadString(ConfigEditorData.schemaAsset), _loadDocs()).wait;
  return ConfigEditorData(ConfigSchema.decode(schemaText), docsText == null ? FieldDocs.empty : FieldDocs.decode(docsText));
});

/// The docs, or null: without them the editor still works, with labels made from the keys.
Future<String?> _loadDocs() async {
  try {
    return await rootBundle.loadString(ConfigEditorData.docsAsset);
  } catch (_) {
    return null;
  }
}
