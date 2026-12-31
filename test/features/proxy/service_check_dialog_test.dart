import 'dart:async';

import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/features/proxy/service_check/service_check_dialog.dart';
import 'package:hiddify/features/proxy/service_check/service_check_view.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

ServiceCheckResult _result(
  String id,
  ServiceCategory category,
  ServiceStatus status, {
  String region = '',
  String detail = '',
}) => ServiceCheckResult(id: id, category: category, status: status, region: region, detail: detail);

void main() {
  late StreamController<ServiceCheckReport> reports;

  Future<Translations> show(WidgetTester tester) async {
    reports = StreamController<ServiceCheckReport>();
    addTearDown(reports.close);
    final container = ProviderContainer(
      overrides: [
        translationsProvider.overrideWith((ref) => AppLocale.en.build()),
        serviceCheckProvider('proxy').overrideWith((ref) => reports.stream),
      ],
    );
    addTearDown(container.dispose);
    final t = await container.read(translationsProvider.future);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          home: Scaffold(
            body: ServiceCheckDialog(tag: 'proxy', name: 'US proxy'),
          ),
        ),
      ),
    );
    return t;
  }

  testWidgets('the report fills in as the services answer', (tester) async {
    final t = await show(tester);
    final strings = t.dialogs.serviceCheck;
    reports.add(
      ServiceCheckReport(
        tag: 'proxy',
        results: [
          _result('chatgpt', ServiceCategory.SERVICE_CATEGORY_AI, ServiceStatus.SERVICE_STATUS_CHECKING),
          _result('netflix', ServiceCategory.SERVICE_CATEGORY_STREAMING, ServiceStatus.SERVICE_STATUS_CHECKING),
        ],
      ),
    );
    await tester.pump();
    expect(find.text('ChatGPT'), findsOneWidget);
    expect(find.text(strings.categories.ai), findsOneWidget);
    expect(find.text(strings.categories.streaming), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNWidgets(2));
    // no second check while one runs
    expect(tester.widget<TextButton>(find.widgetWithText(TextButton, strings.checkAgain)).onPressed, isNull);

    reports.add(
      ServiceCheckReport(
        tag: 'proxy',
        ip: '104.28.215.142',
        done: true,
        results: [
          _result('chatgpt', ServiceCategory.SERVICE_CATEGORY_AI, ServiceStatus.SERVICE_STATUS_AVAILABLE, region: 'US'),
          _result(
            'netflix',
            ServiceCategory.SERVICE_CATEGORY_STREAMING,
            ServiceStatus.SERVICE_STATUS_PARTIAL,
            region: 'JP',
            detail: 'originals only',
          ),
        ],
      ),
    );
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text(strings.status.available), findsOneWidget);
    expect(find.text(strings.status.partial), findsOneWidget);
    expect(find.text(strings.details.originalsOnly), findsOneWidget);
    expect(find.text('US'), findsOneWidget);
    expect(find.textContaining('104.28.215.142'), findsOneWidget);
    expect(tester.widget<TextButton>(find.widgetWithText(TextButton, strings.checkAgain)).onPressed, isNotNull);
  });

  testWidgets('a service opens how it was checked, request by request', (tester) async {
    final t = await show(tester);
    final sheet = t.dialogs.serviceCheck.sheet;
    reports.add(
      ServiceCheckReport(
        tag: 'proxy',
        done: true,
        results: [
          ServiceCheckResult(
            id: 'gemini',
            category: ServiceCategory.SERVICE_CATEGORY_AI,
            status: ServiceStatus.SERVICE_STATUS_BLOCKED,
            region: 'IR',
            detail: 'not offered in this region',
            about: 'from the core',
            steps: [
              ServiceCheckStep(
                url: 'https://gemini.google.com/',
                code: 200,
                durationMs: Int64(331),
                size: Int64(946842),
                server: 'ESF',
                redirects: ['https://gemini.google.com/app'],
                found: [',2,1,200,"IRN"'],
              ),
              ServiceCheckStep(url: 'https://api.example/', error: 'connection reset'),
            ],
          ),
        ],
      ),
    );
    await tester.pump();
    await tester.tap(find.text('Gemini'));
    await tester.pumpAndSettle();

    expect(find.text(sheet.howChecked), findsOneWidget);
    expect(find.text(t.dialogs.serviceCheck.about.gemini), findsOneWidget);
    expect(find.text('GET https://gemini.google.com/'), findsOneWidget);
    expect(find.text('HTTP 200'), findsOneWidget);
    expect(find.text(sheet.time(ms: 331)), findsOneWidget);
    expect(find.text('924.7 KB'), findsOneWidget);
    expect(find.text('→ https://gemini.google.com/app'), findsOneWidget);
    expect(find.text(',2,1,200,"IRN"'), findsOneWidget);
    // the sheet lays out what is in sight
    await tester.scrollUntilVisible(
      find.text(sheet.error(error: 'connection reset')),
      200,
      scrollable: find.descendant(of: find.byType(ServiceCheckDetails), matching: find.byType(Scrollable)).first,
    );
    expect(find.text(sheet.error(error: 'connection reset')), findsOneWidget);
    expect(find.text(sheet.noAnswer), findsOneWidget);
  });

  testWidgets('Telegram tells which half works, and shows its POST', (tester) async {
    final t = await show(tester);
    final strings = t.dialogs.serviceCheck;
    final telegram = ServiceCheckResult(
      id: 'telegram',
      category: ServiceCategory.SERVICE_CATEGORY_SOCIAL,
      status: ServiceStatus.SERVICE_STATUS_PARTIAL,
      detail: 'the apps connect, but t.me does not open',
      steps: [
        ServiceCheckStep(method: 'POST', url: 'http://149.154.167.50:443/api', code: 200, found: ['resPQ']),
        ServiceCheckStep(method: 'GET', url: 'https://t.me/', error: 'connection reset'),
      ],
    );
    reports.add(ServiceCheckReport(tag: 'proxy', done: true, results: [telegram]));
    await tester.pump();
    expect(find.text(strings.details.telegramAppsOnly), findsOneWidget);
    expect(
      serviceDetail(t, "t.me opens, but Telegram's server does not answer the apps"),
      strings.details.telegramSiteOnly,
    );
    expect(serviceCheckText(t, telegram), contains('POST http://149.154.167.50:443/api → 200'));

    await tester.tap(find.text('Telegram'));
    await tester.pumpAndSettle();
    expect(find.text(strings.about.telegram), findsOneWidget);
    expect(find.text('POST http://149.154.167.50:443/api'), findsOneWidget);
  });

  testWidgets('AWS tells which half works', (tester) async {
    final t = await show(tester);
    final strings = t.dialogs.serviceCheck;
    final aws = ServiceCheckResult(
      id: 'aws',
      category: ServiceCategory.SERVICE_CATEGORY_IP_REPUTATION,
      status: ServiceStatus.SERVICE_STATUS_PARTIAL,
      detail: "aws.amazon.com opens, but the console's sign-in page does not",
    );
    reports.add(ServiceCheckReport(tag: 'proxy', done: true, results: [aws]));
    await tester.pump();
    expect(find.text(strings.details.awsSiteOnly), findsOneWidget);
    expect(
      serviceDetail(t, "the console's sign-in page opens, but aws.amazon.com does not"),
      strings.details.awsConsoleOnly,
    );

    await tester.tap(find.text('Amazon Web Services (AWS)'));
    await tester.pumpAndSettle();
    expect(find.text(strings.about.aws), findsOneWidget);
  });

  testWidgets('LinkedIn is listed by its name and tells how it is checked', (tester) async {
    final t = await show(tester);
    final linkedin = ServiceCheckResult(
      id: 'linkedin',
      category: ServiceCategory.SERVICE_CATEGORY_SOCIAL,
      status: ServiceStatus.SERVICE_STATUS_AVAILABLE,
    );
    reports.add(ServiceCheckReport(tag: 'proxy', done: true, results: [linkedin]));
    await tester.pump();
    await tester.tap(find.text('LinkedIn'));
    await tester.pumpAndSettle();
    expect(find.text(t.dialogs.serviceCheck.about.linkedin), findsOneWidget);
  });

  testWidgets("NotebookLM is listed by Google's new name and its old one", (tester) async {
    await show(tester);
    reports.add(
      ServiceCheckReport(
        tag: 'proxy',
        done: true,
        results: [
          _result(
            'notebooklm',
            ServiceCategory.SERVICE_CATEGORY_AI,
            ServiceStatus.SERVICE_STATUS_AVAILABLE,
            region: 'DE',
          ),
        ],
      ),
    );
    await tester.pump();
    expect(find.text('Gemini Notebook (NotebookLM)'), findsOneWidget);
  });

  test("a service the app does not know yet is told in the core's words", () async {
    final t = await AppLocale.en.build();
    final result = ServiceCheckResult(id: 'new_service', about: 'Opens example.com.');
    expect(serviceAbout(t, result), 'Opens example.com.');
    expect(serviceBrand(t, 'new_service').name, 'new_service');
    final text = serviceCheckText(
      t,
      ServiceCheckResult(
        id: 'grok',
        status: ServiceStatus.SERVICE_STATUS_AVAILABLE,
        region: 'FR',
        steps: [
          ServiceCheckStep(url: 'https://grok.com/', code: 200, durationMs: Int64(553), size: Int64(10), found: ['countryCode']),
        ],
      ),
    );
    expect(text, 'Grok (grok): SERVICE_STATUS_AVAILABLE FR\nGET https://grok.com/ → 200 · 553 ms · 10 B\n  found: countryCode');
  });

  testWidgets('the address the services see heads the list, and opens in full', (tester) async {
    final t = await show(tester);
    final a = t.dialogs.serviceCheck.address;
    final address = ServiceCheckAddress(
      ip: '203.0.113.10',
      countryCode: 'FR',
      country: 'France',
      region: 'Île-de-France',
      city: 'Paris',
      asn: 'AS12876',
      org: 'Scaleway SAS',
      isp: 'Scaleway SAS',
      timezone: 'Europe/Paris',
      latitude: 48.8677,
      longitude: 2.3400,
      datacenter: true,
      source: 'ipquery.io',
    );
    reports.add(
      ServiceCheckReport(
        tag: 'proxy',
        done: true,
        ip: address.ip,
        address: address,
        results: [
          _result(
            'gemini',
            ServiceCategory.SERVICE_CATEGORY_AI,
            ServiceStatus.SERVICE_STATUS_UNKNOWN,
            region: 'FR',
            detail: 'Google places the address in IR',
          ),
          _result(
            'ip_type',
            ServiceCategory.SERVICE_CATEGORY_IP_REPUTATION,
            ServiceStatus.SERVICE_STATUS_PARTIAL,
            region: 'FR',
            detail: 'datacenter · risk 0 · AS12876 Scaleway SAS',
          ),
        ],
      ),
    );
    await tester.pump();
    // at the head: the address, its place and network, and its kind
    expect(find.text('203.0.113.10'), findsOneWidget);
    expect(find.text('Paris, Île-de-France, France · Scaleway SAS'), findsOneWidget);
    expect(find.text(a.kinds.datacenter), findsOneWidget);
    // Google takes the address for a country without Gemini: the verdict is unknown, and says why
    expect(find.text(t.dialogs.serviceCheck.details.googlePlaces(country: 'IR')), findsOneWidget);
    expect(find.text(t.dialogs.serviceCheck.status.unknown), findsOneWidget);

    await tester.tap(find.text('203.0.113.10'));
    await tester.pumpAndSettle();
    final sheet = find.byType(ServiceCheckDetails);
    expect(find.descendant(of: sheet, matching: find.text('AS12876 · Scaleway SAS')), findsOneWidget);
    expect(find.descendant(of: sheet, matching: find.text('Europe/Paris')), findsOneWidget);
    expect(find.descendant(of: sheet, matching: find.text('0 / 100 · ${a.riskLow}')), findsOneWidget);
    expect(find.descendant(of: sheet, matching: find.text(a.source(source: 'ipquery.io'))), findsOneWidget);
  });

  // Android draws the app under its navigation bar, which hid the sheet's last button (#3184).
  for (final (id, opener) in [('gemini', 'Gemini'), ('ip_type', '203.0.113.10')]) {
    testWidgets("the sheet of $id scrolls its last button clear of the system's bar", (tester) async {
      // wider than a phone: the test font is, and the dialog's buttons overflow at 412
      const screen = Size(600, 915);
      const systemBar = 48.0;
      tester.view.physicalSize = screen;
      tester.view.devicePixelRatio = 1;
      tester.view.padding = const FakeViewPadding(bottom: systemBar);
      tester.view.viewPadding = const FakeViewPadding(bottom: systemBar);
      addTearDown(tester.view.reset);

      final t = await show(tester);
      reports.add(
        ServiceCheckReport(
          tag: 'proxy',
          done: true,
          address: ServiceCheckAddress(ip: '203.0.113.10', countryCode: 'FR', country: 'France', source: 'ipquery.io'),
          results: [
            ServiceCheckResult(
              id: id,
              category: ServiceCategory.SERVICE_CATEGORY_AI,
              status: ServiceStatus.SERVICE_STATUS_AVAILABLE,
              steps: [
                for (var i = 0; i < 12; i++) ServiceCheckStep(url: 'https://example.com/$i', code: 200, found: ['ok']),
              ],
            ),
          ],
        ),
      );
      await tester.pump();
      await tester.tap(find.text(opener));
      await tester.pumpAndSettle();

      final list = find.descendant(of: find.byType(ServiceCheckDetails), matching: find.byType(ListView));
      for (var i = 0; i < 6; i++) {
        await tester.drag(list, const Offset(0, -900));
        await tester.pumpAndSettle();
      }
      final report = find.ancestor(
        of: find.text(t.dialogs.serviceCheck.sheet.report),
        matching: find.bySubtype<FilledButton>(),
      );
      expect(tester.getBottomRight(report).dy, lessThanOrEqualTo(screen.height - systemBar));
    });
  }

  testWidgets('a check that cannot run says why', (tester) async {
    final t = await show(tester);
    reports.addError('the core is not running');
    await tester.pump();
    expect(find.textContaining(t.dialogs.serviceCheck.failed(error: 'the core is not running')), findsOneWidget);
  });
}
