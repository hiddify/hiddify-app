import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/model/region.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/features/common/qr_code_dialog.dart';
import 'package:hiddify/features/profile/protection/stealth_share.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service_provider.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Encodes as `<method>:<content>`, except compression, which is as long as [compressedLength]
/// says, and `stealth` (the look-alike letters), which is as long as [hiddenLength] says.
class _FakeCore implements HiddifyCoreService {
  _FakeCore({this.compressedLength = 4, this.hiddenLength});

  final int compressedLength;
  final int? hiddenLength;

  /// The core does not answer, or fails, when it is asked to seal with a password.
  Completer<void>? sealing;

  @override
  Future<EncodifyEncodeResponse> encodifyEncode(
    String content, {
    String method = '',
    String lang = '',
    String secret = '',
    String carrier = '',
  }) async {
    lastSecret = secret;
    carriers[method] = carrier;
    // a language the core does not have yet
    if (lang == 'zh' && method != 'compressed') return EncodifyEncodeResponse(error: 'unsupported language');
    final name = lang == 'fa' || lang == 'en' ? method : '$method-$lang';
    return EncodifyEncodeResponse(
      text: switch (method) {
        'compressed' => 'z' * compressedLength,
        'stealth' when hiddenLength != null => 'h' * hiddenLength!,
        _ => '$name:$content',
      },
    );
  }

  /// what the last disguise was asked to lock the text with: nothing, now that the opening password seals it
  String? lastSecret;

  /// the carrier text each method was last asked to hide the data in
  final carriers = <String, String>{};

  @override
  Future<ConfigEncryptResponse> configEncrypt(String content, {required String mode, String password = ''}) async {
    if (password.isNotEmpty) await sealing?.future;
    return ConfigEncryptResponse(content: mode == 'open' ? 'ENV:$password:$content' : 'henc://$mode');
  }

  /// what the core makes of a config as links
  ExportLinksResponse links = ExportLinksResponse();
  String? exported;

