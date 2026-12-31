import 'package:flutter/services.dart';
import 'package:gap/gap.dart';
import 'package:hiddify/core/app_info/app_info_provider.dart';
import 'package:hiddify/core/haptic/haptic_service.dart';
import 'package:hiddify/core/localization/locale_preferences.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/notification/in_app_notification_controller.dart';
import 'package:hiddify/features/crash_report/data/telegram_report_link.dart';
import 'package:hiddify/features/profile/add/phone_import/phone_import_notifier.dart';
import 'package:hiddify/features/proxy/active/ip_widget.dart';
import 'package:hiddify/features/proxy/service_check/service_address_card.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hiddify/utils/uri_utils.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// A service's name, mark and color.
typedef ServiceBrand = ({String name, IconData icon, Color color});

/// The brand of service [id], its name in the app's language where it is not a brand.
ServiceBrand serviceBrand(Translations t, String id) {
  final names = t.dialogs.serviceCheck.services;
  return switch (id) {
    'chatgpt' => (name: 'ChatGPT', icon: Icons.chat_bubble_outline_rounded, color: const Color(0xFF10A37F)),
    'claude' => (name: 'Claude', icon: Icons.auto_awesome_rounded, color: const Color(0xFFD97757)),
    'gemini' => (name: 'Gemini', icon: Icons.auto_awesome_outlined, color: const Color(0xFF4285F4)),
    'grok' => (name: 'Grok', icon: Icons.bolt_rounded, color: const Color(0xFF8E8E93)),
    'copilot' => (name: 'Copilot', icon: Icons.assistant_outlined, color: const Color(0xFF7B61FF)),
    'antigravity' => (name: 'Antigravity', icon: Icons.rocket_launch_outlined, color: const Color(0xFF34A853)),
    'notebooklm' => (
      name: 'Gemini Notebook (NotebookLM)',
      icon: Icons.menu_book_outlined,
      color: const Color(0xFF4285F4),
    ),
    'qwen' => (name: 'Qwen', icon: Icons.forum_outlined, color: const Color(0xFF615CED)),
    'meta_ai' => (name: 'Meta AI (Muse)', icon: Icons.all_inclusive_rounded, color: const Color(0xFF0668E1)),
    'perplexity' => (name: 'Perplexity', icon: Icons.travel_explore_rounded, color: const Color(0xFF20808D)),
    'netflix' => (name: 'Netflix', icon: Icons.movie_outlined, color: const Color(0xFFE50914)),
    'youtube_premium' => (name: 'YouTube Premium', icon: Icons.smart_display_outlined, color: const Color(0xFFFF0000)),
    'youtube_music' => (
      name: 'YouTube Music Premium',
      icon: Icons.library_music_outlined,
      color: const Color(0xFFFF0000),
    ),
    'spotify' => (name: 'Spotify', icon: Icons.music_note_rounded, color: const Color(0xFF1DB954)),
    'prime_video' => (name: 'Prime Video', icon: Icons.live_tv_rounded, color: const Color(0xFF00A8E1)),
    'tiktok' => (name: 'TikTok', icon: Icons.music_video_outlined, color: const Color(0xFF25F4EE)),
    'discord' => (name: 'Discord', icon: Icons.headset_mic_outlined, color: const Color(0xFF5865F2)),
    'telegram' => (name: 'Telegram', icon: Icons.telegram, color: const Color(0xFF26A5E4)),
    'linkedin' => (name: 'LinkedIn', icon: Icons.work_outline_rounded, color: const Color(0xFF0A66C2)),
    'google_search' => (name: names.googleSearch, icon: Icons.search_rounded, color: const Color(0xFF4285F4)),
    'wikipedia_editing' => (
      name: names.wikipediaEditing,
      icon: Icons.edit_note_rounded,
      color: const Color(0xFF9E9E9E),
    ),
    'steam' => (name: names.steam, icon: Icons.sports_esports_outlined, color: const Color(0xFF66C0F4)),
    'playstation' => (
      name: 'PlayStation Network',
      icon: Icons.videogame_asset_outlined,
      color: const Color(0xFF0070D1),
    ),
    'aws' => (name: 'Amazon Web Services (AWS)', icon: Icons.cloud_outlined, color: const Color(0xFFFF9900)),
    'ip_type' => (name: names.ipType, icon: Icons.dns_outlined, color: const Color(0xFF9E9E9E)),
    _ => (name: id, icon: Icons.public_rounded, color: const Color(0xFF9E9E9E)),
  };
}

