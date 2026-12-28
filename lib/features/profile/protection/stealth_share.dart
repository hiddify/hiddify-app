import 'dart:convert';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:gap/gap.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/model/region.dart';
import 'package:hiddify/core/router/dialog/dialog_notifier.dart';
import 'package:hiddify/features/profile/model/profile_protection.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service.dart';
import 'package:hiddify/utils/platform_utils.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// The encodify methods, in the order they are offered (hiddify-core v2/encodify).
const encodifyMethods = ['letters', 'mini', 'compact', 'sentence', 'stealth', 'zwc', compressedMethod];

/// The languages offered for a disguise: the app's own and the region's, when a disguise can be
/// written in them, and English; the first is where a disguise starts.
List<String> offeredDisguiseLangs(String appLanguage, Region region) => {
  defaultDisguiseLang(appLanguage, region),
  ?switch (region) {
    Region.ir => 'fa',
    Region.ru => 'ru',
    Region.cn => 'zh',
    _ => null,
  },
  'en',
}.toList();

/// The language a disguise starts in: the app's own when it is one of them, else that of the
/// region the app is set for, else English.
String defaultDisguiseLang(String appLanguage, Region region) => switch (appLanguage) {
  'fa' || 'ru' || 'zh' => appLanguage,
  _ => switch (region) {
    Region.ir => 'fa',
    Region.ru => 'ru',
    Region.cn => 'zh',
    _ => 'en',
  },
};

/// The methods that put the data in an ordinary text, the carrier, which the user may write: zwc
/// and stealth hide it inside one, mini writes its code between two.
const carrierMethods = {'zwc', 'stealth', 'mini'};

/// What the user writes for the carriers, as the keys of [StealthOptions.carriers]: a text for zwc
/// and for stealth, and for mini the text before its code and the text after it.
const miniBefore = 'mini.before';
const miniAfter = 'mini.after';
const carrierKeys = ['zwc', 'stealth', miniBefore, miniAfter];

/// The carrier of [method] out of what the user wrote ([carrierKeys]); empty for the built-in
/// one, and for a method that has none. Mini's is a template, with `{}` where its code goes.
String carrierOf(String method, Map<String, String> written) {
  if (method != 'mini') return carrierMethods.contains(method) ? (written[method] ?? '') : '';
  final before = (written[miniBefore] ?? '').trim();
  final after = (written[miniAfter] ?? '').trim();
  if (before.isEmpty && after.isEmpty) return '';
  return [if (before.isNotEmpty) before, '{}', if (after.isNotEmpty) after].join(' ');
}

/// What comes before and after a code in each language, shown in mini's empty fields as an example.
const _miniExamples = {
  'fa': ('شمارهٔ سفارش شما', 'است'),
  'en': ('Your order number is', 'thank you'),
  'ru': ('Номер вашего заказа', 'спасибо'),
  'zh': ('您的订单号是', '谢谢'),
};

/// An ordinary sentence in each language, shown in an empty carrier field as an example.
const _carrierExamples = {
  'fa': 'سلام، امروز هوا خیلی خوب است. عصر بیرون برویم؟',
  'en': 'Hi, the weather is lovely today. Shall we go out this evening?',
  'ru': 'Привет, сегодня отличная погода. Пойдём гулять вечером?',
  'zh': '你好，今天天气很好。晚上一起出去走走吧？',
};

/// The method a share starts with, and falls back to.
const defaultMethod = 'letters';

/// Whether compressing does not help: the compressed text in [lengths] (characters by method, the
/// null key for the text as it is) is not shorter than the text itself. A short text grows: the
/// compression's header, base64 and the `gz://` prefix outweigh what little it saves.
bool compressionGainsNothing(Map<String?, int> lengths) {
  final plain = lengths[null];
  final compressed = lengths[compressedMethod];
  return plain != null && compressed != null && compressed >= plain;
}

/// Whether [method] makes far too long a text of this one, by [lengths]: over four times what
/// letters make of it. `stealth` hides a bit in each look-alike letter, so it suits a few bytes
/// only. Such a method is still offered, dimmed.
bool methodTooLong(Map<String?, int> lengths, String? method) {
  if (method == null || method == defaultMethod || method == compressedMethod) return false;
  final letters = lengths[defaultMethod];
  final length = lengths[method];
  return letters != null && length != null && length > 4 * letters;
}

/// Plain gzip or zstd compression as a `gz://` or `zstd://` text: no language, no password.
const compressedMethod = 'compressed';

/// Up to this length every method is encoded at once, so each tile shows its length and a pick
/// shows at once; past it only the picked method is (`stealth` makes about 20 characters a byte).
const eagerEncodeChars = 16 * 1024;

/// The GSM 03.38 basic alphabet; the extension table's characters take two places.
const _gsmBasic =
    '@£\$¥èéùìòÇ\nØø\rÅåΔ_ΦΓΛΩΠΨΣΘΞÆæßÉ !"#¤%&\'()*+,-./0123456789:;<=>?' +
    '¡ABCDEFGHIJKLMNOPQRSTUVWXYZÄÖÑÜ§¿abcdefghijklmnopqrstuvwxyzäöñüà';
