import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/features/profile/add/widgets/fix_btns.dart';

/// Since file_picker 12 the picker's static methods call the platform instance, so the test
/// records what reaches it.
class _RecordingPicker extends FilePickerPlatform {
  FileType? type;
  List<String>? allowedExtensions;

  @override
  Future<List<PlatformFile>> pickFiles({
    String? dialogTitle,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    Function(FilePickerStatus)? onFileLoading,
    int compressionQuality = 0,
    AndroidOptions androidOptions = const AndroidOptions(),
    DarwinOptions darwinOptions = const DarwinOptions(),
    WindowsOptions windowsOptions = const WindowsOptions(),
    LinuxOptions linuxOptions = const LinuxOptions(),
    WebOptions webOptions = const WebOptions(),
  }) async {
    this.type = type;
    this.allowedExtensions = allowedExtensions;
    return const [];
  }
}

void main() {
  late _RecordingPicker picker;
  setUp(() => FilePickerPlatform.instance = picker = _RecordingPicker());

  for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
    test('${platform.name} shows every file, so conf and ovpn are not grayed out', () async {
      await pickProfileFiles(platform: platform);
      expect(picker.type, FileType.any);
      expect(picker.allowedExtensions, isNull);
    });
  }

  for (final platform in [TargetPlatform.windows, TargetPlatform.macOS, TargetPlatform.linux]) {
    test('${platform.name} filters by the profile extensions', () async {
      await pickProfileFiles(platform: platform);
      expect(picker.type, FileType.custom);
      expect(picker.allowedExtensions, containsAll(['conf', 'ovpn', 'zip']));
    });
  }
}