/// What a check does, in the app's language; the core's own words for a service the app does not
/// know yet.
String serviceAbout(Translations t, ServiceCheckResult result) {
  final about = t.dialogs.serviceCheck.about;
  return switch (result.id) {
    'chatgpt' => about.chatgpt,
    'claude' => about.claude,
    'gemini' => about.gemini,
    'grok' => about.grok,
    'copilot' => about.copilot,
    'antigravity' => about.antigravity,
    'notebooklm' => about.notebooklm,
    'qwen' => about.qwen,
    'meta_ai' => about.metaAi,
    'perplexity' => about.perplexity,
    'netflix' => about.netflix,
    'youtube_premium' => about.youtubePremium,
    'youtube_music' => about.youtubeMusic,
    'spotify' => about.spotify,
    'prime_video' => about.primeVideo,
    'tiktok' => about.tiktok,
    'discord' => about.discord,
    'telegram' => about.telegram,
    'linkedin' => about.linkedin,
    'google_search' => about.googleSearch,
    'wikipedia_editing' => about.wikipediaEditing,
    'steam' => about.steam,
    'playstation' => about.playstation,
    'aws' => about.aws,
    'ip_type' => about.ipType,
    _ => result.about,
  };
}

final _googlePlaces = RegExp(r'^Google places the address in ([A-Z]{2})$');

/// The services that go by the country of the address the services see.
const _byAddress = {
  'gemini',
  'antigravity',
  'notebooklm',
  'qwen',
  'meta_ai',
  'discord',
  'telegram',
  'linkedin',
  'aws',
  'ip_type',
};

/// Whether [result] went by the country of the address: the services of [_byAddress], and TikTok
/// when its page told no region (it is blocked only by the address's country).
bool _goesByAddress(ServiceCheckResult result) =>
    _byAddress.contains(result.id) ||
    (result.id == 'tiktok' &&
        (result.detail == 'the page tells no region: the country of the address' ||
            result.detail == 'not offered in this region'));

/// The core's detail of a verdict, in the app's language where the app knows it.
String serviceDetail(Translations t, String detail) {
  final details = t.dialogs.serviceCheck.details;
  if (_googlePlaces.firstMatch(detail) case final found?) return details.googlePlaces(country: found.group(1)!);
  if (detail.startsWith('offered from ')) return details.offeredFrom(price: detail.substring('offered from '.length));
  return switch (detail) {
    'originals only' => details.originalsOnly,
    'Google asks for a CAPTCHA' => details.captcha,
    'editing blocked' => details.editingBlocked,
    'Cloudflare asks the browser to prove it is a person' => details.challenge,
    'the Premium page offers no plan and gives no reason' => details.noPlan,
    'the page tells no region: the country of the address' => details.addressCountry,
    'the apps connect, but t.me does not open' => details.telegramAppsOnly,
    "t.me opens, but Telegram's server does not answer the apps" => details.telegramSiteOnly,
    "aws.amazon.com opens, but the console's sign-in page does not" => details.awsSiteOnly,
    "the console's sign-in page opens, but aws.amazon.com does not" => details.awsConsoleOnly,
    'not offered in this region' ||
    'not available' ||
    'unsupported country' ||
    'unavailable in this region' => details.notOffered,
    final other => other,
  };
}

/// A verdict's words, color and glyph; no glyph while the service is still being asked.
(String, Color, IconData?) serviceStatusLook(BuildContext context, Translations t, ServiceStatus status) {
  final strings = t.dialogs.serviceCheck.status;
  final theme = Theme.of(context);
  final s = theme.colorScheme;
  final dark = theme.brightness == Brightness.dark;
  return switch (status) {
    ServiceStatus.SERVICE_STATUS_AVAILABLE => (
      strings.available,
      dark ? Colors.lightGreen : Colors.green.shade700,
      Icons.check_circle_rounded,
    ),
    ServiceStatus.SERVICE_STATUS_PARTIAL => (
      strings.partial,
      dark ? Colors.orange : Colors.deepOrange,
      Icons.error_rounded,
    ),
    ServiceStatus.SERVICE_STATUS_BLOCKED => (strings.blocked, s.error, Icons.cancel_rounded),
    ServiceStatus.SERVICE_STATUS_UNKNOWN => (strings.unknown, s.onSurfaceVariant, Icons.help_rounded),
    ServiceStatus.SERVICE_STATUS_FAILED => (strings.failed, s.onSurfaceVariant, Icons.help_rounded),
    _ => (strings.checking, s.onSurfaceVariant, null),
  };
}

/// The services of [report] under their categories; a tap on one opens how it was checked.
class ServiceCheckResults extends ConsumerWidget {
  const ServiceCheckResults(this.report, {super.key});

