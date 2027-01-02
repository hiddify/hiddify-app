import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/logger/logger_setup.dart';
import 'package:hiddify/core/logger/ring/log_ring.dart';
import 'package:hiddify/core/logger/sinks/file_sink.dart';
import 'package:hiddify/core/notification/in_app_notification_controller.dart';
import 'package:hiddify/core/router/bottom_sheets/bottom_sheets_notifier.dart';
import 'package:hiddify/core/router/dialog/dialog_notifier.dart';
import 'package:hiddify/core/router/go_router/go_router_notifier.dart';
import 'package:hiddify/features/log/data/log_data_providers.dart';
import 'package:hiddify/features/log/data/log_path_resolver.dart';
import 'package:hiddify/features/log/overview/download_to_phone_dialog.dart';
import 'package:hiddify/features/log/overview/logs_overview_notifier.dart';
import 'package:hiddify/features/log/overview/logs_page.dart';
import 'package:hiddify/features/profile/add/phone_import/phone_import_notifier.dart';
import 'package:hiddify/utils/custom_loggers.dart';
import 'package:hiddify/utils/platform_utils.dart';
import 'package:hiddify/utils/uri_utils.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:logging/logging.dart';
import 'package:material_ui/material_ui.dart';

/// These are top level functions, so there is no instance for a mixin to take
/// a name from — the factory is how the project names a logger without building
/// one directly.
final _log = appLogger('LogsShare');

/// Step one: what to share at all.
///
/// The in-memory history is offered everywhere and can be filtered. A file is
/// listed only when it exists and has something in it — the app keeps one, and
/// the core writes its own two beside it.
class LogsShareModal extends ConsumerWidget {
  const LogsShareModal({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final paths = ref.watch(logPathResolverProvider);
    final notifications = ref.watch(inAppNotificationControllerProvider);

    final crash = paths.coreCrashFile();

    final files = <(String, String, File)>[
      (t.pages.logs.errorLog, t.pages.logs.errorLogMsg, paths.appFile()),
      (t.pages.logs.coreLog, t.pages.logs.coreLogMsg, paths.coreFile()),
      // Absent until the core actually crashes, which is the point of it.
      if (crash != null) (t.pages.logs.coreCrash, t.pages.logs.coreCrashMsg, crash),
    ].where(_worthOffering).toList();

    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 8),
          ListTile(
            leading: const Icon(Icons.history_rounded),
            title: Text(t.pages.logs.recentLogs),
            subtitle: Text(t.pages.logs.recentLogsMsg),
            onTap: () {
              Navigator.of(context).pop();
              ref.read(bottomSheetsNotifierProvider.notifier).showLogsRecent();
            },
          ),
          for (final (title, subtitle, file) in files)
            ListTile(
              leading: const Icon(Icons.description_outlined),
              title: Text(title),
              subtitle: Text(subtitle),
              onTap: () async {
                Navigator.of(context).pop();
                await saveFileAs(file, t: t, notifications: notifications);
              },
            ),
          // everything at once, as the crash dialog sends it: reports, logs, goroutines, the app's
          // state and the config without servers or secrets, sent to the developers or saved
          ListTile(
            leading: const Icon(Icons.folder_zip_outlined),
            title: Text(t.pages.logs.diagnostics),
            subtitle: Text(t.pages.logs.diagnosticsMsg),
            onTap: () async {
              Navigator.of(context).pop();
              await ref.read(dialogNotifierProvider.notifier).showReportProblem();
            },
          ),
        ],
      ),
    );
  }
}

/// A file nobody has written to is not worth a row: sharing it would hand over
/// an empty file and read as if the log were lost.
bool _worthOffering((String, String, File) entry) {
  final file = entry.$3;
  return file.existsSync() && file.lengthSync() > 0;
}

/// Step two, in-memory branch: adjust the filters, then copy or export.
///
/// It opens on whatever the page is already filtered by, so the common case —
/// "share what I am looking at" — needs no adjusting at all. The search text
/// comes along silently rather than as a fourth control: it is already visible
/// on the page behind the sheet.
class LogsRecentModal extends ConsumerStatefulWidget {
  const LogsRecentModal({super.key});

  @override
  ConsumerState<LogsRecentModal> createState() => _LogsRecentModalState();
}

class _LogsRecentModalState extends ConsumerState<LogsRecentModal> {
  LogCategory? _category;
  late Level _minLevel;
  late final String _text;

