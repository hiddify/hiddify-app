import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/notification/in_app_notification_controller.dart';
import 'package:hiddify/features/log/overview/logs_modals.dart';

class _FailingPicker extends FilePickerPlatform {
  @override
  Future<Uri?> saveFile({
    required String fileName,
    required Uint8List bytes,
    String mimeType = 'application/octet-stream',
    String? dialogTitle,
    String? initialDirectory,
    Function(FilePickerStatus)? onFileSaving,
    WindowsOptions windowsOptions = const WindowsOptions(),
    LinuxOptions linuxOptions = const LinuxOptions(),
    WebOptions webOptions = const WebOptions(),
  }) => throw PlatformException(code: 'already_active', message: 'File picker is already active');
}

class _Notifications extends InAppNotificationController {
  final errors = <String>[];

  @override
  void showErrorToast(String message) => errors.add(message);
}

void main() {
  final t = AppLocale.en.buildSync();
  late _Notifications notifications;
  late Directory directory;

  setUp(() {
    FilePickerPlatform.instance = _FailingPicker();
    notifications = _Notifications();
    directory = Directory.systemTemp.createTempSync('save_file_as');
  });
  tearDown(() => directory.deleteSync(recursive: true));

  Future<String> failureOf(File file) async {
    expect(await saveFileAs(file, t: t, notifications: notifications, saveOnPhone: true), isFalse);
    return notifications.errors.single;
  }

  // "Could not save the file" alone told nobody why a crash report could not be saved (#3231)
  test('a failed save says what the picker answered', () async {
    final file = File('${directory.path}/hiddify-014.zip')..writeAsStringSync('zip');
    final message = await failureOf(file);
    expect(message, startsWith(t.pages.logs.fileSaveFailed));
    expect(message, contains('File picker is already active (already_active)'));
  });

  test('a failed save says that the file is gone', () async {
    expect(await failureOf(File('${directory.path}/gone.zip')), contains('No such file'));
  });
}