  final ServiceCheckReport report;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final categories = t.dialogs.serviceCheck.categories;
    final theme = Theme.of(context);
    String title(ServiceCategory category) => switch (category) {
      ServiceCategory.SERVICE_CATEGORY_STREAMING => categories.streaming,
      ServiceCategory.SERVICE_CATEGORY_SOCIAL => categories.social,
      ServiceCategory.SERVICE_CATEGORY_IP_REPUTATION => categories.ipReputation,
      _ => categories.ai,
    };
    final address = report.hasAddress() ? report.address : null;
    final ipType = report.results.where((r) => r.id == 'ip_type').firstOrNull;
    final children = <Widget>[
      if (address != null) ...[
        ServiceAddressCard(
          address,
          compact: true,
          onTap: ipType == null ? null : () => ServiceCheckDetails.show(context, ipType, address: address),
        ),
        const Gap(14),
      ],
    ];
    ServiceCategory? last;
    for (final result in report.results) {
      if (result.category != last) {
        last = result.category;
        children.add(
          Padding(
            padding: EdgeInsetsDirectional.only(
              start: 8,
              top: last == report.results.first.category ? 0 : 12,
              bottom: 2,
            ),
            child: Text(
              title(result.category),
              style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.primary, letterSpacing: .3),
            ),
          ),
        );
      }
      children.add(ServiceCheckRow(result, address: address));
    }
    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: children);
  }
}

/// One service: its mark, its name and verdict, then the region it places the proxy in or why.
class ServiceCheckRow extends ConsumerWidget {
  const ServiceCheckRow(this.result, {super.key, this.address});

  final ServiceCheckResult result;

  /// The address the services see, for the checks that go by it.
  final ServiceCheckAddress? address;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final theme = Theme.of(context);
    final s = theme.colorScheme;
    final brand = serviceBrand(t, result.id);
    final (status, statusColor, badge) = serviceStatusLook(context, t, result.status);
    final detail = serviceDetail(t, result.detail);
    final checking = badge == null;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: checking ? null : () => ServiceCheckDetails.show(context, result, address: address),
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(8, 6, 4, 6),
        child: Row(
          children: [
            _ServiceMark(brand: brand, badge: badge, badgeColor: statusColor),
            const Gap(12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(brand.name, style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600)),
                      if (checking)
                        const SizedBox(width: 12, height: 12, child: CircularProgressIndicator(strokeWidth: 2))
                      else
                        Text(status, style: theme.textTheme.bodyMedium?.copyWith(color: statusColor)),
                    ],
                  ),
                  if (result.region.isNotEmpty || detail.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Row(
                        children: [
                          if (result.region.isNotEmpty) ...[
                            IPCountryFlag(countryCode: result.region, size: 14, radius: 3),
                            const Gap(4),
                            Text(result.region, style: theme.textTheme.bodySmall?.copyWith(color: s.onSurfaceVariant)),
                            if (detail.isNotEmpty) const Gap(6),
                          ],
                          if (detail.isNotEmpty)
                            Flexible(
                              child: Text(
                                detail,
                                style: theme.textTheme.bodySmall?.copyWith(color: s.onSurfaceVariant),
                              ),
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            if (!checking) Icon(Icons.chevron_right_rounded, size: 20, color: s.onSurfaceVariant.withValues(alpha: .6)),
          ],
        ),
      ),
    );
  }
}

class _ServiceMark extends StatelessWidget {
  const _ServiceMark({required this.brand, required this.badge, required this.badgeColor, this.radius = 16});

  final ServiceBrand brand;
  final IconData? badge;
  final Color badgeColor;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox.square(
      dimension: radius * 2,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          CircleAvatar(
            radius: radius,
            backgroundColor: brand.color.withValues(alpha: .15),
            child: Icon(brand.icon, size: radius * 1.1, color: brand.color),
          ),
          if (badge case final badge?)
            PositionedDirectional(
              end: -3,
              bottom: -3,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: theme.dialogTheme.backgroundColor ?? theme.colorScheme.surface,
                  shape: BoxShape.circle,
                ),
                child: Icon(badge, size: radius * .9, color: badgeColor),
              ),
            ),
        ],
      ),
    );
  }
}

/// How one service was checked: what the check asks, each request it made through the proxy and
/// what came back, and what in the answers the verdict rests on.
class ServiceCheckDetails extends ConsumerWidget {
  const ServiceCheckDetails(this.result, {super.key, this.address, this.controller});

  final ServiceCheckResult result;

  /// The address the services see; shown for the checks that go by it.
  final ServiceCheckAddress? address;