  @override
  void initState() {
    super.initState();
    final pageState = ref.read(logsOverviewNotifierProvider);
    _category = pageState.category;
    _minLevel = pageState.minLevel;
    _text = pageState.text;
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(translationsProvider).requireValue;
    final paths = ref.watch(logPathResolverProvider);
    final notifications = ref.watch(inAppNotificationControllerProvider);
    final matches = logRing.view(minLevel: _minLevel, category: _category, text: _text);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 20, 4, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(t.pages.logs.recentLogs, style: Theme.of(context).textTheme.titleMedium),
            ),
            LogFilterBar(
              category: _category,
              minLevel: _minLevel,
              onCategory: (value) => setState(() => _category = value),
              onLevel: (value) => setState(() => _minLevel = value),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(t.pages.logs.linesMatch(count: matches.length), style: Theme.of(context).textTheme.labelMedium),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      FilledButton.icon(
                        onPressed: () async {
                          Navigator.of(context).pop();
                          await _copyLines(matches, t: t, notifications: notifications);
                        },
                        icon: const Icon(Icons.copy_rounded, size: 18),
                        label: Text(t.common.addToClipboard),
                      ),
                      const SizedBox(width: 10),
                      OutlinedButton.icon(
                        onPressed: () async {
                          Navigator.of(context).pop();
                          await _exportLines(matches, t: t, notifications: notifications, paths: paths);
                        },
                        icon: const Icon(Icons.vertical_align_bottom_rounded, size: 18),
                        label: Text(t.pages.logs.exportToFile),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A long history can exceed what the platform clipboard accepts — Android
/// throws rather than truncating — so the failure points at the export button
/// instead of leaving the user with nothing.
Future<void> _copyLines(
  List<LogRecord> records, {
  required Translations t,
  required InAppNotificationController notifications,
}) async {
  final text = records.map(formatRecord).join('\n');

  try {
    await Clipboard.setData(ClipboardData(text: text));
    notifications.showSuccessToast(t.common.msg.export.clipboard.success);
  } catch (e, stack) {
    _log.error('copying logs failed', e, stack);
    notifications.showErrorToast(t.common.msg.export.clipboard.contentTooLarge);
  }
}

Future<void> _exportLines(
  List<LogRecord> records, {
  required Translations t,
  required InAppNotificationController notifications,
  required LogPathResolver paths,
}) async {
  final target = paths.appExportFile();

  await writeLinesToFile(target.path, records.map(formatRecord));
  await saveFileAs(target, t: t, notifications: notifications);
}

/// Desktop gets a save dialog; a phone gets the share sheet, or with [saveOnPhone] the system's
/// save dialog (Android's "save to" picker, iOS Files) for a page that also has a share or open
/// button; a TV a QR code (DownloadToPhoneDialog), which is what "save this somewhere" means there.
/// Whether the file was saved (or shared): false when the save dialog was closed or the copy failed.
Future<bool> saveFileAs(
  File file, {
  required Translations t,
  required InAppNotificationController notifications,
  bool saveOnPhone = false,
  String mimeType = 'application/octet-stream',
}) async {
  // a TV has no share sheet to speak of: a phone on the same Wi-Fi downloads it from a QR code
  if (await isAndroidTelevision()) {
    final context = rootNavKey.currentContext;
    if (context == null || !context.mounted) return false;
    return await Navigator.of(context).push<bool>(
          DialogRoute(
            context: context,
            builder: (_) => DownloadToPhoneDialog(file: file),
          ),
        ) ??
        false;
  }
  if (!PlatformUtils.isDesktop && !saveOnPhone) {
    return UriUtils.tryShareOrLaunchFile(Uri.parse(file.path));
  }

  // Since file_picker 12 saveFile writes the bytes itself, on every platform, and a cancelled
  // dialog gives null. The type names the file's extension in Android's picker.
  try {
    final saved = await FilePicker.saveFile(
      fileName: file.uri.pathSegments.last,
      bytes: await file.readAsBytes(),
      mimeType: mimeType,
    );
    if (saved == null) return false;
    notifications.showSuccessToast(t.pages.logs.fileSaved);
    return true;
  } catch (e, stack) {
    _log.error('saving logs failed', e, stack);
    // the reason too: when it is the report of a crash that can not be saved, a picture of this message is
    // all that reaches us
    notifications.showErrorToast('${t.pages.logs.fileSaveFailed}\n${saveFailureReason(e)}');
    return false;
  }
}

/// Why [FilePicker.saveFile], or reading the file for it, failed, in the system's words.
@visibleForTesting
String saveFailureReason(Object error) => switch (error) {
  PlatformException(:final code, :final message?) when message.isNotEmpty => '$message ($code)',
  PlatformException(:final code) => code,
  FileSystemException(:final message, :final osError) => osError?.message ?? message,
  _ => '$error',
};