const _gsmExtended = '^{}\\[~]|€\f';

/// How many SMS [text] takes: in the GSM alphabet (English) 160 characters alone and 153 each in a
/// long message; in UCS-2 (Persian, or any other character) 70 alone and 67 each.
int smsParts(String text) {
  var gsm = 0;
  for (final r in text.runes) {
    final c = String.fromCharCode(r);
    if (_gsmBasic.contains(c)) {
      gsm += 1;
    } else if (_gsmExtended.contains(c)) {
      gsm += 2;
    } else {
      final units = text.length; // UTF-16 code units, as UCS-2 counts them
      return units <= 70 ? 1 : (units + 66) ~/ 67;
    }
  }
  return gsm <= 160 ? 1 : (gsm + 152) ~/ 153;
}

/// Whether [text] is a JSON document: only that can have its important parts encrypted one by one.
bool isJsonText(String text) {
  try {
    jsonDecode(text);
    return true;
  } catch (_) {
    return false;
  }
}

/// The first step of a stealthy share: encrypting for the Hiddify app.
enum ShareLock {
  /// as it is
  none,

  /// the servers, addresses and keys one by one (hiddify-core confenc fields mode)
  fields,

  /// everything, as one `henc://` text (confenc full mode)
  whole,
}

/// Starts a device's public key as text (hiddify-core v2/confenc DeviceKeyPrefix).
const deviceKeyPrefix = 'hdk_';

/// The opening password of a share: what the official Hiddify app needs to open the text.
enum OpenLock {
  /// none: any Hiddify opens it
  none,

  /// one device, by its device key: only it opens the text; or by its device ID (HWID): Hiddify on
  /// that device opens it by itself, and elsewhere the ID is its password
  device,

  /// a password the receiver types
  password,
}

/// How a profile is shared: encrypted ([lock]), sealed with an opening password ([opening]), then
/// written as ordinary looking text ([method], null for as it is). By default it is neither
/// encrypted nor sealed, and written as letters.
@immutable
class StealthOptions {
  const StealthOptions({
    this.lock = ShareLock.none,
    this.method = defaultMethod,
    this.lang = 'en',
    this.lockPassword = '',
    this.opening = OpenLock.none,
    this.deviceId = '',
    this.openPassword = '',
    this.carriers = const {},
  });

  final ShareLock lock;
  final String? method;
  final String lang;

  /// the decryption password of an encrypted share (optional)
  final String lockPassword;

  final OpenLock opening;

  /// the device key or device ID the text opens on when [opening] says so: this device's ID at first
  final String deviceId;

  /// the opening password the receiver types
  final String openPassword;

  /// the carrier texts the user wrote, by [carrierKeys]; none for the built-in one
  final Map<String, String> carriers;

  /// [deviceId] when it is a device key, else empty. A damaged one counts too: the core refuses it,
  /// and it is never used as a password.
  String get recipientKey {
    final id = deviceId.trim();
    return opening == OpenLock.device && id.startsWith(deviceKeyPrefix) ? id : '';
  }

  /// what the text is sealed with: the device key of the one device that opens it, or a secret;
  /// both empty for none
  ({String secret, String recipientKey}) get openWith => (
    secret: switch (opening) {
      OpenLock.device => recipientKey.isEmpty ? deviceId.trim() : '',
      OpenLock.password => openPassword,
      OpenLock.none => '',
    },
    recipientKey: recipientKey,
  );

  StealthOptions copyWith({
    ShareLock? lock,
    ValueGetter<String?>? method,
    String? lang,
    String? lockPassword,
    OpenLock? opening,
    String? deviceId,
    String? openPassword,
    Map<String, String>? carriers,
  }) => StealthOptions(
    lock: lock ?? this.lock,
    method: method != null ? method() : this.method,
    lang: lang ?? this.lang,
    lockPassword: lockPassword ?? this.lockPassword,
    opening: opening ?? this.opening,
    deviceId: deviceId ?? this.deviceId,
    openPassword: openPassword ?? this.openPassword,
    carriers: carriers ?? this.carriers,
  );
}

/// [source] encrypted for the Hiddify app as [lock] says, with an optional decryption [password].
Future<String> lockStage(HiddifyCoreService core, String source, ShareLock lock, String password) async {
  if (lock == ShareLock.none) return source;
  final rs = await core.configEncrypt(source, mode: lock == ShareLock.whole ? 'full' : 'fields', password: password);
  if (rs.error.isNotEmpty) throw StealthFailure(rs.error);
  return rs.content;
}

/// [text] without the prefix that marks a sealed text ([encryptedConfigPrefix], or the legacy one).
/// It is never shown or shared: the receiving app knows a sealed text without it, and a text is
/// less told apart without it.
String stripEncPrefix(String text) {
  for (final prefix in const [encryptedConfigPrefix, legacyEncryptedConfigPrefix]) {
    if (text.startsWith(prefix)) return text.substring(prefix.length);
  }
  return text;
}

