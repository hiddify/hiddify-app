import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/features/proxy/widget/upload_speed.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<List<String>> tap(WidgetTester tester, {required int upload, required int download}) async {
    final tested = <String>[];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [translationsProvider.overrideWith((ref) => AppLocale.en.buildSync())],
        child: MaterialApp(
          home: Scaffold(
            body: Center(
              child: UploadSpeedChip(
                speed: upload,
                testing: false,
                downloadSpeed: download,
                onTest: () => tested.add('upload'),
                onDownloadTest: () => tested.add('download'),
                dense: true,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byType(UploadSpeedChip));
    await tester.pump();
    return tested;
  }

  testWidgets('with both speeds shown, a tap tests both', (tester) async {
    expect(await tap(tester, upload: 6625000, download: 10750000), ['download', 'upload']);
  });

  testWidgets('with the upload alone, a tap tests the upload', (tester) async {
    expect(await tap(tester, upload: 6625000, download: 0), ['upload']);
  });

  // hiddify-app #2544: of the tests asked for, the one measured spins, the ones waiting show an
  // hourglass, and a tap does not ask again for one that waits
  Future<List<String>> show(WidgetTester tester, {required bool testing, required bool queued}) async {
    final tested = <String>[];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [translationsProvider.overrideWith((ref) => AppLocale.en.buildSync())],
        child: MaterialApp(
          home: Scaffold(
            body: Center(
              child: UploadSpeedChip(
                speed: 0,
                testing: testing,
                queued: queued,
                onTest: () => tested.add('upload'),
                onDownloadTest: () => tested.add('download'),
                dense: true,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byType(UploadSpeedChip));
    await tester.pump();
    return tested;
  }

  testWidgets('a test measured now spins', (tester) async {
    expect(await show(tester, testing: true, queued: false), isEmpty);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byType(SpeedTestQueuedIcon), findsNothing);
  });

  testWidgets('a queued test shows an hourglass, and a tap does not test again', (tester) async {
    expect(await show(tester, testing: false, queued: true), isEmpty);
    expect(find.byType(SpeedTestQueuedIcon), findsOneWidget);
    expect(find.byIcon(Icons.hourglass_empty_rounded), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });
}
