import 'dart:typed_data';

import 'package:hiddify/features/profile/model/profile_failure.dart';

/// A file the user picked to add a profile from: its name and what it holds.
typedef ProfileFile = ({String name, Uint8List bytes});

/// What adding several profiles, such as [ProfileFile]s, did: how many were added, and the ones that failed with
/// why, in their order. One whose add the user cancelled is in neither.
typedef ProfilesAddResult = ({int added, List<({String name, Object error})> failed});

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

/// Adds [files] one after another ([addEach]), each with [addArchive] when it is a zip and with [addText]
/// otherwise.
Future<ProfilesAddResult> addProfileFiles(
  List<ProfileFile> files, {
  required Future<void> Function(ProfileFile file) addText,
  required Future<void> Function(ProfileFile file) addArchive,
  bool Function()? cancelled,
}) => addEach(
  files,
  nameOf: (file) => file.name,
  add: (file) => isZipProfileFile(file) ? addArchive(file) : addText(file),
  cancelled: cancelled,
);

/// Adds [items] one after another with [add], and waits for each before the next: an add may ask the user something
/// (a password, OpenVPN credentials) and the core parses one profile at a time. One that fails does not stop the
/// others. An add the user declined (its password, say) leaves out that item alone; [cancelled] tells that they
/// cancelled the whole, and no other item is added.
Future<ProfilesAddResult> addEach<T>(
  List<T> items, {
  required String Function(T item) nameOf,
  required Future<void> Function(T item) add,
  bool Function()? cancelled,
}) async {
  var added = 0;
  final failed = <({String name, Object error})>[];
  for (final item in items) {
    if (cancelled?.call() ?? false) break;
    try {
      await add(item);
      added++;
    } on ProfileCancelByUserFailure {
      continue;
    } catch (error) {
      failed.add((name: nameOf(item), error: error));
    }
  }
  return (added: added, failed: failed);
}
