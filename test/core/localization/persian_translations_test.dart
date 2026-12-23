import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The texts of a locale by their path, such as `pages.configEditor.cleanUp.title`.
Map<String, String> _texts(String locale) {
  final texts = <String, String>{};
  void collect(Map<String, dynamic> node, String prefix) {
    for (final MapEntry(:key, :value) in node.entries) {
      if (value is Map<String, dynamic>) {
        collect(value, '$prefix$key.');
      } else {
        texts['$prefix$key'] = '$value';
      }
    }
  }

  final file = File('assets/translations/$locale.i18n.json');
  collect(jsonDecode(file.readAsStringSync()) as Map<String, dynamic>, '');
  return texts;
}

Set<String> _parameters(String text) =>
    RegExp(r'\$\{?(\w+)').allMatches(text).map((match) => match.group(1)!).toSet();

void main() {
  final english = _texts('en');
  final persian = _texts('fa');

  // A text missing in Persian is shown in English, without any error.
  test('every English text has a Persian one', () {
    final missing = english.keys.where((key) {
      // Persian says one and many the same way, so "other" is enough.
      if (key.contains('(plural') && key.endsWith('.one')) return false;
      return !persian.containsKey(key);
    });
    expect(missing, isEmpty);
  });

  test('Persian texts use only the parameters of the English ones', () {
    final wrong = persian.keys.where((key) {
      final source = english[key];
      return source != null && !_parameters(source).containsAll(_parameters(persian[key]!));
    });
    expect(wrong, isEmpty);
  });
}
