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
  final chinese = _texts('zh-CN');

  // A text missing in Chinese is shown in English, without any error.
  test('every English text has a Simplified Chinese one', () {
    final missing = english.keys.where((key) => !chinese.containsKey(key));
    expect(missing, isEmpty, reason: 'Missing zh-CN texts: ${missing.take(20).join(', ')}');
  });

  test('Simplified Chinese texts use only the parameters of the English ones', () {
    final wrong = chinese.keys.where((key) {
      final source = english[key];
      return source != null && !_parameters(source).containsAll(_parameters(chinese[key]!));
    });
    expect(wrong, isEmpty, reason: 'Unexpected parameters: ${wrong.take(20).join(', ')}');
  });
}
