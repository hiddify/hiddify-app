import 'dart:io';

import 'package:hiddify/features/profile/data/profile_data_providers.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

/// How a profile's config is encrypted with the app key (hiddify-core v2/confenc).
enum ProfileProtection {
  /// a plain config
  none,

  /// sensitive values are `enc:` strings; the rest can be read and edited
  fields,

  /// the whole config is encrypted: it can be run, not read, edited or shared as a config
  full,
}

/// Starts a config or subscription link encrypted with the app key.
const encryptedConfigPrefix = 'henc://';

/// What [encryptedConfigPrefix] was before; texts made then still start with it.
const legacyEncryptedConfigPrefix = 'hiddify-enc:';

/// Whether [text] starts with [encryptedConfigPrefix] or [legacyEncryptedConfigPrefix].
bool hasEncryptedConfigPrefix(String text) =>
    text.startsWith(encryptedConfigPrefix) || text.startsWith(legacyEncryptedConfigPrefix);

/// Starts an encrypted value in a fields-encrypted config.
const encryptedFieldPrefix = 'enc:';

/// Whether [url] is a subscription link encrypted with the app key: the core opens it, the app
/// never shows it.
bool isEncryptedLink(String url) => hasEncryptedConfigPrefix(url.trimLeft());

/// How a stored profile config is protected, from its text: the core stores a fully encrypted
/// profile as the `henc://` text it came as, and a fields-encrypted one with its `_enc` key.
ProfileProtection protectionOfContent(String content) {
  for (final line in content.split('\n')) {
    final l = line.trim();
    if (l.isEmpty || l.startsWith('#') || l.startsWith('//')) continue;
    if (hasEncryptedConfigPrefix(l)) return ProfileProtection.full;
    break;
  }
  final head = content.trimLeft();
  if (head.startsWith('{') && head.contains('"_enc"')) return ProfileProtection.fields;
  return ProfileProtection.none;
}

/// What the user may do with a profile, by its protection.
class ProfileLock {
  const ProfileLock({this.content = ProfileProtection.none, this.linkHidden = false});

  static const open = ProfileLock();

  final ProfileProtection content;

  /// the subscription link is encrypted: it is never shown or shared, except as the encrypted
  /// text it came as
  final bool linkHidden;

  bool get isProtected => content != ProfileProtection.none || linkHidden;

  /// the config editor may open (a fields-encrypted config keeps its secrets locked in it)
  bool get canEdit => content != ProfileProtection.full;

  /// the config, its proxies and the plain link may be shared or copied
  bool get canShareConfig => !isProtected;
}

/// The lock of [profile], read from its stored config.
final profileLockProvider = FutureProvider.autoDispose.family<ProfileLock, ProfileEntity>((ref, profile) async {
  final linkHidden = profile is RemoteProfileEntity && isEncryptedLink(profile.url);
  var content = ProfileProtection.none;
  try {
    final file = ref.watch(profilePathResolverProvider).file(profile.id);
    if (await file.exists()) content = protectionOfContent(await _head(file));
  } catch (_) {}
  return ProfileLock(content: content, linkHidden: linkHidden);
});

/// The start of a config file, enough to tell its protection.
Future<String> _head(File file) async {
  final raf = await file.open();
  try {
    final bytes = await raf.read(64 * 1024);
    return String.fromCharCodes(bytes);
  } finally {
    await raf.close();
  }
}
