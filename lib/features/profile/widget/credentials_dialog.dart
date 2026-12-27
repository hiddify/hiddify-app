import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/model/constants.dart';
import 'package:hiddify/features/profile/data/profile_credentials.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// The VPN servers whose sign-in the app asks for.
enum VpnServer { openvpn, sstp, openconnect }

/// The server of an endpoint's type, as a config (`sstp-client`) or the core's proxy list (`SSTP Client`) names
/// it; null for another type.
VpnServer? vpnServerOf(String type) =>
    VpnServer.values.where((server) => type.toLowerCase().contains(server.name)).firstOrNull;

/// The title of the [CredentialsDialog] for [server].
String vpnSignInTitle(Translations t, VpnServer? server) => switch (server) {
  VpnServer.sstp => t.pages.profiles.credentials.sstpTitle,
  VpnServer.openconnect => t.pages.profiles.credentials.openconnectTitle,
  _ => t.pages.profiles.credentials.openvpnTitle,
};

/// Asks for a user name and password, for a subscription behind basic authentication or an
/// OpenVPN server; pops them, or null when cancelled. [error] is shown under the password, for
/// wrong ones; [username] fills the user name, to correct a password.
class CredentialsDialog extends HookConsumerWidget {
  const CredentialsDialog({super.key, required this.title, required this.message, this.username, this.error});

  final String title;
  final String message;
  final String? username;
  final String? error;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final p = t.pages.profiles.protection;
    final usernameController = useTextEditingController(text: username);
    final passwordController = useTextEditingController();
    final revealed = useState(false);
    void submit() {
      if (usernameController.text.isEmpty) return;
      context.pop<Credentials>((username: usernameController.text, password: passwordController.text));
    }

    return AlertDialog(
      title: Text(title),
      content: ConstrainedBox(
        constraints: AlertDialogConst.boxConstraints,
        child: AutofillGroup(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(message),
              const SizedBox(height: 12),
              TextField(
                controller: usernameController,
                autofocus: username == null,
                enableSuggestions: false,
                autocorrect: false,
                autofillHints: const [AutofillHints.username],
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(labelText: t.pages.profiles.credentials.username),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: passwordController,
                autofocus: username != null,
                obscureText: !revealed.value,
                enableSuggestions: false,
                autocorrect: false,
                autofillHints: const [AutofillHints.password],
                keyboardType: TextInputType.visiblePassword,
                onSubmitted: (_) => submit(),
                decoration: InputDecoration(
                  labelText: p.password,
                  errorText: error,
                  suffixIcon: IconButton(
                    tooltip: revealed.value ? p.hidePassword : p.showPassword,
                    icon: Icon(revealed.value ? Icons.visibility_off_rounded : Icons.visibility_rounded),
                    onPressed: () => revealed.value = !revealed.value,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(child: Text(t.common.cancel), onPressed: () => context.pop()),
        TextButton(onPressed: submit, child: Text(t.common.ok)),
      ],
    );
  }
}

/// Asks whether to trust the certificate of an OpenVPN server that the profile does not: pops
/// true to trust it. [changed] is a certificate that is not the one the user trusted before.
class TrustCertificateDialog extends ConsumerWidget {
  const TrustCertificateDialog({
    super.key,
    required this.name,
    required this.fingerprint,
    required this.changed,
    this.publicKey = false,
  });

  final String name;

  /// canonical: 64 lowercase hex digits
  final String fingerprint;
  final bool changed;

  /// Whether [fingerprint] is of the certificate's public key (OpenConnect), not of the whole certificate.
  final bool publicKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final c = t.pages.profiles.credentials;
    final theme = Theme.of(context);
    final shown = ProfileCredentials.displayFingerprint(fingerprint);
    return AlertDialog(
      icon: Icon(changed ? Icons.gpp_bad_rounded : Icons.gpp_maybe_rounded),
      title: Text(c.trustTitle),
      content: ConstrainedBox(
        constraints: AlertDialogConst.boxConstraints,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(changed ? c.trustChangedMsg(name: name) : c.trustMsg(name: name)),
            const SizedBox(height: 12),
            Text(publicKey ? c.publicKeyFingerprint : c.fingerprint, style: theme.textTheme.labelMedium),
            const SizedBox(height: 4),
            Directionality(
              textDirection: TextDirection.ltr,
              child: SelectableText(shown, style: theme.textTheme.bodySmall?.copyWith(fontFamily: 'monospace')),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(child: Text(t.common.cancel), onPressed: () => context.pop(false)),
        TextButton(child: Text(c.trust), onPressed: () => context.pop(true)),
      ],
    );
  }
}