/// [text] sealed with the opening [secret] and the app's public key, as an envelope (confenc open
/// mode): only the official Hiddify app, and only with that secret, opens it. With an empty secret
/// the app's key alone seals it: any official Hiddify opens it, without asking. With a
/// [recipientKey] it is sealed for that device's key, not the app's: only that device opens it.
Future<String> openStage(HiddifyCoreService core, String text, String secret, {String recipientKey = ''}) async {
  final rs = await core.configEncrypt(text, mode: 'open', password: secret, publicKey: recipientKey);
  if (rs.error.isNotEmpty) throw StealthFailure(rs.error);
  return rs.content;
}

/// [text] written with each of [methods], keyed by method; the null key is [text] itself. A
/// disguise has no password of its own: the opening password seals the text before it. A method
/// the core cannot write (a language it does not have yet) is left out, without its length;
/// [StealthVariants.error] is the failure of [picked], the method that is shown, in the core's
/// words. [carriers] are the carrier texts the user wrote, by [carrierKeys].
Future<StealthVariants> encodeVariants(
  HiddifyCoreService core,
  String text,
  Iterable<String> methods, {
  required String lang,
  String? picked,
  Map<String, String> carriers = const {},
}) async {
  String? error;
  final entries = await Future.wait(
    methods.map((m) async {
      try {
        final rs = await core.encodifyEncode(text, method: m, lang: lang, carrier: carrierOf(m, carriers));
        if (rs.error.isNotEmpty) throw StealthFailure(rs.error);
        return MapEntry<String?, String>(m, rs.text);
      } catch (e) {
        if (m == picked) error = '$e';
        return null;
      }
    }),
  );
  return (texts: {null: text, ...Map.fromEntries(entries.nonNulls)}, error: error);
}

/// A text in each form it could be written in, and why the picked form could not be, if so.
typedef StealthVariants = ({Map<String?, String> texts, String? error});

/// The core could not make the share stealthy, in its words.
class StealthFailure implements Exception {
  const StealthFailure(this.message);

  final String message;

  @override
  String toString() => message;
}

/// An [InkWell] that shows keyboard and TV remote focus plainly: a thick ring around [child], not
/// only the faint overlay. The ring is drawn over the child, so it moves nothing.
class FocusRingInkWell extends StatefulWidget {
  const FocusRingInkWell({
    super.key,
    required this.onTap,
    required this.child,
    this.radius = 12,
    this.autofocus = false,
  });

  /// null when it cannot be picked: it then takes no focus either
  final VoidCallback? onTap;
  final Widget child;
  final double radius;
  final bool autofocus;

  @override
  State<FocusRingInkWell> createState() => _FocusRingInkWellState();
}

class _FocusRingInkWellState extends State<FocusRingInkWell> {
  final _node = FocusNode();
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _KeyInput.ensure();
    _KeyInput.active.addListener(_rebuild);
  }

  @override
  void dispose() {
    _KeyInput.active.removeListener(_rebuild);
    _node.dispose();
    super.dispose();
  }

  void _rebuild() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(widget.radius);
    // only while the keyboard or a remote is in use: after a click or a touch the ring would stay on
    // a control that is no longer the one picked
    final ring = _focused && widget.onTap != null && _KeyInput.active.value;
    final onTap = widget.onTap;
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        focusNode: _node,
        borderRadius: radius,
        autofocus: widget.autofocus,
        canRequestFocus: onTap != null,
        // focus follows a click too, so the arrow keys go on from what was picked
        onTap: onTap == null
            ? null
            : () {
                _node.requestFocus();
                onTap();
              },
        onFocusChange: (v) => setState(() => _focused = v),
        child: DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(
            borderRadius: radius,
            border: ring ? Border.all(color: s.onSurface, width: 2.5) : null,
          ),
          child: widget.child,
        ),
      ),
    );
  }
}

/// Whether the last input was a key (a keyboard or a TV remote) rather than a pointer.
abstract final class _KeyInput {
  static final active = ValueNotifier(false);
  static var _listening = false;

  static void ensure() {
    if (_listening) return;
    _listening = true;
    HardwareKeyboard.instance.addHandler((event) {
      if (event is KeyDownEvent) active.value = true;
      return false;
    });
    GestureBinding.instance.pointerRouter.addGlobalRoute((event) {
      if (event is PointerDownEvent) active.value = false;
    });
  }
}

/// The steps of a share as a timeline: lock (encrypt for the Hiddify app), the opening password,
/// then disguise (write it as ordinary looking text). [sourceReadable] says whether what is shared
/// without a lock step can be read as it is (a subscription link can, an encrypted text cannot). [lengths] are the result's characters by method,
/// when known. [allowLock] is false for what cannot be encrypted (a subscription, whose content its
/// server sends plain, or what is already encrypted); [lockNote], above the steps, says why, or
/// what is shared; [allowFields] is
/// false for what is not a JSON config.
class StealthPanel extends ConsumerWidget {
  const StealthPanel({
    super.key,
    required this.options,
    required this.onChanged,
    this.lengths = const {},
    this.allowLock = true,
    this.allowFields = true,
    this.sourceReadable = true,
    this.lockNote,
  });

