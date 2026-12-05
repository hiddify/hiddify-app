import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/model/region.dart';
import 'package:hiddify/features/app_based_routing/data/app_list_contribution.dart';
import 'package:hiddify/features/app_based_routing/model/per_app_proxy_mode.dart';

void main() {
  AppListContribution contribution({List<String>? added, List<String>? removed, Map<String, String>? names}) =>
      AppListContribution(
        region: Region.ir,
        mode: AppProxyMode.exclude,
        added: added ?? ['ir.b.bank', 'ir.a.shop', 'ir.b.bank'],
        removed: removed ?? ['com.x.app'],
        names: names ?? {'ir.b.bank': ' Bank ', 'ir.a.shop': 'ir.a.shop', 'com.other': 'Not listed'},
        appVersion: '5.9.15',
        build: '50915',
        os: 'android',
        osVersion: '16',
        createdAt: DateTime.utc(2026, 12, 5, 10),
      );

  test('the file carries the kind, version and sorted lists the bot reads', () {
    final json = jsonDecode(contribution().encode()) as Map<String, dynamic>;
    expect(json, {
      'kind': 'hiddify-app-list',
      'version': 1,
      'region': 'ir',
      'mode': 'exclude',
      'addedPkgs': ['ir.a.shop', 'ir.b.bank'],
      'removedPkgs': ['com.x.app'],
      // a label that is only the package name, and an app not in the lists, are left out
      'names': {'ir.b.bank': 'Bank'},
      'app': {'version': '5.9.15', 'build': '50915'},
      'os': {'name': 'android', 'version': '16'},
      'createdAt': '2026-12-05T10:00:00.000Z',
    });
  });

  test('file name and caption', () {
    final c = contribution();
    expect(c.fileName, 'hiddify-apps-ir-exclude.json');
    expect(
      c.caption(),
      '#apps App list for auto selection: ir · exclude\n2 added · 1 removed\nHiddify 5.9.15 (50915) · android 16',
    );
    expect(contribution(removed: []).caption().split('\n')[1], '2 added');
  });
}