  @override
  Future<ExportLinksResponse> exportLinks(String content) async {
    exported = content;
    return links;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  final t = AppLocale.en.buildSync();
  final mode = t.pages.profiles.share.mode;
  const config = '{"outbounds":[]}';
  // a disguise is always of the text sealed for the app: here with no opening password
  const sealed = 'ENV::$config';

  Future<void> pump(
    WidgetTester tester,
    Widget dialog, {
    HiddifyCoreService? core,
    Map<String, Object> prefs = const {},
  }) async {
    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues(prefs);
    final container = ProviderContainer(
      overrides: [
        translationsProvider.overrideWith((ref) => t),
        hiddifyCoreServiceProvider.overrideWithValue(core ?? _FakeCore()),
      ],
    );
    addTearDown(container.dispose);
    await container.read(sharedPreferencesProvider.future);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(home: Scaffold(body: dialog)),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('the lock and disguise steps show at once; letters is the default, normal is the text as it is', (
    tester,
  ) async {
    await pump(tester, ShareProfileDialog(name: 'p', loadConfig: () async => config));
    expect(find.text(mode.lockStep), findsOneWidget);
    expect(find.text(mode.lockFields), findsOneWidget, reason: 'a JSON config can lock its secrets only');
    expect(find.text(mode.lockWhole), findsOneWidget);
    expect(find.text(mode.disguiseStep), findsOneWidget);
    expect(find.text('letters:$sealed'), findsOneWidget, reason: 'written as letters by default');
    expect(find.text(mode.openStep), findsOneWidget);
    expect(find.text(mode.openNoneDisguisedHint), findsOneWidget, reason: 'a disguise is sealed for the app anyway');

    await tester.tap(find.text(mode.disguiseNone));
    await tester.pumpAndSettle();
    expect(find.text(config), findsOneWidget, reason: 'normal with no opening password: no encryption at all');
    expect(find.text(mode.openNoneReadableHint), findsOneWidget);
    expect(find.text(mode.openStep), findsOneWidget, reason: 'the opening password is for every form');
  });

  testWidgets('an opening password seals the text before it is disguised, and the disguise has no lock of its own', (
    tester,
  ) async {
    final core = _FakeCore();
    await pump(
      tester,
      ShareProfileDialog(name: 'p', loadConfig: () async => config),
      core: core,
    );
    await tester.tap(find.text(mode.openPassword));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(find.text(mode.openPasswordHint), findsOneWidget);
    expect(find.text('letters:ENV::$config'), findsOneWidget, reason: 'empty: the app key alone seals it');
    await tester.enterText(find.byType(TextField), 'secret');
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(find.text('letters:ENV:secret:$config'), findsOneWidget);
    expect(core.lastSecret, isEmpty);

    // the device ID is this device's, ready to be replaced by the receiver's
    await tester.tap(find.text(mode.openDevice));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(find.text(mode.openDeviceHint), findsOneWidget);
    final id = tester.widget<TextField>(find.byType(TextField)).controller!.text;
    expect(id, isNotEmpty);
    expect(find.text('letters:ENV:$id:$config'), findsOneWidget);

    // after a lock, the envelope wraps the sealed config, and none no longer leaves it readable
    await tester.tap(find.text(mode.lockWhole));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(find.text('letters:ENV:$id:henc://full'), findsOneWidget);
    await tester.tap(find.text(mode.openNone).last); // the lock has a none too
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(find.text(mode.openNoneDisguisedHint), findsOneWidget);
    expect(
      find.text('letters:henc://full'),
      findsOneWidget,
      reason: 'sealed whole by the lock: not wrapped again, and marked as sealed inside the disguise',
    );
    await tester.tap(find.text(mode.disguiseNone));
    await tester.pumpAndSettle();
    expect(find.text(mode.openNoneHint), findsOneWidget);
    expect(find.text('full'), findsOneWidget, reason: 'the prefix is never shown');
  });

  // The text from before the password was set stayed, with its Copy and Send: it opens without it.
  testWidgets('while a password is typed, sealed or refused, no text without it is left to copy', (tester) async {
    for (final fails in [false, true]) {
      final core = _FakeCore()..sealing = Completer();
      await pump(
        tester,
        ShareProfileDialog(key: UniqueKey(), name: 'p', loadConfig: () async => config),
        core: core,
      );
      await tester.tap(find.text(mode.openPassword));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(find.text('letters:ENV::$config'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'secret');
      await tester.pump();
      expect(find.text('letters:ENV::$config'), findsNothing, reason: 'still typing');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('letters:ENV::$config'), findsNothing, reason: 'being sealed');
      fails ? core.sealing!.completeError('no') : core.sealing!.complete();
      await tester.pumpAndSettle();
      expect(find.text('letters:ENV::$config'), findsNothing);
      expect(find.text('letters:ENV:secret:$config'), fails ? findsNothing : findsOneWidget);
    }
  });

  testWidgets('the disguise is written in the picked language; one the core lacks is an error line, not a crash', (
    tester,
  ) async {
    // English app, region China: Chinese and English only
    await pump(
      tester,
      ShareProfileDialog(name: 'p', loadConfig: () async => config),
      prefs: {'region': 'cn'},
    );
    expect(find.text(mode.langTitle), findsOneWidget);
    expect(find.text('RU'), findsNothing, reason: 'neither the app language nor the region');
    expect(find.text('فا'), findsNothing);
    await tester.tap(find.text('EN'));
    await tester.pumpAndSettle();
    expect(find.text('letters:$sealed'), findsOneWidget);
    await tester.tap(find.text('中文'));
    await tester.pumpAndSettle();
    expect(find.text('unsupported language'), findsOneWidget);
    expect(tester.takeException(), isNull);
    // compression has no language: it still works, and its length still shows
    expect(find.text(mode.chars(n: 4)), findsOneWidget);
    await tester.tap(find.text(mode.methodNames.compressed));
    await tester.pumpAndSettle();
    expect(find.text('unsupported language'), findsNothing);
    expect(find.text(mode.langTitle), findsNothing);
  });

  testWidgets('a carrier text is written for the methods that hide in one, each its own, and sent to the core', (
    tester,
  ) async {
    final core = _FakeCore();
    await pump(
      tester,
      ShareProfileDialog(name: 'p', loadConfig: () async => config),
      core: core,
    );
    expect(find.text(mode.carrierTitle), findsNothing, reason: 'letters hide in no text');
    await tester.tap(find.text(mode.methodNames.zwc));
    await tester.pumpAndSettle();
    expect(find.text(mode.carrierTitle), findsOneWidget);
    expect(find.text(mode.carrierZwcHint), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'see you at five');
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(core.carriers['zwc'], 'see you at five');

    await tester.tap(find.text(mode.methodNames.stealth));
    await tester.pumpAndSettle();
    expect(find.text(mode.carrierStealthHint), findsOneWidget);
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, isEmpty, reason: 'its own text');
    await tester.enterText(find.byType(TextField), 'a long ordinary letter');
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(core.carriers['stealth'], 'a long ordinary letter');
    expect(core.carriers['zwc'], 'see you at five', reason: 'kept');
    for (final other in ['letters', 'mini', 'compact', 'sentence', 'compressed']) {
      expect(core.carriers[other], isEmpty, reason: '$other has no carrier');
    }

    await tester.tap(find.text(mode.methodNames.zwc));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, 'see you at five');
  });

