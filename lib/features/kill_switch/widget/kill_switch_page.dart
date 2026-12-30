import 'package:flutter/services.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/features/kill_switch/data/kill_switch_firewall.dart';
import 'package:hiddify/features/kill_switch/widget/kill_switch_controls.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service_provider.dart';
import 'package:hiddify/utils/utils.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// The kill switch's row in the settings: its shield, and whether it is on.
class KillSwitchSection extends ConsumerWidget {
  const KillSwitchSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final k = ref.watch(translationsProvider).requireValue.pages.killSwitch;
    final on = ref.watch(ConfigOptions.killSwitch);
    final theme = Theme.of(context);
    // the glyph is 24 and has no disc, as the other rows' icons, so it looks as big as theirs and
    // this row's text stays in line with theirs; its rose colour shows it is on (#2959)
    return ListTile(
      leading: KillSwitchIcon(on: on, disc: false),
      title: Text(k.title),
      // up to two lines, as the other rows' subtitles: the "on" text does not fit one line on a phone
      subtitle: Text(
        on ? '${k.on} · ${k.tipBlocks}' : k.subtitle,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: on ? TextStyle(color: killSwitchColor, fontWeight: theme.textTheme.bodyMedium?.fontWeight) : null,
      ),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: () => context.go(context.namedLocation('killSwitchOptions')),
    );
  }
}

/// The kill switch and its options: the switch on a card that turns rose while on, how it protects,
/// the firewall rule and its check (desktop), the local network, the only DNS, holding to stop, the quick
/// settings row, the time zone suggestion, Android's Always-on VPN, and the leak test.
class KillSwitchPage extends ConsumerWidget {
  const KillSwitchPage({super.key});

  static const _platform = MethodChannel('com.hiddify.app/platform');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pages = ref.watch(translationsProvider).requireValue.pages;
    final k = pages.killSwitch;
    final dns = pages.settings.dns;
    final on = ref.watch(ConfigOptions.killSwitch);
    final theme = Theme.of(context);
    // which kill switch this build has: Apple's own (iOS, the Network Extension and the Mac App
    // Store build), our firewall rule (a desktop privileged service), or Android's blocking VPN
    final core = ref.watch(hiddifyCoreServiceProvider).core;

    Widget option({
      required IconData icon,
      required String title,
      required String subtitle,
      required bool value,
      required ValueChanged<bool>? onChanged,
    }) => SwitchListTile.adaptive(
      secondary: Icon(icon),
      title: Text(title),
      subtitle: Text(subtitle),
      value: value,
      activeTrackColor: killSwitchColor,
      onChanged: onChanged,
    );

    return Scaffold(
      appBar: AppBar(title: Text(k.title)),
      body: ListView(
        padding: EdgeInsets.only(bottom: 24 + MediaQuery.paddingOf(context).bottom),
        children: [
          _Hero(on: on),
          _Heading(k.how.title),
          _Point(Icons.vpn_lock_rounded, k.how.vpn),
          _Point(
            Icons.public_rounded,
            ref.watch(ConfigOptions.killSwitchCustomRouting) ? k.how.customRouting : k.how.region,
          ),
          _Point(Icons.wifi_off_rounded, k.how.drop),
          _Heading(k.options),
          if (core.killSwitchBySystem)
            ListTile(
              leading: const Icon(Icons.verified_user_rounded),
              title: Text(k.bySystem),
              subtitle: Text(k.bySystemSubtitle),
            )
          else if (core.hasKillSwitchFirewall) ...[
            option(
              icon: Icons.local_fire_department_rounded,
              title: k.firewall,
              subtitle: k.firewallSubtitle,
              value: ref.watch(ConfigOptions.killSwitchFirewall),
              onChanged: (value) => setKillSwitchFirewall(ref, value),
            ),
            const _FirewallCheck(),
          ],
          option(
            icon: Icons.lan_rounded,
            title: k.allowLan,
            subtitle: k.allowLanSubtitle,
            value: ref.watch(ConfigOptions.killSwitchAllowLan),
            onChanged: (value) => setKillSwitchAllowLan(ref, value),
          ),
          // iOS keeps them out of the tunnel unless the kill switch takes in all networks
          if (PlatformUtils.isIOS)
            option(
              icon: Icons.notifications_active_rounded,
              title: k.applePush,
              subtitle: k.applePushSubtitle,
              value: ref.watch(ConfigOptions.killSwitchApplePush),
              onChanged: on ? (value) => setKillSwitchApplePush(ref.read, value) : null,
            ),
          option(
            icon: Icons.alt_route_rounded,
            title: k.customRouting,
            subtitle: k.customRoutingSubtitle,
            value: ref.watch(ConfigOptions.killSwitchCustomRouting),
            onChanged: (value) => setKillSwitchCustomRouting(ref, value),
          ),
          // the DNS page's own switch, also here: it works with the kill switch off too
          option(
            icon: Icons.dns_rounded,
            title: dns.remoteDnsOnly,
            subtitle: dns.remoteDnsOnlySubtitle,
            value: ref.watch(ConfigOptions.remoteDnsOnly),
            onChanged: ref.read(ConfigOptions.remoteDnsOnly.notifier).update,
          ),
          option(
            icon: Icons.touch_app_rounded,
            title: k.hold,
            subtitle: k.holdSubtitle,
            value: ref.watch(ConfigOptions.killSwitchHold),
            onChanged: ref.read(ConfigOptions.killSwitchHold.notifier).update,
          ),
          option(
            icon: Icons.tune_rounded,
            title: k.quick,
            subtitle: k.quickSubtitle,
            value: ref.watch(ConfigOptions.killSwitchInQuickSettings),
            onChanged: ref.read(ConfigOptions.killSwitchInQuickSettings.notifier).update,
          ),
          // off until the user asks for it; the leak test page does it, with the kill switch off too
          option(
            icon: Icons.schedule_rounded,
            title: k.exitTimeZone,
            subtitle: k.exitTimeZoneSubtitle,
            value: ref.watch(ConfigOptions.suggestExitTimeZone),
            onChanged: ref.read(ConfigOptions.suggestExitTimeZone.notifier).update,
          ),
          // only Android itself keeps the traffic in while Hiddify is not running at all
          if (PlatformUtils.isAndroid)
            ListTile(
              leading: const Icon(Icons.phonelink_lock_rounded),
              title: Text(k.alwaysOn),
              subtitle: Text(k.alwaysOnSubtitle),
              trailing: const Icon(Icons.open_in_new_rounded),
              onTap: () => _platform.invokeMethod<bool>('open_vpn_settings'),
            ),
          const Divider(indent: 16, endIndent: 16),
          ListTile(
            leading: Icon(Icons.water_drop_outlined, color: theme.colorScheme.primary),
            title: Text(k.leakTest),
            subtitle: Text(k.leakTestSubtitle),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => context.goNamed('leakTest'),
          ),
        ],
      ),
    );
  }
}

