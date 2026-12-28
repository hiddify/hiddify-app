import 'dart:io';
import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:hiddify/utils/custom_loggers.dart';
import 'package:hiddify/utils/platform_utils.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

abstract class UriUtils {
  static final loggy = infraLogger('UriUtils');

  static Future<bool> tryShareOrLaunchFile(Uri uri, {Uri? fileOrDir}) {
    if (PlatformUtils.isWindows || PlatformUtils.isLinux) {
      return tryLaunch(fileOrDir ?? uri);
    }
    return tryShareFile(uri);
  }

  static const _platform = MethodChannel('com.hiddify.app/platform');

  /// Opens [file] in the app that views [mimeType] (a browser for HTML), where the platform can:
  /// Android through its FileProvider (`open_file`; only folders listed in
  /// `res/xml/update_paths.xml`), Windows and Linux as a file link. iOS and macOS, and an Android
  /// with no app for it, get the share sheet, whose apps open it.
  static Future<bool> tryOpenFile(File file, {required String mimeType}) async {
    if (PlatformUtils.isWindows || PlatformUtils.isLinux) return tryLaunch(Uri.file(file.path));
    if (PlatformUtils.isAndroid) {
      try {
        if (await _platform.invokeMethod<bool>('open_file', {'path': file.path, 'mimeType': mimeType}) ?? false) {
          return true;
        }
        loggy.warning("no app opens [${file.path}] ($mimeType), sharing it");
      } catch (e, stackTrace) {
        loggy.warning("error opening [${file.path}]: $e", e, stackTrace);
      }
    }
    return tryShareFile(Uri.file(file.path), mimeType: mimeType);
  }

  /// [uri] as the log has it: the path and the query of a provider's page can hold the user's token.
  static String _shown(Uri uri) => '${uri.scheme}://${uri.host}';

  /// Android and iOS open [uri] without asking first: Android answers "can launch" only for apps
  /// in the manifest's queries, so a browser, Telegram or a mail app looked absent and nothing
  /// opened; iOS answers it only for schemes in Info.plist (`mailto` is not). Opening just fails
  /// when no app takes it. Desktops check first, as in [tryLaunchAppOrWeb].
  static Future<bool> tryLaunch(Uri uri, {LaunchMode mode = LaunchMode.externalApplication}) async {
    try {
      loggy.debug("launching [${_shown(uri)}]");
      if (!PlatformUtils.isAndroid && !PlatformUtils.isIOS && !await canLaunchUrl(uri)) {
        loggy.warning("can't launch [${_shown(uri)}]");
        return false;
      }
      final launched = await launchUrl(uri, mode: mode);
      if (!launched) loggy.warning("no app opened [${_shown(uri)}]");
      return launched;
    } catch (e, stackTrace) {
      loggy.warning("error launching [${_shown(uri)}]", e, stackTrace);
      return false;
    }
  }

  /// Opens [appUri] (such as `tg://`) in its app, and [webUri] when no app takes it.
  /// Android and iOS are asked to open the app link directly: iOS answers "can launch" only
  /// for schemes listed in Info.plist, and Android only for apps in the manifest's queries,
  /// while opening it just fails when no app is there. Desktops check first: Windows opens
  /// a "find an app" prompt for a scheme nothing handles instead of failing.
  static Future<bool> tryLaunchAppOrWeb(Uri appUri, Uri webUri) async {
    try {
      if (PlatformUtils.isAndroid || PlatformUtils.isIOS || await canLaunchUrl(appUri)) {
        loggy.debug("launching [${_shown(appUri)}]");
        if (await launchUrl(appUri, mode: LaunchMode.externalNonBrowserApplication)) return true;
      }
    } catch (e, stackTrace) {
      loggy.debug("no app for [${_shown(appUri)}], opening [${_shown(webUri)}]", e, stackTrace);
    }
    return tryLaunch(webUri);
  }

  /// [subject] and [text] go with the file to the app the user picks: a mail app makes them
  /// the message's subject and body.
  static Future<bool> tryShareFile(Uri uri, {String? mimeType, String? subject, String? text}) async {
    try {
      loggy.debug("sharing [$uri]");
      // the file's own path: uri.path keeps the percent-encoding, so a name with a space or a
      // non-ASCII letter pointed at a file that does not exist
      final path = uri.scheme.isEmpty || uri.isScheme('file') ? uri.toFilePath() : uri.path;
      final file = XFile(path, mimeType: mimeType);
      final result = await SharePlus.instance.share(
        ShareParams(files: [file], subject: subject, text: text, sharePositionOrigin: _shareOrigin()),
      );
      loggy.debug("share result: ${result.raw}");
      return result.status == ShareResultStatus.success;
    } catch (e, stackTrace) {
      // the error is in the message: the logs page shows only the message
      loggy.warning("error sharing file [$uri]: $e", e, stackTrace);
      return false;
    }
  }

  /// Hands [link] to the app the user picks, such as a download manager.
  static Future<bool> tryShareLink(String link) async {
    try {
      final result = await SharePlus.instance.share(ShareParams(text: link, sharePositionOrigin: _shareOrigin()));
      return result.status == ShareResultStatus.success;
    } catch (e, stackTrace) {
      loggy.warning("error sharing a link: $e", e, stackTrace);
      return false;
    }
  }

  /// Where the share sheet is anchored: the middle of the screen. iOS refuses to present the
  /// sheet without an anchor inside the view when it presents it as a popover (iPad, and
  /// iPhone on recent iOS), and the sheet is not opened from a widget here.
  static Rect? _shareOrigin() {
    if (!PlatformUtils.isIOS && !PlatformUtils.isMacOS) return null;
    final view = PlatformDispatcher.instance.implicitView;
    if (view == null) return null;
    final size = view.physicalSize / view.devicePixelRatio;
    return Rect.fromCenter(center: Offset(size.width / 2, size.height / 2), width: 2, height: 2);
  }
}
