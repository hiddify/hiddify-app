import 'dart:convert';

import 'package:hiddify/utils/idna.dart';
import 'package:hiddify/utils/validators.dart';

typedef ProfileLink = ({String url, String name});

// TODO: test and improve
abstract class LinkParser {
  static String generateSubShareLink(String url, [String? name]) {
    final uri = Uri.tryParse(url);
    if (uri == null) return '';
    // replace keeps port and userinfo, which the Uri constructor drops
    return uri.replace(fragment: name).toString();
  }

  // protocols schemas
  static const protocols = ['hiddify', 'v2ray', 'v2rayn', 'v2rayng', 'clash', 'clashmeta', 'sing-box'];

  /// The subscription link in [link], its host in ASCII: a host in another script is fetched,
  /// stored, and shown to confirm a deep link as `xn--...`, which a look-alike letter can not hide.
  static ProfileLink? parse(String link) {
    if (simple(link) ?? deep(link) case (:final url, :final name)) return (url: normalizeUrlHost(url), name: name);
    return null;
  }

  /// Whether [link], opened with the app, adds a subscription: `hiddify://import/<link>`, and the
  /// forms of other clients, as `clash://install-config?url=<link>`. A link without a host
  /// (`hiddify:///settings/...`) is a page of the app.
  static bool isImport(String link) {
    final uri = Uri.tryParse(link);
    if (uri == null || uri.host.isEmpty) return false;
    if (uri.host == 'import') return true;
    final target = deep(link)?.url;
    return target != null && (uri.queryParameters.containsKey('url') || isUrl(target));
  }

  /// Marks a copied text may carry around a link, which are not seen and [String.trim] keeps: zero-width
  /// characters and the direction marks of right-to-left texts.
  static final _invisibleEdges = RegExp(
    r'^[\u200B-\u200F\u202A-\u202E\u2060-\u2069\uFEFF]+|[\u200B-\u200F\u202A-\u202E\u2060-\u2069\uFEFF]+$',
  );

  static final _space = RegExp(r'\s');

  /// Where one link of a list ends: a line break, or a space before the next link.
  static final _linkBreak = RegExp(r'[\r\n]+|(?<!\s)\s+(?=[^\s:/?#]+://)');

  /// The subscription links [text] is a list of, as they were written, with any space or line break between and
  /// around them; empty when anything else is in it, such as a server's link or a config. A link that differs from
  /// one before it only in its name (`#fragment`) is left out. The name may have spaces in it, up to the next link
  /// or the end of the line.
  static List<String> list(String text) {
    final links = <String, String>{};
    for (final part in text.split(_linkBreak)) {
      final link = part.trim().replaceAll(_invisibleEdges, '').trim();
      if (link.isEmpty) continue;
      final url = parse(link)?.url;
      // a space is of the link only in its name
      if (url == null || !isUrl(url) || link.split('#').first.contains(_space)) return const [];
      links.putIfAbsent(Uri.tryParse(url)?.removeFragment().toString() ?? url, () => link);
    }
    return links.values.toList();
  }

  static final _linkInName = RegExp(r'#\S*\s+(?:[^\r\n]*\s)?https?://', caseSensitive: false);

  /// Whether [list] split [text] where the link after a name may be a part of it: `https://a.com/sub#My VPN
  /// https://t.me/channel` on one line. Only the user can tell that from two links. An import link of an app is
  /// never a part of a name.
  static bool nameMayHoldLink(String text) => text.split(RegExp(r'[\r\n]+')).any(_linkInName.hasMatch);

  static ProfileLink? simple(String link) {
    if (!isUrl(link)) return null;
    final uri = Uri.parse(link.trim());
    return (url: uri.toString(), name: uri.queryParameters['name'] ?? '');
  }

  static ProfileLink? deep(String link) {
    final uri = Uri.tryParse(link.trim());
    if (uri == null || !uri.hasScheme || !uri.hasAuthority) return null;
    final queryParams = uri.queryParameters;
    switch (uri.scheme) {
      case 'hiddify':
        if (queryParams.containsKey('url')) {
          // Doc form: hiddify://install-config?url=<uri>#<name> — the name lives
          // in the fragment. Prefer an explicit `name=` param, else the fragment.
          final name = (queryParams['name']?.isNotEmpty ?? false) ? queryParams['name']! : uri.fragment;
          return (url: queryParams['url']!, name: name);
        } else if (uri.path.length < 2) {
          return null;
        } else {
          return (url: uri.path.substring(1) + (uri.hasQuery ? "?${uri.query}" : ""), name: uri.fragment);
        }
      case 'v2ray' || 'v2rayn' || 'v2rayng' || 'clash' || 'clashmeta' || 'sing-box':
        return queryParams.containsKey('url') ? (url: queryParams['url']!, name: queryParams['name'] ?? '') : null;
      default:
        return null;
    }
  }
}

String safeDecodeBase64(String str) {
  try {
    return utf8.decode(base64Decode(str));
  } catch (e) {
    return str;
  }
}
