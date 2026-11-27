import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// What the user wrote in Report a problem and has not sent yet. The dialog is closed while the
/// problem is made to happen (detailed logging offers just that), and the text must be there when
/// they come back, even when the system closed the app meanwhile; so it is kept in the preferences.
/// The diagnostics show it only as set (app_diagnostics.dart): it goes in the sensitive part.
final reportDraftProvider = NotifierProvider<ReportDraftNotifier, String>(ReportDraftNotifier.new);

class ReportDraftNotifier extends Notifier<String> {
  static const key = 'report-draft';

  @override
  String build() => _prefs.getString(key) ?? '';

  SharedPreferences get _prefs => ref.read(sharedPreferencesProvider).requireValue;

  Future<void> update(String text) async {
    if (text == state) return;
    state = text;
    if (text.trim().isEmpty) {
      await _prefs.remove(key);
    } else {
      await _prefs.setString(key, text);
    }
  }

  /// The report went out with it: the next one starts empty.
  Future<void> clear() => update('');
}