/// The switch on a card: grey and calm while off; while on, a rose glow, the closed shield and
/// what it does.
class _Hero extends ConsumerWidget {
  const _Hero({required this.on});
  final bool on;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final k = ref.watch(translationsProvider).requireValue.pages.killSwitch;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: LinearGradient(
            begin: AlignmentDirectional.topStart,
            end: AlignmentDirectional.bottomEnd,
            colors: on
                ? [killSwitchColor.withValues(alpha: .22), killSwitchColor.withValues(alpha: .06)]
                : [scheme.surfaceContainerHighest, scheme.surfaceContainerHigh],
          ),
          border: Border.all(color: on ? killSwitchColor.withValues(alpha: .45) : scheme.outlineVariant),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: () => setKillSwitch(ref, !on),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 16, 20),
            child: Row(
              children: [
                KillSwitchIcon(on: on, size: 36),
                const Gap(12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        on ? k.on : k.off,
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: on ? killSwitchColor : scheme.onSurfaceVariant,
                          letterSpacing: 1.2,
                        ),
                      ),
                      const Gap(2),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 300),
                        child: _FittingLine(on ? k.heroOn : k.heroOff, key: ValueKey(on)),
                      ),
                    ],
                  ),
                ),
                Switch.adaptive(
                  value: on,
                  activeTrackColor: killSwitchColor,
                  onChanged: (value) => setKillSwitch(ref, value),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The firewall rule as the privileged core reports it, and a button to ask again.
class _FirewallCheck extends ConsumerWidget {
  const _FirewallCheck();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final k = ref.watch(translationsProvider).requireValue.pages.killSwitch;
    final theme = Theme.of(context);
    final state = ref.watch(killSwitchFirewallProvider);
    final (text, color, icon) = switch (state.value) {
      KillSwitchFirewallState.active => (k.firewallActive, Colors.green.shade600, Icons.verified_user_rounded),
      KillSwitchFirewallState.inactive => (
        k.firewallInactive,
        theme.colorScheme.onSurfaceVariant,
        Icons.shield_outlined,
      ),
      _ => (k.firewallUnknown, theme.colorScheme.onSurfaceVariant, Icons.help_outline_rounded),
    };
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(72, 0, 16, 8),
      child: Row(
        children: [
          if (state.isLoading)
            const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2))
          else
            Icon(icon, size: 18, color: color),
          const Gap(8),
          Expanded(
            child: Text('${k.firewallStatus}: $text', style: theme.textTheme.bodySmall?.copyWith(color: color)),
          ),
          TextButton(onPressed: () => ref.invalidate(killSwitchFirewallProvider), child: Text(k.firewallCheck)),
        ],
      ),
    );
  }
}

/// [text] on one line, a little smaller when that is what it takes (down to 12, the smallest text the
/// page has); a text too long even for that wraps at its full size.
class _FittingLine extends StatelessWidget {
  const _FittingLine(this.text, {super.key});
  final String text;

  static const _sizes = [14.0, 13.0, 12.0];

  @override
  Widget build(BuildContext context) {
    // regular weight, as the page's other texts: bold and larger, it outweighed all of them
    final style = Theme.of(context).textTheme.bodyMedium!;
    return LayoutBuilder(
      builder: (context, box) {
        bool fits(double size) {
          final painter = TextPainter(
            text: TextSpan(
              text: text,
              style: style.copyWith(fontSize: size),
            ),
            textDirection: Directionality.of(context),
            textScaler: MediaQuery.textScalerOf(context),
            locale: Localizations.maybeLocaleOf(context),
          )..layout();
          final width = painter.width;
          painter.dispose();
          return width <= box.maxWidth;
        }

        return Text(
          text,
          style: style.copyWith(fontSize: _sizes.firstWhere(fits, orElse: () => _sizes.first)),
        );
      },
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 20, 16, 4),
      child: Text(text, style: theme.textTheme.titleSmall?.copyWith(color: theme.colorScheme.primary)),
    );
  }
}

class _Point extends StatelessWidget {
  const _Point(this.icon, this.text);
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 6, 16, 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: killSwitchColor.withValues(alpha: .85)),
          const Gap(14),
          Expanded(child: Text(text, style: theme.textTheme.bodyMedium)),
        ],
      ),
    );
  }
}