  testWidgets('mini takes the text before its code and the text after it, as a template sent to the core', (
    tester,
  ) async {
    final core = _FakeCore();
    await pump(
      tester,
      ShareProfileDialog(name: 'p', loadConfig: () async => config),
      core: core,
    );
    await tester.tap(find.text(mode.methodNames.mini));
    await tester.pumpAndSettle();
    expect(find.text(mode.miniBefore), findsOneWidget);
    expect(find.text(mode.miniAfter), findsOneWidget);
    expect(find.text(mode.miniHint), findsOneWidget);
    expect(core.carriers['mini'], isEmpty, reason: 'both empty: the built-in sentence');

    await tester.enterText(find.byType(TextField).first, ' Your ticket is ');
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(core.carriers['mini'], 'Your ticket is {}');
    await tester.enterText(find.byType(TextField).last, 'see you');
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(core.carriers['mini'], 'Your ticket is {} see you');
    await tester.enterText(find.byType(TextField).first, '');
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(core.carriers['mini'], '{} see you');
    expect(core.carriers['zwc'], isEmpty);
    expect(core.carriers['letters'], isEmpty);

    // kept while another method is looked at
    await tester.tap(find.text(mode.methodNames.letters));
    await tester.pumpAndSettle();
    expect(find.text(mode.miniBefore), findsNothing);
    await tester.tap(find.text(mode.methodNames.mini));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(find.byType(TextField).last).controller!.text, 'see you');
  });

  test('the carrier of a method: a template for mini, the text for zwc and stealth, none for the rest', () {
    expect(carrierOf('mini', const {}), '');
    expect(carrierOf('mini', const {miniBefore: '  ', miniAfter: ''}), '');
    expect(carrierOf('mini', const {miniBefore: 'a', miniAfter: 'b'}), 'a {} b');
    expect(carrierOf('mini', const {miniBefore: 'a'}), 'a {}');
    expect(carrierOf('zwc', const {'zwc': 'x', miniBefore: 'a'}), 'x');
    expect(carrierOf('letters', const {'letters': 'x', 'zwc': 'y'}), '');
  });

  test('the disguise starts in the language of the app, else of its region, else English', () {
    expect(defaultDisguiseLang('fa', Region.other), 'fa');
    expect(defaultDisguiseLang('en', Region.ir), 'fa');
    expect(defaultDisguiseLang('ru', Region.ir), 'ru');
    expect(defaultDisguiseLang('de', Region.ru), 'ru');
    expect(defaultDisguiseLang('zh', Region.other), 'zh');
    expect(defaultDisguiseLang('en', Region.cn), 'zh');
    expect(defaultDisguiseLang('en', Region.other), 'en');
    expect(defaultDisguiseLang('tr', Region.tr), 'en');
    expect(offeredDisguiseLangs('fa', Region.ir), ['fa', 'en']);
    expect(offeredDisguiseLangs('ru', Region.cn), ['ru', 'zh', 'en']);
    expect(offeredDisguiseLangs('en', Region.ru), ['ru', 'en']);
    expect(offeredDisguiseLangs('en', Region.other), ['en'], reason: 'no choice to make: no picker');
  });

  testWidgets('invisible text gives no SMS count: the badge is crossed out and says why', (tester) async {
    await pump(
      tester,
      ShareProfileDialog(name: 'p', loadConfig: () async => config),
      core: _FakeCore(),
    );
    expect(find.byTooltip(mode.smsUnsupported), findsNothing, reason: 'letters do go by SMS');
    await tester.tap(find.text(mode.methodNames.zwc));
    await tester.pumpAndSettle();
    expect(find.byTooltip(mode.smsUnsupported), findsOneWidget);
    final sms = tester.widgetList<Text>(find.textContaining(RegExp(r'\d+ SMS'))).single;
    expect(sms.style?.decoration, TextDecoration.lineThrough);
  });

  testWidgets('a method tile says its name, its length and whether it is picked', (tester) async {
    final handle = tester.ensureSemantics();
    await pump(tester, ShareProfileDialog(name: 'p', loadConfig: () async => config));
    final letters = '${mode.methodNames.letters}, ${mode.chars(n: 'letters:$sealed'.length)}';
    expect(
      tester.getSemantics(find.bySemanticsLabel(letters)),
      isSemantics(isButton: true, isSelected: true, hasSelectedState: true, hasTapAction: true, label: letters),
    );
    final normal = '${mode.disguiseNone}, ${mode.chars(n: config.length)}';
    expect(tester.getSemantics(find.bySemanticsLabel(normal)), isSemantics(isSelected: false, hasSelectedState: true));
    handle.dispose();
  });

  testWidgets('arrow keys and Enter pick a method, as a TV remote does', (tester) async {
    await pump(tester, ShareProfileDialog(name: 'p', loadConfig: () async => config));
    // focus starts on the picked lock; the opening password is under it, then the methods
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.text(mode.methodHints.mini), findsOneWidget);
    expect(find.text('mini:$sealed'), findsOneWidget);

    // down a row, and select
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.select);
    await tester.pumpAndSettle();
    expect(find.text(mode.methodHints.zwc), findsOneWidget);
  });

  testWidgets('compression that does not shorten the text is dimmed and says so, and can still be picked', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pump(
      tester,
      ShareProfileDialog(name: 'p', loadConfig: () async => config),
      core: _FakeCore(compressedLength: config.length + 5),
    );
    expect(find.text(mode.noGain), findsOneWidget);
    final label = '${mode.methodNames.compressed}, ${mode.noGain}';
    expect(
      tester.getSemantics(find.bySemanticsLabel(label)),
      isSemantics(isButton: true, hasTapAction: true, isSelected: false, hasSelectedState: true, label: label),
    );
    await tester.tap(find.text(mode.methodNames.compressed));
    await tester.pumpAndSettle();
    expect(find.text(mode.methodHints.compressed), findsOneWidget);
    expect(find.text('z' * (config.length + 5)), findsOneWidget, reason: 'it stays picked');
    handle.dispose();
  });

  testWidgets('a method that makes far too long a text is dimmed, says so when picked, and can be picked', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    const letters = 'letters:$sealed'.length;
    await pump(
      tester,
      ShareProfileDialog(name: 'p', loadConfig: () async => config),
      core: _FakeCore(hiddenLength: letters * 4 + 1),
    );
    final label = '${mode.methodNames.stealth}, ${mode.chars(n: letters * 4 + 1)}, ${mode.tooLongForMethod}';
    expect(find.bySemanticsLabel(label), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('^${mode.methodNames.sentence}, .*${mode.tooLongForMethod}')), findsNothing);
    await tester.tap(find.text(mode.methodNames.stealth));
    await tester.pumpAndSettle();
    expect(find.text('${mode.methodHints.stealth}. ${mode.tooLongForMethod}'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('a method four times as long as letters, and no longer, is not dimmed', (tester) async {
    final handle = tester.ensureSemantics();
    const letters = 'letters:$sealed'.length;
    await pump(
      tester,
      ShareProfileDialog(name: 'p', loadConfig: () async => config),
      core: _FakeCore(hiddenLength: letters * 4),
    );
    expect(find.bySemanticsLabel('${mode.methodNames.stealth}, ${mode.chars(n: letters * 4)}'), findsOneWidget);
    handle.dispose();
  });

  group('the QR code', () {
    // a text no shorter form of which exists: not JSON, and its compression is longer
    String payload(int bytes) => 'x' * bytes;
    Future<void> pumpPlain(WidgetTester tester, String text) async {
      await pump(
        tester,
        ShareProfileDialog(name: 'p', loadConfig: () async => text),
        core: _FakeCore(compressedLength: 2 * text.length + 10),
      );
      await tester.tap(find.text(mode.disguiseNone));
      await tester.pumpAndSettle();
    }

    testWidgets('holds what fits', (tester) async {
      await pumpPlain(tester, payload(ShareProfileDialog.maxQrBytes));
      expect(find.bySemanticsLabel(mode.viewQr), findsOneWidget);
      expect(find.text(mode.tooLongForQr), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('gives way to a note for a text a byte too long, never to an error', (tester) async {
      await pumpPlain(tester, payload(ShareProfileDialog.maxQrBytes + 1));
      expect(find.bySemanticsLabel(mode.viewQr), findsNothing);
      expect(find.text(mode.tooLongForQr), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('counts bytes, not characters: Persian letters take two each', (tester) async {
      await pumpPlain(tester, 'ب' * (ShareProfileDialog.maxQrBytes ~/ 2 + 1));
      expect(find.text(mode.tooLongForQr), findsOneWidget);
    });

    testWidgets('gives way to a note far past the capacity of any code', (tester) async {
      await pumpPlain(tester, payload(20000));
      expect(find.text(mode.tooLongForQr), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('holds the text shown, so it follows the disguise; the shortest form only when that is too long', (
      tester,
    ) async {
      await pump(
        tester,
        ShareProfileDialog(name: 'p', loadConfig: () async => config),
        core: _FakeCore(hiddenLength: ShareProfileDialog.maxQrBytes + 1),
      );
      expect(find.text('letters:$sealed'), findsOneWidget);
      expect(find.bySemanticsLabel(mode.viewQr), findsOneWidget);
      expect(find.text(mode.qrShortest), findsNothing, reason: 'the code is the letters shown');
      await tester.tap(find.text(mode.methodNames.stealth));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel(mode.viewQr), findsOneWidget);
      expect(find.text(mode.qrShortest), findsOneWidget, reason: 'too long as shown: the code is the compressed form');
    });
  });

  testWidgets('compression that shortens the text can be picked', (tester) async {
    await pump(tester, ShareProfileDialog(name: 'p', loadConfig: () async => config));
    expect(find.text(mode.noGain), findsNothing);
    await tester.tap(find.text(mode.methodNames.compressed));
    await tester.pumpAndSettle();
    expect(find.text(mode.methodHints.compressed), findsOneWidget);
  });

  testWidgets('a subscription is only disguised: its content cannot be locked', (tester) async {
    await pump(tester, ShareProfileDialog(name: 'p', link: 'https://example.com/sub', loadConfig: () async => config));
    expect(find.text(mode.lockStep), findsNothing);
    expect(find.text(mode.linkOnly), findsOneWidget);
    expect(find.text(mode.openStep), findsOneWidget);
    expect(find.text(mode.disguiseStep), findsOneWidget);
    expect(find.byType(IconButton), findsOneWidget, reason: 'one row of actions: only the close button is an icon');
    expect(find.byWidgetPredicate((w) => w is Tooltip && w.message == mode.shareTextHint), findsOneWidget);
    await tester.tap(find.text(mode.disguiseNone));
    await tester.pumpAndSettle();
    expect(find.text('https://example.com/sub'), findsOneWidget);
  });

  testWidgets('an encrypted profile is only disguised', (tester) async {
    await pump(tester, ShareProfileDialog(name: 'p', loadConfig: () async => '', encryptedText: 'henc://AAAA'));
    expect(find.text(mode.lockStep), findsNothing);
    expect(find.text(mode.noLockEncrypted), findsOneWidget);
    expect(find.text(mode.openStep), findsOneWidget);
    expect(
      find.text('letters:henc://AAAA'),
      findsOneWidget,
      reason: 'already sealed: disguised as it is, still marked as sealed',
    );
    await tester.tap(find.text(mode.disguiseNone));
    await tester.pumpAndSettle();
    expect(find.text('AAAA'), findsOneWidget, reason: 'the prefix is never shown');
    expect(find.text(mode.openNoneHint), findsOneWidget, reason: 'an encrypted text cannot be read as it is');
  });

  testWidgets('base64 of a config is of its minified JSON, and not sealed for the app', (tester) async {
    const indented = '{\n  "outbounds": [\n    {"type": "direct"}\n  ]\n}';
    await pump(tester, ShareProfileDialog(name: 'p', loadConfig: () async => indented));
    await tester.tap(find.text(mode.methodNames.base64));
    await tester.pumpAndSettle();
    expect(find.text(base64Encode(utf8.encode('{"outbounds":[{"type":"direct"}]}'))), findsOneWidget);
  });

  group('as share links', () {
    final format = t.pages.profiles.share.format;
    const one = 'vless://id@192.0.2.1:443#one';
    const two = 'trojan://pw@192.0.2.2:443#two';
    final links = [ExportedLink(name: 'one', link: one), ExportedLink(name: 'two', link: two)];

    Future<_FakeCore> open(WidgetTester tester, ExportLinksResponse response) async {
      final core = _FakeCore()..links = response;
      await pump(
        tester,
        ShareProfileDialog(name: 'p', loadConfig: () async => config),
        core: core,
      );
      expect(core.exported, isNull, reason: 'a Hiddify config at first: no links are made');
      await tester.tap(find.text(format.links));
      await tester.pumpAndSettle();
      return core;
    }

    testWidgets('plain at first, for other apps, with the steps of a config', (tester) async {
      final core = await open(tester, ExportLinksResponse(links: links));
      expect(core.exported, config);
      expect(find.text('$one\n$two'), findsOneWidget);
      expect(find.text(mode.lockWhole), findsOneWidget);
      expect(find.text(mode.lockFields), findsNothing, reason: 'only a JSON has important parts');
      expect(find.text(mode.openStep), findsOneWidget);

      await tester.tap(find.text(mode.methodNames.base64));
      await tester.pumpAndSettle();
      expect(find.text(base64Encode(utf8.encode('$one\n$two'))), findsOneWidget);
      expect(find.text(mode.methodHints.base64), findsOneWidget, reason: 'it says that this is no encryption');
      expect(find.text(mode.openNoneReadableHint), findsOneWidget);

      await tester.tap(find.text(mode.methodNames.letters));
      await tester.pumpAndSettle();
      expect(find.text('letters:ENV::$one\n$two'), findsOneWidget);
    });

    testWidgets('locked or sealed, base64 is the sealed text itself', (tester) async {
      await open(tester, ExportLinksResponse(links: links));
      await tester.tap(find.text(mode.methodNames.base64));
      await tester.tap(find.text(mode.lockWhole));
      await tester.pumpAndSettle();
      expect(find.text('full'), findsOneWidget, reason: 'without its prefix, and not encoded twice');
      expect(find.text(mode.methodHints.base64), findsNothing, reason: 'this one is encryption');
    });

    testWidgets('what links do not have is told', (tester) async {
      await open(
        tester,
        ExportLinksResponse(
          links: [
            ExportedLink(name: 'one', link: one, lost: ['tls.min_version']),
          ],
          skipped: [SkippedLink(name: 'x', reason: 'shadowtls: not supported')],
          skippedLinks: 3,
        ),
      );
      expect(find.text(format.lost(options: 'tls.min_version')), findsOneWidget);
      expect(find.text(format.skipped(count: 3, reason: 'x: shadowtls: not supported')), findsOneWidget);
      expect(find.text(one), findsOneWidget);
    });

    testWidgets('a config with none says so, and has nothing to copy', (tester) async {
      await open(tester, ExportLinksResponse());
      expect(find.text(format.noLinks), findsOneWidget);
      expect(find.text(t.pages.profiles.share.copy), findsNothing);
    });

    testWidgets('a subscription, or an encrypted profile, is not offered as links', (tester) async {
      await pump(
        tester,
        ShareProfileDialog(name: 'p', link: 'https://example.com/sub', loadConfig: () async => config),
      );
      expect(find.text(format.links), findsNothing);
      expect(find.text(mode.methodNames.base64), findsNothing);
      await pump(
        tester,
        ShareProfileDialog(key: UniqueKey(), name: 'p', loadConfig: () async => '', encryptedText: 'henc://x'),
      );
      expect(find.text(format.links), findsNothing);
      expect(find.text(mode.methodNames.base64), findsNothing);
    });
  });
}
