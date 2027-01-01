import 'dart:convert';

import 'package:hiddify/core/utils/preferences_utils.dart';

/// The servers of people who share their connection (hiddify-core v2/panel), which the user chose to trust: nobody signs
/// the certificate of such a server, so the app remembers its key instead, and takes no other one
/// from that address.
abstract class TrustedServers {
  /// The SHA-256 (hex) of each server's public key, by its host and port.
  static final keys = PreferencesNotifier.create<Map<String, String>, String>(
    "trusted-servers",
    const {},
    mapFrom: (value) => (jsonDecode(value) as Map).cast<String, String>(),
    mapTo: jsonEncode,
  );

  static final _sharePath = RegExp(r'^/share/[A-Za-z0-9_-]{22}$');

  /// The host and port of [url] when it is a person's share link, null for any other: for a
  /// provider's subscription, a certificate that is not valid is never the user's to accept.
  static String? serverOf(String url) {
    final uri = Uri.tryParse(url.trim());
    if (uri == null || uri.scheme != 'https' || !_sharePath.hasMatch(uri.path)) return null;
    return '${uri.host}:${uri.port}';
  }

  /// The start of a key in groups of four, for two people to compare.
  static String code(String key) {
    final start = key.length < 16 ? key : key.substring(0, 16);
    return [
      for (var i = 0; i < start.length; i += 4) start.substring(i, (i + 4).clamp(0, start.length)),
    ].join(' ').toUpperCase();
  }
}