  /// The sheet's, which scrolls it as it is dragged.
  final ScrollController? controller;

  static Future<void> show(BuildContext context, ServiceCheckResult result, {ServiceCheckAddress? address}) =>
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: true,
        constraints: const BoxConstraints(maxWidth: 640),
        builder: (_) => DraggableScrollableSheet(
          expand: false,
          initialChildSize: .7,
          minChildSize: .4,
          builder: (context, controller) => ServiceCheckDetails(
            result,
            address: _goesByAddress(result) ? address : null,
            controller: controller,
          ),
        ),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final strings = t.dialogs.serviceCheck;
    final sheet = strings.sheet;
    final theme = Theme.of(context);
    final brand = serviceBrand(t, result.id);
    final (status, statusColor, badge) = serviceStatusLook(context, t, result.status);
    final detail = serviceDetail(t, result.detail);

    void copy() {
      Clipboard.setData(ClipboardData(text: serviceCheckText(t, result)));
      ref.read(hapticServiceProvider.notifier).lightImpact();
      ref.read(inAppNotificationControllerProvider).showSuccessToast(sheet.copied);
    }

    return ListView(
      controller: controller,
      // a padding of its own turns off the room a list leaves for the system's navigation bar, and
      // the sheet's useSafeArea leaves out the bottom (#3184)
      padding: EdgeInsets.fromLTRB(20, 0, 20, 24 + MediaQuery.paddingOf(context).bottom),
      children: [
        Row(
          children: [
            _ServiceMark(brand: brand, badge: badge, badgeColor: statusColor, radius: 22),
            const Gap(14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(brand.name, style: theme.textTheme.titleLarge),
                  const Gap(2),
                  Wrap(
                    spacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(status, style: theme.textTheme.titleSmall?.copyWith(color: statusColor)),
                      if (result.region.isNotEmpty) ...[
                        IPCountryFlag(countryCode: result.region, radius: 3),
                        Text(result.region, style: theme.textTheme.bodyMedium),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        if (address case final address? when result.id == 'ip_type') ...[
          const Gap(16),
          ServiceAddressCard(address),
        ] else ...[
          if (detail.isNotEmpty) ...[
            const Gap(12),
            Text(detail, style: theme.textTheme.bodyMedium?.copyWith(color: statusColor)),
          ],
          if (address case final address?) ...[
            _Heading(strings.address.title),
            ServiceAddressCard(address, compact: true),
          ],
        ],
        _Heading(sheet.howChecked),
        Text(
          serviceAbout(t, result),
          style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
        _Heading(sheet.requests),
        if (result.steps.isEmpty)
          Text(sheet.noRequests, style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant))
        else
          for (final (i, step) in result.steps.indexed) ...[if (i > 0) const Gap(10), _StepCard(step)],
        const Gap(20),
        Wrap(
          alignment: WrapAlignment.end,
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: copy,
              icon: const Icon(Icons.copy_rounded, size: 18),
              label: Text(sheet.copy),
            ),
            FilledButton.tonalIcon(
              onPressed: () async {
                copy();
                await openServiceRequestBot(ref, service: result.id);
              },
              icon: const Icon(Icons.flag_outlined, size: 18),
              label: Text(sheet.report),
            ),
          ],
        ),
      ],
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
      padding: const EdgeInsets.only(top: 20, bottom: 6),
      child: Text(
        text,
        style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.primary, letterSpacing: .3),
      ),
    );
  }
}

/// One request: the address asked, the answer's status, time, size and server, where it went, and
/// what the verdict took from it.
class _StepCard extends ConsumerWidget {
  const _StepCard(this.step);
  final ServiceCheckStep step;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sheet = ref.watch(translationsProvider).requireValue.dialogs.serviceCheck.sheet;
    final theme = Theme.of(context);
    final s = theme.colorScheme;
    final mono = theme.textTheme.bodySmall?.copyWith(fontFamily: 'monospace', height: 1.35);
    final label = theme.textTheme.labelMedium?.copyWith(color: s.onSurfaceVariant);
    final codeColor = switch (step.code) {
      0 => s.error,
      < 300 => Colors.green.shade600,
      < 400 => s.primary,
      _ => s.error,
    };

    Widget chip(String text, {Color? color}) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: (color ?? s.onSurfaceVariant).withValues(alpha: .12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(text, style: theme.textTheme.labelSmall?.copyWith(color: color ?? s.onSurfaceVariant)),
    );