  final StealthOptions options;
  final ValueChanged<StealthOptions> onChanged;
  final Map<String?, int> lengths;
  final bool allowLock;
  final bool allowFields;
  final bool sourceReadable;
  final String? lockNote;

  static const _methodIcons = <String?, IconData>{
    null: Icons.notes_rounded,
    'letters': Icons.translate_rounded,
    'mini': Icons.short_text_rounded,
    'compact': Icons.format_list_bulleted_rounded,
    'sentence': Icons.format_quote_rounded,
    'stealth': Icons.blur_on_rounded,
    'zwc': Icons.hide_source_rounded,
    compressedMethod: Icons.compress_rounded,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final mode = t.pages.profiles.share.mode;
    final langs = {
      ...offeredDisguiseLangs(t.$meta.locale.languageCode, ref.watch(ConfigOptions.region)),
      options.lang, // one picked before the settings changed stays reachable
    }.toList();
    final p = t.pages.profiles.protection;
    final noGain = compressionGainsNothing(lengths);
    // a method that does not suit this text is dimmed, and says why; it can still be picked
    bool gainsNothing(String? method) => method == compressedMethod && noGain;
    bool tooLong(String? method) => methodTooLong(lengths, method);
    String? count(String? method) =>
        gainsNothing(method) ? mode.noGain : (lengths[method] == null ? null : mode.chars(n: lengths[method]!));
    String methodName(String? m) => switch (m) {
      null => mode.disguiseNone,
      'letters' => mode.methodNames.letters,
      'mini' => mode.methodNames.mini,
      'compact' => mode.methodNames.compact,
      'sentence' => mode.methodNames.sentence,
      'stealth' => mode.methodNames.stealth,
      compressedMethod => mode.methodNames.compressed,
      _ => mode.methodNames.zwc,
    };
    String methodHint(String? m) => switch (m) {
      null => mode.disguiseNoneHint,
      'letters' => mode.methodHints.letters,
      'mini' => mode.methodHints.mini,
      'compact' => mode.methodHints.compact,
      'sentence' => mode.methodHints.sentence,
      'stealth' => mode.methodHints.stealth,
      compressedMethod => mode.methodHints.compressed,
      _ => mode.methodHints.zwc,
    };
    final lockHint = switch (options.lock) {
      ShareLock.none => mode.lockNoneHint,
      ShareLock.fields => mode.lockFieldsHint,
      ShareLock.whole => mode.lockWholeHint,
    };

    final disguise = _Step(
      number: allowLock ? 3 : 2,
      title: mode.disguiseStep,
      subtitle: mode.disguiseStepHint,
      last: true,
      children: [
        // a grid, all in sight: a sideways list hid most methods, and a mouse cannot drag one. As
        // many columns as fit a tile's name whole, at the user's text size; a tile is as tall as
        // its content
        LayoutBuilder(
          builder: (context, box) {
            const gap = 6.0;
            final minTile = MediaQuery.textScalerOf(context).scale(66);
            final columns = ((box.maxWidth + gap) / (minTile + gap)).floor().clamp(2, 4);
            final width = ((box.maxWidth - gap * (columns - 1)) / columns).floorToDouble();
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                for (final m in <String?>[null, ...encodifyMethods])
                  SizedBox(
                    width: width,
                    child: _OptionTile(
                      icon: _methodIcons[m]!,
                      label: methodName(m),
                      badge: count(m),
                      selected: options.method == m,
                      dimmed: gainsNothing(m) || tooLong(m),
                      note: tooLong(m) ? mode.tooLongForMethod : null,
                      onTap: () => onChanged(options.copyWith(method: () => m)),
                    ),
                  ),
              ],
            );
          },
        ),
        _Hint(
          tooLong(options.method)
              ? '${methodHint(options.method)}. ${mode.tooLongForMethod}'
              : methodHint(options.method),
        ),
        // the ordinary text the data hides in, for the methods that hide it in one
        // mini: what is written before its code and after it, a field each
        if (options.method == 'mini') ...[
          for (final (key, title, example) in [
            (miniBefore, mode.miniBefore, (_miniExamples[options.lang] ?? _miniExamples['en']!).$1),
            (miniAfter, mode.miniAfter, (_miniExamples[options.lang] ?? _miniExamples['en']!).$2),
          ])
            _CarrierField(
              key: ValueKey(key),
              title: title,
              lines: 1,
              text: options.carriers[key] ?? '',
              example: example,
              rtl: options.lang == 'fa',
              helper: key == miniAfter ? mode.miniHint : null,
              onChanged: (v) => onChanged(options.copyWith(carriers: {...options.carriers, key: v})),
            ),
        ] else if (carrierMethods.contains(options.method))
          _CarrierField(
            // a field of its own for each method: each keeps what was written for it
            key: ValueKey(options.method),
            title: mode.carrierTitle,
            text: options.carriers[options.method] ?? '',
            example: _carrierExamples[options.lang] ?? _carrierExamples['en']!,
            rtl: options.lang == 'fa',
            helper: options.method == 'zwc' ? mode.carrierZwcHint : mode.carrierStealthHint,
            onChanged: (v) => onChanged(options.copyWith(carriers: {...options.carriers, options.method!: v})),
          ),
        // the language of the words and letters: not for the text as it is, nor for compression; only
        // English and the user's own languages, and no choice at all when English is the only one
        if (options.method != null && options.method != compressedMethod && langs.length > 1)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: _LangPicker(
              lang: options.lang,
              langs: langs,
              onChanged: (v) => onChanged(options.copyWith(lang: v)),
            ),
          ),
      ],
    );
    // without a lock and without an opening password, the text itself can be read
    final readable = allowLock ? options.lock == ShareLock.none : sourceReadable;
    final opening = _Step(
      number: allowLock ? 2 : 1,
      title: mode.openStep,
      subtitle: mode.openStepHint,
      children: [
        _OpenLockPicker(
          options: options,
          onChanged: onChanged,
          readable: readable,
          // with no lock step above, this is where a keyboard or a remote starts
          autofocus: !allowLock,
        ),
      ],
    );

    if (!allowLock) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (lockNote != null) ...[_Note(lockNote!), const Gap(12)],
          opening,
          disguise,
        ],
      );
    }
    final locks = [
      (ShareLock.none, Icons.lock_open_rounded, mode.lockNone),
      if (allowFields) (ShareLock.fields, Icons.shield_rounded, mode.lockFields),
      (ShareLock.whole, Icons.lock_rounded, mode.lockWhole),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (lockNote != null) ...[_Note(lockNote!), const Gap(12)],
        _Step(
          number: 1,
          title: mode.lockStep,
          subtitle: mode.lockStepHint,
          children: [
            _PillRow([
              for (final (lock, icon, label) in locks)
                (
                  icon: icon,
                  label: label,
                  selected: options.lock == lock,
                  autofocus: options.lock == lock,
                  onTap: () => onChanged(options.copyWith(lock: lock)),
                ),
            ]),
            _Hint(lockHint),
            if (options.lock != ShareLock.none)
              _OptionalPassword(
                button: mode.addDecryptionPassword,
                label: p.decryptionPassword,
                hint: p.decryptionPasswordHint,
                onChanged: (v) => onChanged(options.copyWith(lockPassword: v)),
              ),
          ],
        ),
        opening,
        disguise,
      ],
    );
  }
}

