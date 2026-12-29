import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/core/router/dialog/dialog_notifier.dart';
import 'package:hiddify/features/profile/data/profile_data_providers.dart';
import 'package:hiddify/features/profile/data/profile_repository.dart';
import 'package:hiddify/features/profile/model/download_problem.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/profile/model/profile_failure.dart';
import 'package:hiddify/features/profile/notifier/profile_notifier.dart';
import 'package:hiddify/features/profile/overview/profiles_notifier.dart';
import 'package:hiddify/features/profile/widget/download_failure_dialog.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Every update fails with [failure].
class _Repo implements ProfileRepository {
  _Repo(this.failure);
  final ProfileFailure failure;

  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName != #upsertRemote) throw UnimplementedError('${invocation.memberName}');
    return TaskEither<ProfileFailure, Unit>.left(failure);
  }
}

class _Dialogs extends DialogNotifier {
  ({ProfileEntity? gone})? failure;
  String? asked;
  bool answer = false;

  @override
  void build() {}

  @override
  Future<void> showDownloadFailure(ProfileDownloadFailure failure, {String? action, ProfileEntity? gone}) async =>
      this.failure = (gone: gone);

  @override
  Future<bool> showConfirmation({
    required String title,
    required String message,
    IconData? icon,
    String? positiveBtnTxt,
  }) async {
    asked = message;
    return answer;
  }
}

class _Profiles extends ProfilesNotifier {
  final deleted = <String>[];

  @override
  Stream<List<ProfileEntity>> build() => const Stream.empty();

  @override
  Future<void> deleteProfiles(List<ProfileEntity> profiles) async => deleted.addAll(profiles.map((p) => p.id));
}

RemoteProfileEntity _profile(String url) =>
    ProfileEntity.remote(id: 'a', active: false, name: 'My sub', url: url, lastUpdate: DateTime(2026))
        as RemoteProfileEntity;

const _notFound = ProfileFailure.download(DownloadProblem.notFound, statusCode: 404) as ProfileDownloadFailure;

void main() {
  // hiddify-app#3143
  group('an update by hand offers deleting', () {
    Future<_Dialogs> update(String url, ProfileFailure failure) async {
      TestWidgetsFlutterBinding.ensureInitialized();
      SharedPreferences.setMockInitialValues({'haptic_feedback': false});
      final dialogs = _Dialogs();
      final container = ProviderContainer(
        overrides: [
          translationsProvider.overrideWith((ref) => AppLocale.en.build()),
          profileRepositoryProvider.overrideWith((ref) => _Repo(failure)),
          dialogNotifierProvider.overrideWith(() => dialogs),
        ],
      );
      addTearDown(container.dispose);
      await container.read(sharedPreferencesProvider.future);
      await container.read(translationsProvider.future);
      await container.read(profileRepositoryProvider.future);
      final provider = updateProfileNotifierProvider('a');
      container.listen(provider, (_, _) {});
      await container.read(provider.notifier).updateProfile(_profile(url));
      return dialogs;
    }

    test('a subscription its server says is gone', () async {
      expect((await update('https://example.com/sub', _notFound)).failure!.gone?.id, 'a');
    });

    test('not one that may be well again, or a page of the network', () async {
      expect((await update('http://example.com/sub', _notFound)).failure!.gone, isNull);
      const down = ProfileFailure.download(DownloadProblem.serverError, statusCode: 503);
      expect((await update('https://example.com/sub', down)).failure!.gone, isNull);
    });
  });

  group('the dialog', () {
    late _Dialogs dialogs;
    late _Profiles profiles;
    late TranslationsEn t;

    Future<void> open(WidgetTester tester, {ProfileEntity? gone}) async {
      dialogs = _Dialogs();
      profiles = _Profiles();
      final container = ProviderContainer(
        overrides: [
          translationsProvider.overrideWith((ref) => AppLocale.en.build()),
          dialogNotifierProvider.overrideWith(() => dialogs),
          profilesNotifierProvider.overrideWith(() => profiles),
        ],
      );
      addTearDown(container.dispose);
      t = await container.read(translationsProvider.future);
      tester.view.physicalSize = const Size(412, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            home: Builder(
              builder: (context) => TextButton(
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (_) => DownloadFailureDialog(failure: _notFound, gone: gone),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
    }

    Finder dialog() => find.byType(DownloadFailureDialog);
    Finder button() => find.text(t.dialogs.confirmation.profile.delete.title);

    testWidgets('of a failed add has nothing to delete', (tester) async {
      await open(tester);
      expect(dialog(), findsOneWidget);
      expect(button(), findsNothing);
    });

    testWidgets('deletes only when confirmed, then closes', (tester) async {
      await open(tester, gone: _profile('https://example.com/sub'));

      await tester.tap(button());
      await tester.pumpAndSettle();
      expect(dialogs.asked, contains('My sub'));
      expect(profiles.deleted, isEmpty);
      expect(dialog(), findsOneWidget);

      dialogs.answer = true;
      await tester.tap(button());
      await tester.pumpAndSettle();
      expect(profiles.deleted, ['a']);
      expect(dialog(), findsNothing);
    });
  });
}
