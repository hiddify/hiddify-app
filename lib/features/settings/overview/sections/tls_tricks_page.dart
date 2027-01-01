import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/model/environment.dart';
import 'package:hiddify/core/model/optional_range.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/features/settings/widget/preference_tile.dart';
import 'package:hiddify/utils/platform_utils.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class TlsTricksPage extends HookConsumerWidget {
  const TlsTricksPage({super.key});

  String _presentFragmentPackets(TranslationsEn t, String value) => switch (value) {
    "tlshello" => t.pages.settings.tlsTricks.packetsTlsHello,
    "sni" => t.pages.settings.tlsTricks.packetsSni,
    "1-1" => t.pages.settings.tlsTricks.packets1_1,
    "1-2" => t.pages.settings.tlsTricks.packets1_2,
    "1-3" => t.pages.settings.tlsTricks.packets1_3,
    "1-4" => t.pages.settings.tlsTricks.packets1_4,
    "1-5" => t.pages.settings.tlsTricks.packets1_5,
    _ => value,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final canChangeOption = ref.watch(ConfigOptions.enableTlsFragment);
    // only a desktop core can be given the rights to send raw packets; the Mac App Store build is
    // sandboxed and never asks for root
    final rawSpoofPossible = PlatformUtils.isDesktop && Release.read() != Release.appStore;
    // fake-ttl needs no rights, but the kernel's vmsplice: Linux and Android only (hiddify-core#257)
    final fakeTtlPossible = PlatformUtils.isAndroid || PlatformUtils.isLinux;
    final storedMethod = ref.watch(ConfigOptions.tlsSpoofMethod);
    // embed needs neither, and is all iOS can send (#3212). It works on a desktop too, where it is shown
    // only when an imported settings file set it: the core then sends it
    final embedPossible =
        PlatformUtils.isIOS || (PlatformUtils.isDesktop && storedMethod == ConfigOptions.tlsSpoofEmbed);
    final spoofPossible = rawSpoofPossible || fakeTtlPossible || embedPossible;
    final spoofMethods = [
      if (rawSpoofPossible) ...ConfigOptions.tlsSpoofRawMethods,
      if (fakeTtlPossible) ConfigOptions.tlsSpoofFakeTtl,
      if (embedPossible) ConfigOptions.tlsSpoofEmbed,
    ];
    // the stored method may be one this device cannot send (the default is a raw-packet method, and a
    // phone has one method of its own): show the one that is offered, not a name missing from the list
    final spoofMethod = spoofMethods.isEmpty || spoofMethods.contains(storedMethod) ? storedMethod : spoofMethods.first;
    final fakeTtl = spoofMethod == ConfigOptions.tlsSpoofFakeTtl;
    final needsNoRights = spoofPossible && !ConfigOptions.tlsSpoofNeedsAdmin(spoofMethod);
    // an imported settings file may keep spaces around the name (the core trims them)
    final spoofSni = ref.watch(ConfigOptions.tlsSpoofSni).trim();
    return Scaffold(
      appBar: AppBar(title: Text(t.pages.settings.tlsTricks.title)),
      body: ListView(
        children: [
          SwitchListTile.adaptive(
            title: Text(t.pages.settings.tlsTricks.enable),
            value: ref.watch(ConfigOptions.enableTlsFragment),
            secondary: const Icon(Icons.content_cut_rounded),
            onChanged: ref.read(ConfigOptions.enableTlsFragment.notifier).update,
          ),
          ChoicePreferenceWidget(
            selected: ref.watch(ConfigOptions.fragmentPackets),
            preferences: ref.watch(ConfigOptions.fragmentPackets.notifier),
            choices: ConfigOptions.fragmentPacketChoices,
            title: t.pages.settings.tlsTricks.packets,
            icon: Icons.layers_rounded,
            presentChoice: (value) => _presentFragmentPackets(t, value),
            enabled: canChangeOption,
          ),
          ValuePreferenceWidget(
            value: ref.watch(ConfigOptions.tlsFragmentSize),
            preferences: ref.watch(ConfigOptions.tlsFragmentSize.notifier),
            title: t.pages.settings.tlsTricks.size,
            icon: Icons.straighten_rounded,
            inputToValue: OptionalRange.tryParse,
            presentValue: (value) => value.present(t),
            formatInputValue: (value) => value.format(),
            enabled: canChangeOption,
          ),
          ValuePreferenceWidget(
            value: ref.watch(ConfigOptions.tlsFragmentSleep),
            preferences: ref.watch(ConfigOptions.tlsFragmentSleep.notifier),
            title: t.pages.settings.tlsTricks.sleep,
            icon: Icons.snooze_rounded,
            inputToValue: OptionalRange.tryParse,
            presentValue: (value) => value.present(t),
            formatInputValue: (value) => value.format(),
            enabled: canChangeOption,
          ),
          SwitchListTile.adaptive(
            title: Text(t.pages.settings.tlsTricks.mixedSniCase.enable),
            value: ref.watch(ConfigOptions.enableTlsMixedSniCase),
            secondary: const Icon(Icons.text_fields_rounded),
            onChanged: canChangeOption ? ref.read(ConfigOptions.enableTlsMixedSniCase.notifier).update : null,
          ),
          SwitchListTile.adaptive(
            title: Text(t.pages.settings.tlsTricks.padding.enable),
            value: ref.watch(ConfigOptions.enableTlsPadding),
            secondary: const Icon(Icons.expand_rounded),
            onChanged: canChangeOption ? ref.read(ConfigOptions.enableTlsPadding.notifier).update : null,
          ),
          ValuePreferenceWidget(
            value: ref.watch(ConfigOptions.tlsPaddingSize),
            preferences: ref.watch(ConfigOptions.tlsPaddingSize.notifier),
            title: t.pages.settings.tlsTricks.padding.size,
            icon: Icons.straighten_rounded,
            inputToValue: OptionalRange.tryParse,
            presentValue: (value) => value.format(),
            formatInputValue: (value) => value.format(),
            enabled: canChangeOption,
          ),
          // SNI spoof does not hang on the fragment switch above: it is a trick of its own
          ValuePreferenceWidget(
            value: ref.watch(ConfigOptions.tlsSpoofSni),
            preferences: ref.watch(ConfigOptions.tlsSpoofSni.notifier),
            title: t.pages.settings.tlsTricks.spoof.sni,
            icon: Icons.theater_comedy_rounded,
            presentValue: (value) => value.trim().isEmpty ? t.pages.settings.tlsTricks.spoof.off : value.trim(),
            inputToValue: (input) => input.trim(),
            // the preference refuses anything else without a word: say it in the input dialog. Where
            // the spoof is impossible, a name an imported settings file set can still be cleared
            validateInput: (input) => ConfigOptions.isSpoofSni(input) && (spoofPossible || input.trim().isEmpty),
            enabled: spoofPossible || spoofSni.isNotEmpty,
          ),
          ChoicePreferenceWidget(
            selected: spoofMethod,
            preferences: ref.watch(ConfigOptions.tlsSpoofMethod.notifier),
            choices: spoofMethods.isEmpty ? ConfigOptions.tlsSpoofMethods : spoofMethods,
            title: t.pages.settings.tlsTricks.spoof.method,
            icon: Icons.alt_route_rounded,
            presentChoice: (value) => value,
            enabled: spoofPossible && spoofSni.isNotEmpty,
          ),
          ValuePreferenceWidget(
            value: ref.watch(ConfigOptions.tlsSpoofTtl),
            preferences: ref.watch(ConfigOptions.tlsSpoofTtl.notifier),
            title: t.pages.settings.tlsTricks.spoof.ttl,
            icon: Icons.route_rounded,
            // 0 is the core's default: an empty field, not a TTL of 0
            formatInputValue: (value) => value == 0 ? '' : '$value',
            inputToValue: (input) => input.isEmpty ? 0 : int.tryParse(input),
            digitsOnly: true,
            validateInput: (input) {
              final ttl = input.isEmpty ? 0 : int.tryParse(input);
              return ttl != null && ttl >= 0 && ttl <= 255;
            },
            presentValue: (value) => value == 0 ? t.pages.settings.tlsTricks.spoof.ttlDefault : "$value",
            enabled: fakeTtlPossible && fakeTtl && spoofSni.isNotEmpty,
          ),
          // with the raw-packet methods the core needs administrator/root rights, which the app never
          // has on Android or iOS. On macOS the core never asks for them (NeedAdminBgService is
          // Windows/Linux only): it has them only in VPN mode (system extension, root tunnel service).
          // fake-ttl (Linux and Android) and embed (iOS) need none
          ListTile(
            leading: Icon(needsNoRights ? Icons.info_outline_rounded : Icons.admin_panel_settings_rounded),
            subtitle: Text(
              spoofMethod == ConfigOptions.tlsSpoofEmbed && embedPossible
                  ? t.pages.settings.tlsTricks.spoof.embedInfo
                  : fakeTtl && fakeTtlPossible
                  ? t.pages.settings.tlsTricks.spoof.fakeTtlInfo
                  : !rawSpoofPossible
                  ? (fakeTtlPossible ? t.pages.settings.tlsTricks.spoof.useFakeTtl : t.pages.settings.tlsTricks.spoof.needsRoot)
                  : PlatformUtils.isMacOS
                  ? t.pages.settings.tlsTricks.spoof.needsVpnMode
                  : t.pages.settings.tlsTricks.spoof.needsAdmin,
            ),
          ),
        ],
      ),
    );
  }
}