/// A line above the steps: what is shared, or why a step is missing.
class _Note extends StatelessWidget {
  const _Note(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = theme.colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(Icons.info_outline_rounded, size: 15, color: s.onSurfaceVariant),
        ),
        const Gap(6),
        Expanded(
          child: Text(text, style: theme.textTheme.bodySmall?.copyWith(color: s.onSurfaceVariant)),
        ),
      ],
    );
  }
}

/// One step of the timeline: a numbered dot beside its title, its content under them at the full
/// width, and a short line down to the next step.
class _Step extends StatelessWidget {
  const _Step({
    required this.number,
    required this.title,
    required this.subtitle,
    required this.children,
    this.last = false,
  });

  final int number;
  final String title;
  final String subtitle;
  final List<Widget> children;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              width: 26,
              height: 26,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(colors: [s.primary, s.tertiary]),
              ),
              child: Text(
                '$number',
                style: theme.textTheme.labelMedium?.copyWith(color: s.onPrimary, fontWeight: FontWeight.w700),
              ),
            ),
            const Gap(10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                  Text(subtitle, style: theme.textTheme.bodySmall?.copyWith(color: s.onSurfaceVariant)),
                ],
              ),
            ),
          ],
        ),
        const Gap(10),
        ...children,
        if (!last)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Container(
              width: 2,
              height: 14,
              margin: const EdgeInsetsDirectional.only(start: 12, top: 8, bottom: 4),
              decoration: BoxDecoration(color: s.outlineVariant, borderRadius: BorderRadius.circular(1)),
            ),
          ),
      ],
    );
  }
}

