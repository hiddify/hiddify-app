import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/router/dialog/dialog_notifier.dart';
import 'package:hiddify/features/connection/model/connection_failure.dart';
import 'package:hiddify/features/settings/data/app_proxy.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/features/settings/data/free_port.dart';
import 'package:hiddify/utils/custom_loggers.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:meta/meta.dart';

/// Offers another port when the core could not listen on the local proxy's port or the sharing port
/// (hiddify-app#3134). The user is asked, and the port is never moved silently: other apps and
/// devices are set up with it by hand.
///
/// A provider of its own, which watches nothing: a failed start marks the connection notifier out of
/// date, and debug builds refuse its ref until the next frame.
final localPortOfferProvider = Provider<LocalPortOffer>(LocalPortOffer.new);

class LocalPortOffer with AppLogger {
  LocalPortOffer(this._ref);

  final Ref _ref;

  static final _settings = [ConfigOptions.mixedPort, ConfigOptions.lanSharingPort];

  /// Shows [failure]. Returns the port to use instead when the user agreed to it, to be saved with
  /// [move]; null when they did not, or there is none to offer.
  Future<int?> ask(LocalPortUnavailable failure) async {
    final port = failure.port;
    final dialogs = _ref.read(dialogNotifierProvider.notifier);
    final t = _ref.read(translationsProvider).requireValue;
    final used = {for (final setting in _settings) _ref.read(setting)};
    // a port no setting holds comes from a config that runs as it is: only its author can change it
    final other = used.contains(port)
        ? await findPort({...used, _ref.read(ConfigOptions.clashApiPort), _ref.read(appProxyProvider).port})
        : null;
    if (other == null) {
      await dialogs.showCustomAlertFromErr(failure.present(t));
      return null;
    }
    final agreed = await dialogs.showConfirmation(
      title: t.errors.singbox.portUnavailable(port: port),
      message: t.errors.singbox.portUnavailableOffer(port: port, newPort: other),
      positiveBtnTxt: t.errors.singbox.usePort(port: other),
    );
    return agreed ? other : null;
  }

  /// Saves [to] in every setting that holds [from].
  Future<void> move(int from, int to) async {
    loggy.info('port $from is unavailable, the user chose $to');
    for (final setting in _settings) {
      if (_ref.read(setting) == from) await _ref.read(setting.notifier).update(to);
    }
  }

  @protected
  @visibleForTesting
  Future<int?> findPort(Set<int> except) => findFreePort(except: except);
}
