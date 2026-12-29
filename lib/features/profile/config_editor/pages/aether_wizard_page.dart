import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:gap/gap.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/router/dialog/dialog_notifier.dart';
import 'package:hiddify/features/profile/config_editor/model/aether_settings.dart';
import 'package:hiddify/features/profile/config_editor/model/config_document.dart';
import 'package:hiddify/features/profile/config_editor/widgets/protocol_avatar.dart';
import 'package:hiddify/features/profile/config_editor/widgets/schema_fields.dart';
import 'package:hiddify/features/profile/config_editor/widgets/wizard_scaffold.dart';
import 'package:hiddify/features/proxy/keep_top/country_names.dart';
import 'package:hiddify/singbox/model/singbox_config_enum.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

enum _Step { protocol, endpoint, transport, obfuscation, security, review }

/// The wizard of a free Aether proxy (WARP over WireGuard or MASQUE), as ProxyWizardPage is for a proxy with a
/// server. Pops with its `aether://` link, which the core turns into the draft, or nothing when closed. Only what
/// the chosen protocol uses is asked.
class AetherWizardPage extends HookConsumerWidget {
  const AetherWizardPage({super.key});

  static Future<String?> open(BuildContext context) => Navigator.of(
    context,
  ).push<String>(MaterialPageRoute(fullscreenDialog: true, builder: (_) => const AetherWizardPage()));

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final s = t.pages.configEditor;
    final a = s.aether;
    final w = s.wizard;
    final warp = t.pages.settings.chain.warp;
    final state = useState(const AetherSettings());
    final settings = state.value;
    void set(AetherSettings next) => state.value = next;

    final showErrors = useState(false);
    final index = useState(0);
    final steps = [
      _Step.protocol,
      _Step.endpoint,
      if (settings.usesHttpVersion) _Step.transport,
      if (settings.usesNoise || settings.usesOpener) _Step.obfuscation,
      if (settings.protocol.outerMasque) _Step.security,
      _Step.review,
    ];
    final step = steps[index.value];
    // the fields of this step alone: Back leaves a step as it is, and what is wrong there can be corrected only there
    final valid = switch (step) {
      _Step.protocol || _Step.transport => true,
      _Step.endpoint => settings.isEndpointValid,
      _Step.obfuscation => settings.isNoiseValid,
      _Step.security => settings.isServerNameValid,
      _Step.review => settings.isValid,
    };

    Future<void> next() async {
      if (!valid) {
        showErrors.value = true;
        return;
      }
      showErrors.value = false;
      if (step != _Step.review) {
        index.value++;
        return;
      }
      final dialogs = ref.read(dialogNotifierProvider.notifier);
      if (!await dialogs.askChainConsent(ChainMode.warp)) return;
      if (settings.usesPsiphon && !await dialogs.askChainConsent(ChainMode.psiphon)) return;
      if (context.mounted) Navigator.of(context).pop(settings.link);
    }

    Widget range(String label, String value, AetherSettings Function(String) apply) => FieldShell(
      label: label,
      child: _TextInput(
        value: value,
        hint: t.common.auto,
        error: AetherSettings.isRange(value) ? null : s.invalidFormat,
        onChanged: (v) => set(apply(v)),
      ),
    );

    final (title, subtitle) = switch (step) {
      _Step.protocol => (a.protocol, a.protocolHint),
      _Step.endpoint => (warp.endpoint, a.endpointSubtitle),
      _Step.transport => (w.transportTitle, a.transportSubtitle),
      _Step.obfuscation => (a.obfuscation, a.obfuscationHint),
      _Step.security => (w.securityTitle, w.securitySubtitle),
      _Step.review => (w.reviewTitle, settings.protocol.twoHops ? a.reviewTwoSubtitle : w.reviewSubtitle),
    };
    final avatar = ProtocolAvatar(type: aetherType, label: a.title, size: 32);