/// A choice as a small card: an icon in a circle, its name, and a badge (the result's length). The
/// picked one has a check mark in its corner, a thicker border and a bolder name. One that does not
/// suit this text is [dimmed] and says why, in its badge or in [note]; it can still be picked.
class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.badge,
    this.note,
    this.dimmed = false,
  });

  final IconData icon;
  final String label;
  final String? badge;

  /// why it is dimmed, for a screen reader, when the badge does not say
  final String? note;
  final bool dimmed;
  final bool selected;
  final VoidCallback onTap;

  static const _duration = Duration(milliseconds: 220);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = theme.colorScheme;
    return Semantics(
      container: true,
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      label: [label, ?badge, ?note].join(', '),
      onTap: onTap,
      excludeSemantics: true,
      child: Opacity(
        opacity: dimmed ? 0.5 : 1,
        child: AnimatedContainer(
          duration: _duration,
          curve: Curves.easeOutCubic,
          // the border is thicker when picked: the padding keeps the content where it was
          padding: EdgeInsets.all(selected ? 0 : 0.8),
          constraints: const BoxConstraints(minHeight: 48),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            color: selected ? null : s.surfaceContainerHighest.withValues(alpha: 0.6),
            gradient: selected
                ? LinearGradient(
                    begin: AlignmentDirectional.topStart,
                    end: AlignmentDirectional.bottomEnd,
                    colors: [s.primaryContainer, s.tertiaryContainer],
                  )
                : null,
            border: Border.all(
              color: selected ? s.primary : s.outlineVariant.withValues(alpha: 0.5),
              width: selected ? 2 : 1.2,
            ),
          ),
          child: FocusRingInkWell(
            radius: 12,
            onTap: onTap,
            child: Stack(
              children: [
                if (selected)
                  PositionedDirectional(
                    top: 4,
                    end: 4,
                    child: Icon(Icons.check_circle_rounded, size: 13, color: s.primary),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 8, 4, 7),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: AnimatedContainer(
                          duration: _duration,
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(shape: BoxShape.circle, color: selected ? s.primary : s.surface),
                          child: Icon(icon, size: 15, color: selected ? s.onPrimary : s.onSurfaceVariant),
                        ),
                      ),
                      const Gap(5),
                      // a name is never cut: one too wide for its tile is drawn smaller
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          label,
                          maxLines: 1,
                          softWrap: false,
                          style: theme.textTheme.labelSmall?.copyWith(
                            height: 1.3,
                            letterSpacing: 0,
                            color: selected ? s.onPrimaryContainer : s.onSurface,
                            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                          ),
                        ),
                      ),
                      // its line is kept while the length is counted, so the tiles do not jump
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          badge ?? '',
                          maxLines: 1,
                          softWrap: false,
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontSize: 10,
                            height: 1.3,
                            letterSpacing: 0,
                            color: selected ? s.onPrimaryContainer.withValues(alpha: 0.75) : s.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The picked choice described, under the tiles.
class _Hint extends StatelessWidget {
  const _Hint(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 180),
        layoutBuilder: (current, previous) => Stack(children: [...previous, ?current]),
        child: Text(
          text,
          key: ValueKey(text),
          style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
      ),
    );
  }
}

/// The disguise's language, as a small row: its name, then the [langs] offered (فا | EN | RU | 中文).
class _LangPicker extends ConsumerWidget {
  const _LangPicker({required this.lang, required this.langs, required this.onChanged});

  final String lang;
  final List<String> langs;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final mode = t.pages.profiles.share.mode;
    final p = t.pages.profiles.protection;
    final theme = Theme.of(context);
    final s = theme.colorScheme;
    Widget option(String value, String label, String tooltip) {
      final selected = lang == value;
      return Semantics(
        container: true,
        button: true,
        selected: selected,
        inMutuallyExclusiveGroup: true,
        label: tooltip,
        excludeSemantics: true,
        child: Tooltip(
          message: tooltip,
          excludeFromSemantics: true,
          child: FocusRingInkWell(
            radius: 18,
            onTap: () => onChanged(value),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              // large enough for a finger
              constraints: const BoxConstraints(minWidth: 40, minHeight: 36),
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                color: selected ? s.secondaryContainer : Colors.transparent,
              ),
              // the picked one is underlined too, not told by its colour alone
              child: Text(
                label,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: selected ? s.onSecondaryContainer : s.onSurfaceVariant,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                  decoration: selected ? TextDecoration.underline : null,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Row(
      children: [
        Icon(Icons.translate_rounded, size: 14, color: s.onSurfaceVariant),
        const Gap(6),
        Expanded(
          child: Text(
            mode.langTitle,
            style: theme.textTheme.labelMedium?.copyWith(color: s.onSurfaceVariant, fontWeight: FontWeight.w600),
          ),
        ),
        const Gap(8),
        Container(
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: s.outlineVariant),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final value in langs)
                switch (value) {
                  'fa' => option(value, 'فا', p.persian),
                  'ru' => option(value, 'RU', mode.langRu),
                  'zh' => option(value, '中文', mode.langZh),
                  _ => option(value, 'EN', p.english),
                },
            ],
          ),
        ),
      ],
    );
  }
}

/// "Add a decryption password" with what the password does under it, which opens into the
/// password field.
class _OptionalPassword extends HookConsumerWidget {
  const _OptionalPassword({required this.button, required this.label, required this.hint, required this.onChanged});

  /// what the closed row says
  final String button;
  final String label;

  /// what the password does: under the closed row, and under the field
  final String hint;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(translationsProvider).requireValue.pages.profiles.protection;
    final theme = Theme.of(context);
    final s = theme.colorScheme;
    final open = useState(false);
    final revealed = useState(false);
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: AnimatedSize(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        alignment: AlignmentDirectional.topStart,
        child: open.value
            ? TextField(
                autofocus: true,
                obscureText: !revealed.value,
                enableSuggestions: false,
                autocorrect: false,
                keyboardType: TextInputType.visiblePassword,
                style: theme.textTheme.bodyMedium,
                onChanged: onChanged,
                decoration: _fieldDecoration(context, label, Icons.key_rounded).copyWith(
                  helperText: hint,
                  helperMaxLines: 3,
                  suffixIcon: IconButton(
                    constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
                    tooltip: revealed.value ? p.hidePassword : p.showPassword,
                    icon: Icon(revealed.value ? Icons.visibility_off_rounded : Icons.visibility_rounded, size: 16),
                    onPressed: () => revealed.value = !revealed.value,
                  ),
                ),
              )
            : Semantics(
                button: true,
                child: FocusRingInkWell(
                  onTap: () => open.value = true,
                  child: Container(
                    padding: const EdgeInsetsDirectional.fromSTEB(10, 8, 8, 8),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: s.outlineVariant),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.key_rounded, size: 18, color: s.primary),
                        const Gap(10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                button,
                                style: theme.textTheme.labelLarge?.copyWith(
                                  color: s.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(hint, style: theme.textTheme.bodySmall?.copyWith(color: s.onSurfaceVariant)),
                            ],
                          ),
                        ),
                        const Gap(6),
                        Icon(Icons.add_rounded, size: 18, color: s.primary),
                      ],
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}

