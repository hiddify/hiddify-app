import 'dart:convert';
import 'dart:io';

import 'package:hiddify/features/profile/data/profile_data_providers.dart';
import 'package:hiddify/features/profile/data/profile_path_resolver.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:path/path.dart' as p;

/// The certificate authorities each profile's OpenVPN and SSTP endpoints stopped using when the
/// user trusted their server's certificate, as digests by endpoint tag
/// ([ProfileCredentials.ovpnCasReplaced]). An update of the subscription carries the trust only
/// while the server still sends the same one ([ProfileCredentials.carryOvpnEdits]).
///
/// One file beside the profile's config, `<id>.ovpn-trust`: not `.json`, which the salvage of a
/// broken database would take for a profile. The config itself can hold nothing the core does not
/// read.
class OvpnTrustStore {
  const OvpnTrustStore(this._paths);

  final ProfilePathResolver _paths;

  File _file(String id) => File(p.join(_paths.directory.path, '$id.ovpn-trust'));

  /// What is kept for profile [id]; nothing when there is no file or it can not be read.
  Future<Map<String, String>> read(String id) async {
    try {
      final file = _file(id);
      if (!await file.exists()) return const {};
      final decoded = jsonDecode(await file.readAsString());
      if (decoded is! Map) return const {};
      return {
        for (final MapEntry(:key, :value) in decoded.entries)
          if (key is String && value is String) key: value,
      };
    } on Object {
      return const {};
    }
  }

  /// Keeps [digests] for profile [id], in place of what was kept; none removes the file.
  Future<void> write(String id, Map<String, String> digests) async {
    final file = _file(id);
    if (digests.isEmpty) return delete(id);
    await file.writeAsString(jsonEncode(digests), flush: true);
  }

  /// Adds [digests] to what is kept for profile [id].
  Future<void> add(String id, Map<String, String> digests) async {
    if (digests.isEmpty) return;
    await write(id, {...await read(id), ...digests});
  }

  /// Forgets profile [id] (deleted).
  Future<void> delete(String id) async {
    final file = _file(id);
    if (await file.exists()) await file.delete();
  }
}

final ovpnTrustStoreProvider = Provider<OvpnTrustStore>(
  (ref) => OvpnTrustStore(ref.watch(profilePathResolverProvider)),
);