    Widget box(String text) => Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 4),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(color: s.surfaceContainerHighest, borderRadius: BorderRadius.circular(6)),
      child: SelectableText(text, style: mono),
    );

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: s.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SelectableText('${_method(step)} ${step.url}', style: mono?.copyWith(fontWeight: FontWeight.w600)),
          const Gap(6),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              chip(step.code == 0 ? sheet.noAnswer : 'HTTP ${step.code}', color: codeColor),
              chip(sheet.time(ms: step.durationMs.toInt())),
              if (step.code != 0) chip(_size(step.size.toInt())),
              if (step.server.isNotEmpty) chip(step.server),
              if (step.contentType.isNotEmpty) chip(step.contentType.split(';').first),
            ],
          ),
          if (step.error.isNotEmpty) ...[
            const Gap(8),
            Text(
              sheet.error(error: step.error),
              style: theme.textTheme.bodySmall?.copyWith(color: s.error),
            ),
          ],
          if (step.redirects.isNotEmpty) ...[
            const Gap(8),
            Text(sheet.redirects, style: label),
            for (final hop in step.redirects) SelectableText('→ $hop', style: mono),
          ],
          if (step.location.isNotEmpty) ...[
            const Gap(8),
            Text(sheet.location, style: label),
            SelectableText(step.location, style: mono),
          ],
          if (step.found.isNotEmpty) ...[
            const Gap(8),
            Text(sheet.found, style: label),
            for (final found in step.found) box(found),
          ],
          if (step.excerpt.isNotEmpty) ...[const Gap(8), Text(sheet.answer, style: label), box(step.excerpt)],
        ],
      ),
    );
  }
}

/// The step's HTTP method; a core from before it was told made only GET requests.
String _method(ServiceCheckStep step) => step.method.isEmpty ? 'GET' : step.method;

String _size(int bytes) => switch (bytes) {
  < 1024 => '$bytes B',
  < 1024 * 1024 => '${(bytes / 1024).toStringAsFixed(1)} KB',
  _ => '${(bytes / 1024 / 1024).toStringAsFixed(1)} MB',
};

/// A service's check as plain text, to paste in a report.
String serviceCheckText(Translations t, ServiceCheckResult result) {
  final region = result.region.isEmpty ? '' : ' ${result.region}';
  final detail = result.detail.isEmpty ? '' : ' · ${result.detail}';
  final lines = <String>['${serviceBrand(t, result.id).name} (${result.id}): ${result.status.name}$region$detail'];
  for (final step in result.steps) {
    lines.add(
      '${_method(step)} ${step.url} → ${step.code == 0 ? 'no answer' : step.code} · ${step.durationMs} ms · ${step.size} B'
      '${step.server.isEmpty ? '' : ' · ${step.server}'}',
    );
    for (final hop in step.redirects) {
      lines.add('  → $hop');
    }
    if (step.location.isNotEmpty) lines.add('  location: ${step.location}');
    if (step.error.isNotEmpty) lines.add('  error: ${step.error}');
    for (final found in step.found) {
      lines.add('  found: $found');
    }
    if (step.excerpt.isNotEmpty) lines.add('  answer: ${step.excerpt}');
  }
  return lines.join('\n');
}

/// Opens the issues bot in Telegram for a service request (`t=s`): a service to add to the check,
/// or, with [service], a verdict of it that looks wrong: the bot then knows the service, and the
/// check's details are on the clipboard.
Future<bool> openServiceRequestBot(WidgetRef ref, {String? service}) async {
  // every ref read before the first await: the sheet can be closed while it waits
  final infoFuture = ref.read(appInfoProvider.future);
  final tvFuture = ref.read(isAndroidTvProvider.future);
  final language = ref.read(localePreferencesProvider).languageCode;
  final info = await infoFuture;
  final link = await telegramReportLinkFor(
    type: TelegramReportType.service,
    build: info.buildNumber,
    language: language,
    tv: await tvFuture,
    release: info.release,
    service: service,
  );
  return UriUtils.tryLaunch(link);
}

/// The button that asks for another service through the issues bot.
class ServiceRequestButton extends ConsumerWidget {
  const ServiceRequestButton({super.key, this.iconOnly = false});

  /// Only the icon, the text as its tooltip: for a row too narrow for the label.
  final bool iconOnly;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    if (iconOnly) {
      return IconButton(
        tooltip: t.dialogs.serviceCheck.request,
        visualDensity: VisualDensity.compact,
        onPressed: () => openServiceRequestBot(ref),
        icon: const Icon(Icons.add_comment_outlined, size: 20),
      );
    }
    return TextButton.icon(
      style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
      onPressed: () => openServiceRequestBot(ref),
      icon: const Icon(Icons.add_comment_outlined, size: 18),
      label: Text(t.dialogs.serviceCheck.request),
    );
  }
}