/// Pills side by side, filling the width: each as wide as its name needs and a share of what is
/// left, so a long name ("Important parts", "Device ID") is not cut while a short one has room to
/// spare.
class _PillRow extends StatelessWidget {
  const _PillRow(this.pills);

  final List<({IconData icon, String label, bool selected, bool autofocus, VoidCallback onTap})> pills;

  @override
  Widget build(BuildContext context) {
    final style = _Pill.labelStyle(Theme.of(context), selected: true);
    final scaler = MediaQuery.textScalerOf(context);
    final direction = Directionality.of(context);
    int need(String label) {
      final painter = TextPainter(
        text: TextSpan(text: label, style: style),
        textDirection: direction,
        textScaler: scaler,
        maxLines: 1,
      )..layout();
      final width = painter.width;
      painter.dispose();
      return (width + _Pill.chrome).ceil();
    }

    return Row(
      children: [
        for (final (i, pill) in pills.indexed) ...[
          if (i > 0) const Gap(6),
          Expanded(
            flex: need(pill.label),
            child: _Pill(
              icon: pill.icon,
              label: pill.label,
              selected: pill.selected,
              autofocus: pill.autofocus,
              onTap: pill.onTap,
            ),
          ),
        ],
      ],
    );
  }
}

/// A choice as a small pill: an icon and its name side by side. The picked one has a check mark
/// for its icon, a thicker border and a bolder name.
class _Pill extends StatelessWidget {
  const _Pill({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.autofocus = false,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final bool autofocus;
  final VoidCallback onTap;

  /// what a pill takes beside its name: the icon, the gap after it, and the padding and border
  static const chrome = 15.0 + 5 + 2 * 8 + 4;

  static TextStyle? labelStyle(ThemeData theme, {required bool selected}) => theme.textTheme.labelMedium?.copyWith(
    letterSpacing: 0,
    color: selected ? theme.colorScheme.onPrimaryContainer : theme.colorScheme.onSurface,
    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = theme.colorScheme;
    const duration = Duration(milliseconds: 220);
    return Semantics(
      container: true,
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      label: label,
      onTap: onTap,
      excludeSemantics: true,
      child: AnimatedContainer(
        duration: duration,
        curve: Curves.easeOutCubic,
        // the border is thicker when picked: the padding keeps the content where it was
        padding: EdgeInsets.all(selected ? 0 : 0.8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: selected ? null : s.surfaceContainerHighest.withValues(alpha: 0.6),
          gradient: selected
              ? LinearGradient(
                  begin: AlignmentDirectional.centerStart,
                  end: AlignmentDirectional.centerEnd,
                  colors: [s.primaryContainer, s.tertiaryContainer],
                )
              : null,
          border: Border.all(
            color: selected ? s.primary : s.outlineVariant.withValues(alpha: 0.5),
            width: selected ? 2 : 1.2,
          ),
        ),
        child: FocusRingInkWell(
          radius: 10,
          autofocus: autofocus,
          onTap: onTap,
          child: ConstrainedBox(
            // large enough for a finger
            constraints: const BoxConstraints(minHeight: 40),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    selected ? Icons.check_circle_rounded : icon,
                    size: 15,
                    color: selected ? s.primary : s.onSurfaceVariant,
                  ),
                  const Gap(5),
                  // a name is never cut: one too wide for its pill is drawn smaller
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(label, maxLines: 1, softWrap: false, style: labelStyle(theme, selected: selected)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The opening password of a share: none by default, a device ID (this device's at first, editable
/// to make it the receiver's device instead), or a password. [readable] says whether, with none,
/// the text itself can be read.
class _OpenLockPicker extends HookConsumerWidget {
  const _OpenLockPicker({
    required this.options,
    required this.onChanged,
    required this.readable,
    this.autofocus = false,
  });

  final StealthOptions options;
  final ValueChanged<StealthOptions> onChanged;
  final bool readable;
  final bool autofocus;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final mode = t.pages.profiles.share.mode;
    final p = t.pages.profiles.protection;
    final theme = Theme.of(context);
    final deviceId = useTextEditingController(text: options.deviceId);
    final revealed = useState(false);
    Future<void> scanKey() async {
      final scanned = await ref.read(dialogNotifierProvider.notifier).showQrScanner();
      if (scanned == null || !context.mounted) return;
      deviceId.text = scanned.trim();
      onChanged(options.copyWith(deviceId: deviceId.text));
    }

    final hint = switch (options.opening) {
      OpenLock.device when options.recipientKey.isNotEmpty => mode.openDeviceKeyHint,
      OpenLock.device => mode.openDeviceHint,
      OpenLock.password => mode.openPasswordHint,
      // a disguise is sealed for the app whatever is picked here
      OpenLock.none when options.method != null => mode.openNoneDisguisedHint,
      OpenLock.none => readable ? mode.openNoneReadableHint : mode.openNoneHint,
    };
    final field = switch (options.opening) {
      OpenLock.device => TextField(
        key: const ValueKey('device'),
        controller: deviceId,
        enableSuggestions: false,
        autocorrect: false,
        style: theme.textTheme.bodySmall,
        onChanged: (v) => onChanged(options.copyWith(deviceId: v)),
        decoration: _fieldDecoration(context, mode.deviceId, Icons.fingerprint_rounded).copyWith(
          // the receiver's app shows its key as a QR code too
          suffixIcon: PlatformUtils.isMobile
              ? IconButton(
                  constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
                  tooltip: t.pages.configEditor.addFromQr,
                  icon: const Icon(Icons.qr_code_scanner_rounded, size: 16),
                  onPressed: scanKey,
                )
              : null,
        ),
      ),
      OpenLock.password => TextField(
        key: const ValueKey('password'),
        autofocus: true,
        obscureText: !revealed.value,
        enableSuggestions: false,
        autocorrect: false,
        keyboardType: TextInputType.visiblePassword,
        style: theme.textTheme.bodySmall,
        onChanged: (v) => onChanged(options.copyWith(openPassword: v)),
        decoration: _fieldDecoration(context, p.password, Icons.key_rounded).copyWith(
          suffixIcon: IconButton(
            constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
            tooltip: revealed.value ? p.hidePassword : p.showPassword,
            icon: Icon(revealed.value ? Icons.visibility_off_rounded : Icons.visibility_rounded, size: 16),
            onPressed: () => revealed.value = !revealed.value,
          ),
        ),
      ),
      OpenLock.none => const SizedBox(key: ValueKey('none'), width: double.infinity),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _PillRow([
          for (final (lock, icon, label) in [
            (OpenLock.none, Icons.lock_open_rounded, mode.openNone),
            (OpenLock.device, Icons.fingerprint_rounded, mode.openDevice),
            (OpenLock.password, Icons.key_rounded, mode.openPassword),
          ])
            (
              icon: icon,
              label: label,
              selected: options.opening == lock,
              autofocus: autofocus && options.opening == lock,
              onTap: () => onChanged(options.copyWith(opening: lock)),
            ),
        ]),
        AnimatedSize(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: options.opening == OpenLock.none
              ? const SizedBox(width: double.infinity)
              : Padding(padding: const EdgeInsets.only(top: 8), child: field),
        ),
        _Hint(hint),
        // an ID is a password that travels with the text it opens
        if (options.opening == OpenLock.device && options.recipientKey.isEmpty && options.deviceId.trim().isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.warning_amber_rounded, size: 15, color: theme.colorScheme.error),
                const Gap(6),
                Expanded(
                  child: Text(
                    mode.openDeviceIdWarning,
                    style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// A carrier text of a method that puts the data in an ordinary text, under its [title]: empty
/// for the one built in, with an [example] of what to write. One line, or two to three ([lines]).
class _CarrierField extends HookWidget {
  const _CarrierField({
    super.key,
    required this.title,
    required this.text,
    required this.example,
    required this.rtl,
    required this.onChanged,
    this.helper,
    this.lines = 2,
  });

  final String title;
  final String text;
  final String example;
  final String? helper;
  final int lines;
  final bool rtl;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = theme.colorScheme;
    final controller = useTextEditingController(text: text);
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.notes_rounded, size: 14, color: s.onSurfaceVariant),
              const Gap(6),
              Expanded(
                child: Text(
                  title,
                  style: theme.textTheme.labelMedium?.copyWith(color: s.onSurfaceVariant, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const Gap(6),
          Semantics(
            label: title,
            child: TextField(
              controller: controller,
              minLines: lines,
              maxLines: lines == 1 ? 1 : lines + 1,
              textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
              style: theme.textTheme.bodySmall,
              onChanged: onChanged,
              decoration: InputDecoration(
                isDense: true,
                filled: true,
                hintText: example,
                hintTextDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
                hintMaxLines: 3,
                hintStyle: theme.textTheme.bodySmall?.copyWith(color: s.onSurfaceVariant.withValues(alpha: 0.7)),
                helperText: helper,
                helperMaxLines: 3,
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A small filled field. Its name is a hint inside it: a floating label has no border to sit on here.
InputDecoration _fieldDecoration(BuildContext context, String label, IconData icon) => InputDecoration(
  isDense: true,
  filled: true,
  hintText: label,
  hintStyle: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
  prefixIcon: Icon(icon, size: 16),
  prefixIconConstraints: const BoxConstraints(minWidth: 36, minHeight: 36),
  contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
);
