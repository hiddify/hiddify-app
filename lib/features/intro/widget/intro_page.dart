import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:gap/gap.dart';
import 'package:hiddify/core/analytics/analytics_controller.dart';
import 'package:hiddify/core/localization/locale_preferences.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/model/constants.dart';
import 'package:hiddify/core/model/region.dart';
import 'package:hiddify/core/preferences/general_preferences.dart';
import 'package:hiddify/features/common/general_pref_tiles.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/features/settings/widget/preference_tile.dart';
import 'package:hiddify/gen/assets.gen.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service_provider.dart';
import 'package:hiddify/utils/utils.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class IntroPage extends HookConsumerWidget with PresLogger {
  const IntroPage({super.key});

  static bool locationInfoLoaded = false;

  /// The user picked the region on this screen: neither the time zone nor the language changes it after that.
  static bool _regionChosenByUser = false;

  @visibleForTesting
  static void resetForTest() {
    locationInfoLoaded = false;
    _regionChosenByUser = false;
  }

  /// The region a language points to, or null for a language spoken in no listed region.
  /// Persian keeps Afghanistan when that is already the region.
  static Region? regionForLocale(AppLocale locale, Region current) => switch (locale) {
    AppLocale.fa => current == Region.af ? Region.af : Region.ir,
    AppLocale.ps => Region.af,
    AppLocale.zhCn => Region.cn,
    AppLocale.ru => Region.ru,
    AppLocale.id => Region.id,
    AppLocale.tr => Region.tr,
    AppLocale.ptBr => Region.br,
    _ => null,
  };

  Future<void> _setRegion(WidgetRef ref, Region region) async {
    await ref.read(ConfigOptions.region.notifier).update(region);
    await ref.read(ConfigOptions.directDnsAddress.notifier).reset();
  }

  // for focus management
  KeyEventResult _handleKeyEvent(KeyEvent event, String key) {
    if (KeyboardConst.activate.contains(event.logicalKey) && event is KeyDownEvent) {
      UriUtils.tryLaunch(Uri.parse(IntroConst.url[key]!));
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final theme = Theme.of(context);

    final isStarting = useState(false);

    if (!locationInfoLoaded) {
      autoSelectRegion(ref).then((value) => loggy.debug("Auto Region selection finished!"));
      locationInfoLoaded = true;
    }

    // for focus management
    final focusStates = <String, ValueNotifier<bool>>{
      IntroConst.termsAndConditionsKey: useState<bool>(false),
      IntroConst.privacyPolicyKey: useState<bool>(false),
      IntroConst.githubKey: useState<bool>(false),
      IntroConst.licenseKey: useState<bool>(false),
    };
    final focusNodes = <String, FocusNode>{
      IntroConst.termsAndConditionsKey: useFocusNode(),
      IntroConst.privacyPolicyKey: useFocusNode(),
      IntroConst.githubKey: useFocusNode(),
      IntroConst.licenseKey: useFocusNode(),
    };
    useEffect(() {
      for (final entry in focusNodes.entries) {
        entry.value.addListener(() => focusStates[entry.key]!.value = entry.value.hasPrimaryFocus);
      }
      return null;
    }, []);

    return Scaffold(
      body: Center(
        child: ScrollConfiguration(
          behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
          child: SingleChildScrollView(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 620),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final width = constraints.maxWidth > IntroConst.maxwidth
                          ? IntroConst.maxwidth
                          : constraints.maxWidth;
                      final size = width * 0.4;
                      return Assets.images.logo.svg(width: size, height: size);
                    },
                  ),
                  const Gap(16),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    // wraps: in most languages the line is longer than a phone is wide, and was cut with "…"
                    child: Text(t.intro.banner, style: theme.textTheme.bodyLarge, textAlign: TextAlign.center),
                  ),
                  const Gap(24),
                  LocalePrefTile(
                    // the language sets the region, even one guessed from the time zone, until the user picks one
                    onChanged: (locale) async {
                      if (_regionChosenByUser) return;
                      final region = regionForLocale(locale, ref.read(ConfigOptions.region));
                      if (region != null) await _setRegion(ref, region);
                    },
                  ),
                  ChoicePreferenceWidget(
                    selected: ref.watch(ConfigOptions.region),
                    preferences: ref.watch(ConfigOptions.region.notifier),
                    choices: Region.values,
                    title: t.pages.settings.routing.region,
                    showFlag: true,
                    icon: Icons.place_rounded,
                    presentChoice: (value) => value.present(t),
                    // with autoUpdate on, onChanged was never called and the direct DNS kept the old region's
                    autoUpdate: false,
                    onChanged: (region) async {
                      _regionChosenByUser = true;
                      await _setRegion(ref, region);
                    },
                  ),
                  const EnableAnalyticsPrefTile(),
                  const Gap(24),
                  Focus(
                    focusNode: focusNodes[IntroConst.termsAndConditionsKey],
                    onKeyEvent: (node, event) => _handleKeyEvent(event, IntroConst.termsAndConditionsKey),
                    child: Text.rich(
                      t.intro.termsAndPolicyCaution(
                        tap: (text) => TextSpan(
                          text: text,
                          style: TextStyle(
                            color: focusStates[IntroConst.termsAndConditionsKey]!.value ? Colors.green : Colors.blue,
                          ),
                          recognizer: TapGestureRecognizer()
                            ..onTap = () async {
                              await UriUtils.tryLaunch(Uri.parse(Constants.termsAndConditionsUrl));
                            },
                        ),
                      ),
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                  const Gap(8),
                  Focus(
                    focusNode: focusNodes[IntroConst.privacyPolicyKey],
                    onKeyEvent: (node, event) => _handleKeyEvent(event, IntroConst.privacyPolicyKey),
                    child: TextButton.icon(
                      onPressed: () async {
                        await UriUtils.tryLaunch(Uri.parse(Constants.privacyPolicyUrl));
                      },
                      icon: const Icon(Icons.privacy_tip_outlined),
                      label: Text(t.pages.about.privacyPolicy),
                    ),
                  ),
                  const Gap(8),
                  Focus(
                    focusNode: focusNodes[IntroConst.githubKey],
                    onKeyEvent: (node, event) => _handleKeyEvent(event, IntroConst.githubKey),
                    child: Text.rich(
                      t.intro.info(
                        tap_source: (text) => TextSpan(
                          text: text,
                          style: TextStyle(
                            color: focusStates[IntroConst.githubKey]!.value ? Colors.green : Colors.blue,
                          ),
                          recognizer: TapGestureRecognizer()
                            ..onTap = () async {
                              await UriUtils.tryLaunch(Uri.parse(Constants.githubUrl));
                            },
                        ),
                        tap_license: (text) => TextSpan(
                          text: text,
                          style: TextStyle(
                            color: focusStates[IntroConst.githubKey]!.value ? Colors.green : Colors.blue,
                          ),
                          recognizer: TapGestureRecognizer()
                            ..onTap = () async {
                              await UriUtils.tryLaunch(Uri.parse(Constants.licenseUrl));
                            },
                        ),
                      ),
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                  // only for managing license node focus
                  Focus(
                    focusNode: focusNodes[IntroConst.licenseKey],
                    onKeyEvent: (node, event) => _handleKeyEvent(event, IntroConst.licenseKey),
                    child: const Gap(16),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      // In the bottom bar, not floating over the body: on a short screen (Android 7 at 360x640 dp) a
      // floating button covered the footer text, which the body can only scroll clear of by hand.
      // The body is now the space above the button.
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Align(
            alignment: AlignmentDirectional.centerEnd,
            heightFactor: 1,
            child: FloatingActionButton.extended(
              icon: isStarting.value
                  ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator())
                  : const Icon(Icons.rocket_launch),
              label: Text(t.common.start, style: theme.textTheme.titleMedium),
              onPressed: () async {
                if (isStarting.value) return;
                isStarting.value = true;
                if (!ref.read(analyticsControllerProvider).requireValue) {
                  loggy.info("disabling analytics per user request");
                  try {
                    await ref.read(analyticsControllerProvider.notifier).disableAnalytics();
                  } catch (error, stackTrace) {
                    loggy.error("could not disable analytics", error, stackTrace);
                  }
                }
                await ref.read(Preferences.introCompleted.notifier).update(true);
              },
            ),
          ),
        ),
      ),
    );
  }

  Future<void> autoSelectRegion(WidgetRef ref) async {
    try {
      final countryCode = RegionDetector.detect();
      final regionLocale = _getRegionLocale(countryCode);
      loggy.debug('Timezone Region: ${regionLocale.region} Locale: ${regionLocale.locale}');
      if (_regionChosenByUser) return;
      await _setRegion(ref, regionLocale.region);
      await ref.read(localePreferencesProvider.notifier).changeLocale(regionLocale.locale);
      return;
    } catch (e) {
      loggy.warning('Could not get the local country code based on timezone', e);
    }

    try {
      // in the core, as every download of the app
      final response = await ref
          .read(hiddifyCoreServiceProvider)
          .fetchUrl(
            'https://api.ip.sb/geoip/',
            userAgent: "Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:123.0) Gecko/20100101 Firefox/123.0",
            timeout: const Duration(seconds: 4),
          );

      if (response.error == FetchUrlError.FETCH_URL_ERROR_NONE && response.statusCode == 200) {
        final jsonData = jsonDecode(utf8.decode(response.body)) as Map<String, dynamic>;
        final regionLocale = _getRegionLocale(jsonData['country_code']?.toString() ?? "");

        loggy.debug('Region: ${regionLocale.region} Locale: ${regionLocale.locale}');
        // the answer can come seconds later, after the user picked a region
        if (_regionChosenByUser) return;
        await _setRegion(ref, regionLocale.region);
        await ref.read(localePreferencesProvider.notifier).changeLocale(regionLocale.locale);
      } else {
        loggy.warning('Request failed with status: ${response.statusCode}');
      }
    } catch (e) {
      loggy.warning('Could not get the local country code from ip');
    }
  }

  RegionLocale _getRegionLocale(String country) {
    switch (country.toUpperCase()) {
      case "IR":
        return RegionLocale(Region.ir, AppLocale.fa);
      case "CN":
        return RegionLocale(Region.cn, AppLocale.zhCn);
      case "RU":
        return RegionLocale(Region.ru, AppLocale.ru);
      case "AF":
        return RegionLocale(Region.af, AppLocale.fa);
      case "BR":
        return RegionLocale(Region.br, AppLocale.ptBr);
      case "TR":
        return RegionLocale(Region.tr, AppLocale.tr);
      default:
        return RegionLocale(Region.other, AppLocale.en);
    }
  }
}

class RegionLocale {
  final Region region;
  final AppLocale locale;

  RegionLocale(this.region, this.locale);
}

class RegionDetector {
  /// Returns: 'IR' | 'AF' | 'CN' | 'TR' | 'RU' | 'BR' | 'US'
  static String detect() {
    final now = DateTime.now();
    final offset = now.timeZoneOffset.inMinutes;
    final tz = now.timeZoneName.toLowerCase().trim();

    if (offset == 210) return 'IR';

    if (offset == 270) {
      final (_, country) = _parseLocale();
      return country == 'IR' ? 'IR' : 'AF';
    }

    final fromName = _fromTzName(tz, offset);
    if (fromName != null) return fromName;

    final candidates = _candidatesForOffset(offset);
    if (candidates.isEmpty) return 'US';

    return _resolveByLocale(candidates);
  }

  static String? _fromTzName(String tz, int offset) {
    if (tz.contains('/')) {
      final city = tz.split('/').last.replaceAll(' ', '_');
      final r = _ianaCities[city];
      if (r != null) return r;
    }

    if (tz == 'irst' || tz == 'irdt' || tz.contains('iran')) return 'IR';

    if (tz == 'aft' || tz.contains('afghanistan')) return 'AF';

    if (tz == 'trt' || tz.contains('turkey') || tz.contains('istanbul')) {
      return 'TR';
    }

    if (tz.contains('china') || tz.contains('beijing')) return 'CN';
    if (tz == 'cst' && offset == 480) return 'CN';

    if (_matchesRussiaTz(tz)) return 'RU';

    if (_matchesBrazilTz(tz)) return 'BR';

    return null;
  }

  static bool _matchesRussiaTz(String tz) {
    if (tz.contains('russia') || tz.contains('moscow')) return true;

    const abbrs = {'msk', 'yekt', 'omst', 'krat', 'irkt', 'yakt', 'vlat', 'magt', 'pett', 'sakt', 'sret'};
    if (abbrs.contains(tz)) return true;

    const winKeys = [
      'ekaterinburg',
      'kaliningrad',
      'yakutsk',
      'vladivostok',
      'magadan',
      'sakhalin',
      'kamchatka',
      'astrakhan',
      'saratov',
      'volgograd',
      'altai',
      'tomsk',
      'transbaikal',
      'n. central asia',
      'north asia',
    ];
    return winKeys.any(tz.contains);
  }

  static bool _matchesBrazilTz(String tz) {
    if (tz == 'brt' || tz == 'brst') return true;
    if (tz.contains('brazil') || tz.contains('brasilia')) return true;

    const winKeys = ['e. south america', 'central brazilian', 'tocantins', 'bahia'];
    return winKeys.any(tz.contains);
  }

  static Set<String> _candidatesForOffset(int offset) {
    final c = <String>{};

    if (offset == 180) c.add('TR');

    if (offset == 480) c.add('CN');

    if (_ruOffsets.contains(offset)) c.add('RU');

    if (_brOffsets.contains(offset)) c.add('BR');

    return c;
  }

  static const _ruOffsets = {120, 180, 240, 300, 360, 420, 480, 540, 600, 660, 720};

  static const _brOffsets = {-120, -180, -240, -300};

  static String _resolveByLocale(Set<String> candidates) {
    final (lang, country) = _parseLocale();

    if (country != null && candidates.contains(country)) {
      return country;
    }

    final regionFromLang = _langToRegion[lang];
    if (regionFromLang != null && candidates.contains(regionFromLang)) {
      return regionFromLang;
    }

    return 'US';
  }

  static (String, String?) _parseLocale() {
    try {
      final parts = Platform.localeName.split(RegExp(r'[_\-.]'));
      final lang = parts.first.toLowerCase();

      String? country;
      for (final p in parts.skip(1)) {
        if (p.length == 2) {
          country = p.toUpperCase();
          break;
        }
      }

      return (lang, country);
    } catch (_) {
      return ('en', null);
    }
  }

  static const _langToRegion = <String, String>{'fa': 'IR', 'ps': 'AF', 'tr': 'TR', 'zh': 'CN', 'ru': 'RU', 'pt': 'BR'};

  static const _ianaCities = <String, String>{
    'tehran': 'IR',
    'kabul': 'AF',
    'istanbul': 'TR',
    'shanghai': 'CN',
    'chongqing': 'CN',
    'urumqi': 'CN',
    'harbin': 'CN',
    'moscow': 'RU',
    'kaliningrad': 'RU',
    'samara': 'RU',
    'yekaterinburg': 'RU',
    'omsk': 'RU',
    'novosibirsk': 'RU',
    'barnaul': 'RU',
    'tomsk': 'RU',
    'krasnoyarsk': 'RU',
    'irkutsk': 'RU',
    'chita': 'RU',
    'yakutsk': 'RU',
    'vladivostok': 'RU',
    'magadan': 'RU',
    'sakhalin': 'RU',
    'kamchatka': 'RU',
    'anadyr': 'RU',
    'volgograd': 'RU',
    'saratov': 'RU',
    'astrakhan': 'RU',
    'sao_paulo': 'BR',
    'fortaleza': 'BR',
    'recife': 'BR',
    'manaus': 'BR',
    'belem': 'BR',
    'cuiaba': 'BR',
    'bahia': 'BR',
    'rio_branco': 'BR',
    'noronha': 'BR',
    'porto_velho': 'BR',
    'campo_grande': 'BR',
  };
}
