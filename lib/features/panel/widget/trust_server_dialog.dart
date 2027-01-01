import 'package:flutter/services.dart';
import 'package:gap/gap.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/features/panel/data/trusted_servers.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Asks, once for a server, whether its key is trusted. Pops true when it is.
class TrustServerDialog extends ConsumerWidget {
  const TrustServerDialog({super.key, required this.host, required this.certificateKey, this.changed = false});

  final String host;
  final String certificateKey;

  /// Another key of this server was trusted before: somebody else may be answering.
  final bool changed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final text = t.pages.settings.panel.trust;
    return AlertDialog(
      icon: changed
          ? Icon(Icons.gpp_maybe_rounded, size: 32, color: Theme.of(context).colorScheme.error)
          : const Icon(Icons.handshake_rounded, size: 32),
      title: Text(text.title, textAlign: TextAlign.center),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                changed ? t.pages.profiles.credentials.trustChangedMsg(name: host) : text.message(host: host),
                textAlign: TextAlign.center,
              ),
              const Gap(20),
              SecurityCode(certificateKey: certificateKey),
            ],
          ),
        ),
      ),
      actionsAlignment: MainAxisAlignment.center,
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(t.common.cancel)),
        FilledButton(
          onPressed: () {
            HapticFeedback.lightImpact();
            Navigator.of(context).pop(true);
          },
          child: Text(text.accept),
        ),
      ],
    );
  }
}

/// The code both people see: who shares on the QR code's sheet, who joins on the question.
class SecurityCode extends ConsumerWidget {
  const SecurityCode({super.key, required this.certificateKey});

  final String certificateKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.verified_user_outlined, size: 14, color: theme.colorScheme.onSurfaceVariant),
              const Gap(6),
              Text(
                t.pages.settings.panel.securityCode,
                style: theme.textTheme.labelMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            ],
          ),
          const Gap(2),
          Directionality(
            textDirection: TextDirection.ltr,
            child: Text(
              TrustedServers.code(certificateKey),
              style: theme.textTheme.titleMedium?.copyWith(fontFamily: 'monospace', letterSpacing: 1.2),
            ),
          ),
        ],
      ),
    );
  }
}
