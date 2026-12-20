import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/features/profile/details/profile_filter_section.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/proxy/keep_top/keep_top.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<List<UserOverride>> pump(WidgetTester tester, UserOverride start) async {
    final changes = <UserOverride>[];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          translationsProvider.overrideWith((ref) => AppLocale.en.buildSync()),
          profileProxyListProvider('p').overrideWith(
            (ref) => Future.value(const <ProfileProxy>[
              (tag: '🇩🇪 Berlin', type: 'vless', transport: 'tcp', security: null),
              (tag: '🇺🇸 New York', type: 'trojan', transport: 'ws', security: null),
              (tag: 'no flag', type: 'vless', transport: 'tcp', security: null),
            ]),
          ),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: StatefulBuilder(
                builder: (context, setState) => ProfileFilterSection(
                  profileId: 'p',
                  userOverride: changes.isEmpty ? start : changes.last,
                  onChanged: (value) => setState(() => changes.add(value)),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return changes;
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets("offers the profile's protocols and countries, and the chosen ones it lost", (tester) async {
    await pump(tester, const UserOverride(dropCountries: ['FR']));
    expect(find.widgetWithText(FilterChip, 'VLESS'), findsOneWidget);
    expect(find.widgetWithText(FilterChip, 'Trojan'), findsOneWidget);
    expect(find.widgetWithText(FilterChip, '🇩🇪 DE'), findsOneWidget);
    expect(find.widgetWithText(FilterChip, '🇺🇸 US'), findsOneWidget);
    expect(find.widgetWithText(FilterChip, '🇫🇷 FR'), findsOneWidget);
  });

  testWidgets('the user sets each rule of the filter, to include or exclude', (tester) async {
    final changes = await pump(tester, const UserOverride(keepTop: 5));
    await tester.enterText(find.byType(TextFormField).first, 'berlin\n\n[vip');
    await tester.pump();
    await tester.enterText(find.byType(TextFormField).at(1), 'test');
    await tester.pump();
    // protocols: remove is the default; countries: only these
    await tap(tester, find.widgetWithText(FilterChip, 'Trojan'));
    await tap(tester, find.text('Only these').last);
    await tap(tester, find.widgetWithText(FilterChip, '🇩🇪 DE'));
    await tap(tester, find.byType(Switch).first);
    await tap(tester, find.byType(Switch).last);
    final last = changes.last;
    expect(last.keepTop, 5);
    expect(last.keepNames, ['berlin', '[vip']);
    expect(last.dropNames, ['test']);
    expect(last.dropProtocols, ['trojan']);
    expect(last.keepProtocols ?? const <String>[], isEmpty);
    expect(last.keepCountries, ['DE']);
    expect(last.dropCountries ?? const <String>[], isEmpty);
    expect(last.dropInsecure, isTrue);
    expect(last.dropDuplicates, isTrue);

    // switching moves the ticked ones to the other list
    await tap(tester, find.text('Only these').first);
    expect(changes.last.keepProtocols, ['trojan']);
    expect(changes.last.dropProtocols, isEmpty);
  });
}
