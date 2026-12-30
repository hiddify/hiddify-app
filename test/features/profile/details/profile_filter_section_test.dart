import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/features/chain/model/chain_enum.dart';
import 'package:hiddify/features/profile/details/profile_filter_section.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/proxy/keep_top/keep_top.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class _KeepTop extends KeepTopNotifier {
  _KeepTop(this.answer);

  final UserOverride? answer;
  final asked = <ProfileEntity>[];

  @override
  Future<UserOverride?> edit(ProfileEntity profile, {ChainType? hop}) async {
    asked.add(profile);
    return answer;
  }
}

void main() {
  Future<(_KeepTop, List<UserOverride>)> pump(WidgetTester tester, UserOverride start, UserOverride? answer) async {
    final changes = <UserOverride>[];
    final keepTop = _KeepTop(answer);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          translationsProvider.overrideWith((ref) => AppLocale.en.buildSync()),
          keepTopNotifierProvider.overrideWith(() => keepTop),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: ProfileFilterSection(
              // not the active one: its filter is set without connecting it
              profile: ProfileEntity.local(
                id: 'p',
                active: false,
                name: 'n',
                lastUpdate: DateTime(2026),
                userOverride: start,
              ),
              onChanged: changes.add,
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Change'));
    await tester.pumpAndSettle();
    return (keepTop, changes);
  }

  testWidgets('says what runs, and hands the answer of the dialog to the page', (tester) async {
    const start = UserOverride(keepTop: 10, keepTopMaxPing: 300, dropProtocols: ['trojan'], keepCountries: ['DE']);
    final (keepTop, changes) = await pump(tester, start, start.copyWith(keepTop: 3));
    expect(find.text('Top 10 · \u2066≤ 300 ms\u2069 · − Trojan · 🇩🇪'), findsOneWidget);
    expect(keepTop.asked.single.userOverride, start);
    expect(changes, [start.copyWith(keepTop: 3)]);
  });

  testWidgets('a dismissed dialog, or one with nothing changed, changes nothing', (tester) async {
    expect((await pump(tester, const UserOverride(keepTop: 5), null)).$2, isEmpty);
    expect((await pump(tester, const UserOverride(keepTop: 5), const UserOverride(keepTop: 5))).$2, isEmpty);
  });
}
