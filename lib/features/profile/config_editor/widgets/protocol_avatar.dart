import 'package:hiddify/features/profile/config_editor/model/config_document.dart';
import 'package:material_ui/material_ui.dart';

const _initials = {
  'shadowsocks': 'SS',
  'hysteria2': 'H2',
  'hysteria': 'HY',
  'wireguard': 'WG',
  'wireguard_legacy': 'WG',
  'awg': 'AWG',
  'warp': 'W',
  aetherType: 'AE',
  'masque': 'MQ',
  'masque-client': 'MQ',
  'shadowtls': 'ST',
  'anytls': 'AT',
  'trusttunnel': 'TT',
  'juicity': 'JU',
  'shadowquic': 'SQ',
  'gooserelay': 'GR',
  'masterdns': 'MD',
  'dnstt': 'DT',
  'openvpn-client': 'OV',
  'openconnect': 'OC',
  'ikev2-client': 'IK',
  'sstp-client': 'SP',
  'tailscale': 'TS',
};

/// A protocol's initials on a tile colored by its family, for the proxy list, the picker and the editor.
class ProtocolAvatar extends StatelessWidget {
  const ProtocolAvatar({super.key, required this.type, required this.label, this.size = 40});

  final String type;
  final String label;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (background, foreground) = switch (protocolCatalog[type]) {
      ProtocolCategory.popular => (scheme.primaryContainer, scheme.onPrimaryContainer),
      ProtocolCategory.wireguard => (scheme.tertiaryContainer, scheme.onTertiaryContainer),
      ProtocolCategory.unblock => (scheme.secondaryContainer, scheme.onSecondaryContainer),
      ProtocolCategory.dnsTunnel => (scheme.inversePrimary.withValues(alpha: .35), scheme.onSurface),
      _ => (scheme.surfaceContainerHighest, scheme.onSurfaceVariant),
    };
    final letters = label.replaceAll(RegExp('[^A-Za-z0-9]'), '');
    final initials =
        _initials[type] ??
        (letters.length < 2 ? letters.toUpperCase() : '${letters[0].toUpperCase()}${letters[1].toLowerCase()}');
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(size * .3)),
      child: Text(
        initials,
        maxLines: 1,
        style: TextStyle(
          color: foreground,
          fontWeight: FontWeight.w700,
          fontSize: size * (initials.length > 2 ? .3 : .38),
          letterSpacing: -.2,
        ),
      ),
    );
  }
}