    return WizardScaffold(
      title: s.newItem(protocol: a.title),
      avatar: avatar,
      index: index.value,
      total: steps.length,
      stepTitle: title,
      stepSubtitle: subtitle,
      error: showErrors.value && !valid ? s.invalidFormat : null,
      onBack: () {
        showErrors.value = false;
        index.value--;
      },
      onNext: next,
      t: t,
      children: switch (step) {
        _Step.protocol => [
          FieldShell(
            label: w.nameLabel,
            description: w.nameHint,
            child: _TextInput(
              key: const ValueKey('aether_name'),
              value: settings.name,
              onChanged: (v) => set(settings.copyWith(name: v)),
            ),
          ),
          const Gap(8),
          for (final protocol in AetherProtocol.values)
            WizardChoice(
              icon: protocol.twoHops ? Icons.layers_outlined : Icons.shield_outlined,
              title: protocol.title,
              subtitle: switch (protocol) {
                AetherProtocol.wireGuard => a.wireGuardHint,
                AetherProtocol.masque => a.masqueHint,
                _ => '',
              },
              selected: settings.protocol == protocol,
              onTap: () => set(settings.copyWith(protocol: protocol)),
            ),
        ],
        _Step.endpoint => [
          FieldShell(
            label: warp.customServer,
            description: a.endpointHint,
            child: _TextInput(
              key: const ValueKey('aether_endpoint'),
              value: settings.endpoint,
              hint: t.common.auto,
              error: AetherSettings.isEndpoint(settings.endpoint) ? null : s.invalidFormat,
              onChanged: (v) => set(settings.copyWith(endpoint: v)),
            ),
          ),
          if (settings.scans) ...[
            FieldShell(
              label: a.scan,
              description: a.scanHint,
              child: _Choice<AetherScan>(
                values: {
                  for (final scan in AetherScan.values)
                    scan: switch (scan) {
                      AetherScan.turbo => a.scanFast,
                      AetherScan.balanced => a.scanBalanced,
                      AetherScan.thorough => a.scanThorough,
                      AetherScan.stealth => a.scanStealth,
                    },
                },
                value: settings.scan,
                onChanged: (v) => set(settings.copyWith(scan: v)),
              ),
            ),
            FieldShell(
              label: a.ipVersion,
              child: _Choice<bool>(
                values: const {false: 'IPv4', true: 'IPv6'},
                value: settings.ipv6,
                onChanged: (v) => set(settings.copyWith(ipv6: v)),
              ),
            ),
          ],
        ],
        _Step.transport => [
          for (final http2 in const [false, true])
            WizardChoice(
              icon: http2 ? Icons.http_rounded : Icons.bolt_rounded,
              title: http2 ? 'HTTP/2 (TCP)' : 'HTTP/3 (UDP)',
              subtitle: http2 ? a.http2Hint : a.http3Hint,
              selected: settings.http2 == http2,
              onTap: () => set(settings.copyWith(http2: http2)),
            ),
          if (settings.countries.isNotEmpty)
            FieldShell(
              label: a.exitCountry,
              description: settings.protocol == AetherProtocol.masque
                  ? a.exitCountryPsiphonHint
                  : a.exitCountryNat64Hint,
              child: _Choice<String>(
                values: {'': t.common.auto, for (final code in settings.countries) code: countryNames[code] ?? code},
                value: settings.countries.contains(settings.country) ? settings.country : '',
                onChanged: (v) => set(settings.copyWith(country: v)),
              ),
            ),
        ],
        _Step.obfuscation => [
          if (settings.usesNoise)
            _Choice<String>(
              values: {
                '': t.common.auto,
                AetherSettings.off: a.off,
                for (final noise in AetherSettings.noises) noise: _noiseName(t, noise),
              },
              value: settings.noise,
              onChanged: (v) => set(settings.copyWith(noise: v)),
            )
          else
            _Choice<String>(
              values: {
                '': t.common.auto,
                AetherSettings.off: a.off,
                for (final opener in AetherSettings.openers)
                  opener: opener == 'stun' ? warp.noise.modes.stun : 'QUIC v2',
              },
              value: settings.opener,
              onChanged: (v) => set(settings.copyWith(opener: v)),
            ),
          if (settings.usesNoiseDetails) ...[
            const Gap(8),
            range(warp.noise.count, settings.noiseCount, (v) => settings.copyWith(noiseCount: v)),
            range(warp.noise.size, settings.noiseSize, (v) => settings.copyWith(noiseSize: v)),
            range(warp.noise.delay, settings.noiseDelay, (v) => settings.copyWith(noiseDelay: v)),
          ],
        ],
        _Step.security => [
          FieldShell(
            label: warp.masque.serverName,
            description: a.serverNameHint,
            child: _TextInput(
              key: const ValueKey('aether_sni'),
              value: settings.serverName,
              hint: t.common.auto,
              error: AetherSettings.isServerNames(settings.serverName) ? null : s.invalidFormat,
              onChanged: (v) => set(settings.copyWith(serverName: v)),
            ),
          ),
          FieldShell(
            label: warp.masque.fragment,
            trailing: Switch(value: settings.fragment, onChanged: (v) => set(settings.copyWith(fragment: v))),
          ),
        ],
        _Step.review => [_Review(settings: settings, title: a.title)],
      },
    );
  }
}

/// The proxy as the list will show it, and the link the core reads.
class _Review extends StatelessWidget {
  const _Review({required this.settings, required this.title});

  final AetherSettings settings;
  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionCard(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              ProtocolAvatar(type: aetherType, label: title, size: 48),
              const Gap(14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(settings.name.trim().isEmpty ? title : settings.name, style: theme.textTheme.titleMedium),
                    Text(
                      settings.protocol.title,
                      style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const Gap(16),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: scheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(14)),
          child: SelectableText(
            settings.link,
            textDirection: TextDirection.ltr,
            style: const TextStyle(fontFamily: 'monospace', fontFamilyFallback: ['Menlo', 'Consolas'], fontSize: 12.5),
          ),
        ),
      ],
    );
  }
}

String _noiseName(Translations t, String noise) {
  final modes = t.pages.settings.chain.warp.noise.modes;
  return switch (noise) {
    'random' => modes.random,
    'quic' => modes.quic,
    'quic-mimic' => modes.quicMimic,
    'dns' => modes.dns,
    'dns-cloudflare' => modes.dnsCloudflare,
    'sip' => modes.sip,
    'stun' => modes.stun,
    _ => noise,
  };
}

/// One of [values] (value → its name), as chips.
class _Choice<T> extends StatelessWidget {
  const _Choice({required this.values, required this.value, required this.onChanged});

  final Map<T, String> values;
  final T value;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 4,
    children: [
      for (final MapEntry(key: option, value: title) in values.entries)
        ChoiceChip(label: Text(title), selected: option == value, onSelected: (_) => onChanged(option)),
    ],
  );
}

class _TextInput extends HookWidget {
  const _TextInput({super.key, required this.value, required this.onChanged, this.hint, this.error});

  final String value;
  final ValueChanged<String> onChanged;
  final String? hint;

  /// What is wrong with [value]; an empty one has nothing wrong.
  final String? error;

  @override
  Widget build(BuildContext context) => TextField(
    controller: useTextEditingController(text: value),
    autocorrect: false,
    decoration: fieldDecoration(context, hint: hint, error: value.trim().isEmpty ? null : error),
    onChanged: onChanged,
  );
}
