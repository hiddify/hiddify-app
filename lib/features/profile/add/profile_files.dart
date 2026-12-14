import 'dart:typed_data';

import 'package:hiddify/features/profile/model/profile_failure.dart';

/// A file the user picked to add a profile from: its name and what it holds.
typedef ProfileFile = ({String name, Uint8List bytes});

/// What adding several [ProfileFile]s did: how many were added, and the ones that failed with
/// why, in the order they were picked. A file whose add the user cancelled is in neither.
typedef ProfileFilesResult = ({int added, List<({String name, Object error})> failed});

/// Whether [file] is a zip archive, by its name or, when the name lacks the extension (an Android
/// content:// name may be an id), by the zip signature `PK\x03\x04` its bytes start with.
bool isZipProfileFile(ProfileFile file) =>
    file.name.toLowerCase().endsWith('.zip') ||
    (file.bytes.length >= 4 &&
        file.bytes[0] == 0x50 &&
        file.bytes[1] == 0x4B &&
        file.bytes[2] == 0x03 &&
        file.bytes[3] == 0x04);

/// [file]'s name without its `.zip` extension: the name of the profile a zip becomes.
String zipProfileName(ProfileFile file) => file.name.replaceFirst(RegExp(r'\.zip$', caseSensitive: false), '');

/// Adds [files] one after another, each with [addArchive] when it is a zip and with [addText]
/// otherwise, and waits for each before the next: an add may ask the user something (a password,
/// OpenVPN credentials) and the core parses one profile at a time. A file that fails does not stop
/// the others.
Future<ProfileFilesResult> addProfileFiles(
  List<ProfileFile> files, {
  required Future<void> Function(ProfileFile file) addText,
  required Future<void> Function(ProfileFile file) addArchive,
}) async {
  var added = 0;
  final failed = <({String name, Object error})>[];
  for (final file in files) {
    try {
      await (isZipProfileFile(file) ? addArchive(file) : addText(file));
      added++;
    } on ProfileCancelByUserFailure {
      continue;
    } catch (error) {
      failed.add((name: file.name, error: error));
    }
  }
  return (added: added, failed: failed);
}
