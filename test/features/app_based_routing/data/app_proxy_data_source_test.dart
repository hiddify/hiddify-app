import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/db/db.dart';
import 'package:hiddify/features/app_based_routing/data/app_proxy_data_source.dart';
import 'package:hiddify/features/app_based_routing/model/per_app_proxy_mode.dart';

void main() {
  late Db db;
  late AppProxyDao dao;

  setUp(() {
    db = Db(NativeDatabase.memory());
    dao = AppProxyDao(db);
  });
  tearDown(() => db.close());

  Future<Set<String>> active(Set<String> phonePkgs, AppProxyMode mode) async =>
      (await dao.watchActivePackages(phonePkgs: phonePkgs, mode: mode).first).toSet();

  test('a pattern line covers the installed packages under its prefix', () async {
    const installed = {'ru.a', 'ru.b.c', 'rux.z', 'com.y', 'com.x'};
    await dao.applyAutoSelection(autoList: {'ru.*', 'com.x'}, mode: AppProxyMode.exclude);
    await dao.matchAutoPatterns(phonePkgs: installed);

    expect(await active(installed, AppProxyMode.exclude), {'ru.a', 'ru.b.c', 'com.x'});
    expect(await active(installed, AppProxyMode.include), isEmpty);
  });

  test('an app installed later is covered once patterns are matched again', () async {
    await dao.applyAutoSelection(autoList: {'ru.*'}, mode: AppProxyMode.exclude);
    await dao.matchAutoPatterns(phonePkgs: {'ru.a'});

    const later = {'ru.a', 'ru.new'};
    await dao.matchAutoPatterns(phonePkgs: later);
    expect(await active(later, AppProxyMode.exclude), {'ru.a', 'ru.new'});
  });

  test('an app the user removed stays removed when the list is applied again', () async {
    const installed = {'ru.a', 'ru.b'};
    await dao.applyAutoSelection(autoList: {'ru.*'}, mode: AppProxyMode.exclude);
    await dao.matchAutoPatterns(phonePkgs: installed);
    await dao.updatePkg(pkg: 'ru.a', mode: AppProxyMode.exclude);
    expect(await active(installed, AppProxyMode.exclude), {'ru.b'});

    await dao.applyAutoSelection(autoList: {'ru.*'}, mode: AppProxyMode.exclude);
    await dao.matchAutoPatterns(phonePkgs: installed);
    expect(await active(installed, AppProxyMode.exclude), {'ru.b'});
  });

  test('clearing auto selection removes the pattern and what it covered', () async {
    const installed = {'ru.a'};
    await dao.applyAutoSelection(autoList: {'ru.*'}, mode: AppProxyMode.exclude);
    await dao.matchAutoPatterns(phonePkgs: installed);
    await dao.clearAutoSelected(mode: AppProxyMode.exclude);

    await dao.matchAutoPatterns(phonePkgs: {'ru.a', 'ru.new'});
    expect(await active({'ru.a', 'ru.new'}, AppProxyMode.exclude), isEmpty);
  });

  test('autoPatternMatches', () {
    expect(autoPatternMatches('ru.*', 'ru.rostel'), isTrue);
    expect(autoPatternMatches('ru.*', 'rux.a'), isFalse);
    expect(autoPatternMatches('ru.*', 'ru'), isFalse);
    expect(autoPatternMatches('com.x', 'com.x'), isFalse);
  });
}
