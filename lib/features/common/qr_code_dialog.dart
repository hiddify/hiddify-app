import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:gap/gap.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/model/constants.dart';
import 'package:hiddify/core/notification/in_app_notification_controller.dart';
import 'package:hiddify/core/router/dialog/dialog_notifier.dart';
import 'package:hiddify/core/utils/proxy_secret.dart';
import 'package:hiddify/core/widget/shimmer_skeleton.dart';
import 'package:hiddify/features/profile/add/phone_import/phone_import_notifier.dart';
import 'package:hiddify/features/profile/add/phone_import/send_to_tv.dart';
import 'package:hiddify/features/profile/data/subscription_identity.dart';
import 'package:hiddify/features/profile/model/profile_protection.dart';
import 'package:hiddify/features/profile/protection/stealth_share.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/gen/assets.gen.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service_provider.dart';
import 'package:hiddify/singbox/model/singbox_config_enum.dart';
import 'package:hiddify/utils/platform_utils.dart';
import 'package:hiddify/utils/uri_utils.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

class QrCodeDialog extends HookConsumerWidget {
  const QrCodeDialog(this.data, {super.key, required this.title, required this.link});

  /// The text encoded in the QR code.
  final String data;
  final String title;

  /// Copied by the copy-full-link button.
  final String link;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final theme = Theme.of(context);
    final linkCopied = _useCopiedFlag();

    return Dialog(
      child: SizedBox(
        width: 360,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              QrCodeImage(data),
              const Gap(16),
              Text(title, style: theme.textTheme.headlineSmall, textAlign: TextAlign.center),
              const Gap(12),
              Row(
                children: [
                  TextButton(
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: link));
                      linkCopied.show();
                    },
                    child: _CopiedSwap(
                      label: t.dialogs.qrCode.copyFullLink,
                      copied: linkCopied.value,
                      alignment: Alignment.center,
                    ),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(MaterialLocalizations.of(context).closeButtonLabel),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// How a profile can be shared: its link as a QR code and to copy, when it has one (a remote
/// profile), then its configuration to copy, share or save. The configuration is built when the
/// dialog opens; copying is offered only when it fits the clipboard.
///
/// Also shares a single proxy ([title] and [configHint] then say so): it has no link, so its
/// configuration itself is the QR code when it is small enough to scan.
class ShareProfileDialog extends HookConsumerWidget {
  const ShareProfileDialog({
    super.key,
    required this.name,
    required this.loadConfig,
    this.link,
    this.title,
    this.configHint,
    this.encryptedText,
  });

  final String name;

  /// The encrypted text an encrypted profile came as (a `henc://` config or link): shared
  /// instead of its link and configuration, which are never shown.
  final String? encryptedText;

  /// Above [name]; "Share profile" when null.
  final String? title;

  /// Above the steps, what is shared when it is not a whole profile (a single proxy); none when null.
  final String? configHint;

  /// The dialog's width where the steps and the result are side by side.
  static const wideWidth = 880.0;

  /// Whether the screen has room for the steps and the result side by side: a desktop window, a
  /// tablet, a TV. A phone has one column.
  static bool isWide(BuildContext context) => MediaQuery.sizeOf(context).width >= 720;

  /// The most bytes (UTF-8) a QR code holds that a phone camera still reads well off a phone's
  /// screen: version 20, whose modules are still about 2.5 px wide in this dialog on a phone.
  static const maxQrBytes = 650;

  /// The subscription link; null for a profile without one.
  final String? link;

  /// Builds the configuration JSON.
  final Future<String> Function() loadConfig;

  /// The most the clipboard takes. Android sends a copy through a binder transaction of at most
  /// 1 MB, two bytes a character, shared with the rest of the call; other platforms take far more.
  static int get maxClipboardChars => PlatformUtils.isAndroid ? 256 * 1024 : 4 * 1024 * 1024;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (encryptedText case final encrypted?) return _EncryptedShare(name: name, text: encrypted);
    final t = ref.watch(translationsProvider).requireValue;
    final share = t.pages.profiles.share;
    final theme = Theme.of(context);
    final s = theme.colorScheme;
    final link = this.link;
    // a subscription is shared by its link: its configuration is not built
    final config = useFuture(useMemoized(() => link == null ? loadConfig() : null));
    // Smaller on short phones, so the whole dialog fits without scrolling.
    final qrSize = (MediaQuery.sizeOf(context).height * 0.28).clamp(160.0, QrCodeDialogConst.qrBoxSize);
    final wide = isWide(context);
    final json = config.data;
    final format = useState(ShareFormat.config);

    return Dialog(
      // narrower margins than a dialog's 40: on a phone the options need the room
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: SizedBox(
        width: wide ? ShareProfileDialog.wideWidth : 380,
        child: SingleChildScrollView(
          padding: const EdgeInsetsDirectional.fromSTEB(24, 16, 8, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title ?? share.title,
                          style: theme.textTheme.labelLarge?.copyWith(color: s.onSurfaceVariant),
                        ),
                        Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.titleLarge),
                      ],
                    ),
                  ),
                  IconButton(
                    style: _focusRing(s),
                    onPressed: () => Navigator.of(context).pop(),
                    tooltip: MaterialLocalizations.of(context).closeButtonLabel,
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              Padding(
                // The outer end padding is smaller so the close button sits near the corner.
                padding: const EdgeInsetsDirectional.only(end: 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // a subscription is its link already; what has none is shared as a config or as links
                    if (link == null) ...[
                      const Gap(14),
                      ShareChoice(
                        value: format.value,
                        options: [
                          (ShareFormat.config, Icons.data_object_rounded, share.format.config, share.format.configHint),
                          (ShareFormat.links, Icons.link_rounded, share.format.links, share.format.linksHint),
                        ],
                        onChanged: (v) => format.value = v,
                      ),
                    ],
                    if (link == null && format.value == ShareFormat.links)
                      _LinkShare(
                        config: json,
                        failed: config.hasError,
                        name: name,
                        qrSize: qrSize,
                        wide: wide,
                        note: configHint,
                      )
                    else
                      // a subscription is shared by its link, whose content its server sends plain
                      _StealthShare(
                        source: link ?? json,
                        failure: link == null && config.hasError ? share.configFailed : null,
                        name: name,
                        qrSize: qrSize,
                        wide: wide,
                        allowLock: link == null,
                        allowBase64: link == null,
                        lockNote: link == null ? configHint : share.mode.linkOnly,
                      ),
                    if (link != null) ...[
                      if (_canSendToDevice && ref.watch(isAndroidTvProvider).value == false) ...[
                        const Gap(8),
                        _SendToDevice(link),
                      ],
                    ],
                    if (link == null &&
                        format.value == ShareFormat.config &&
                        json != null &&
                        json.length > maxClipboardChars) ...[
                      const Gap(8),
                      Row(
                        children: [
                          Icon(Icons.info_outline_rounded, size: 16, color: s.onSurfaceVariant),
                          const Gap(6),
                          Expanded(
                            child: Text(
                              share.tooLargeToCopy,
                              style: theme.textTheme.bodySmall?.copyWith(color: s.onSurfaceVariant),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Phones scan the receiver's code; a computer, without a camera, types the address it shows. A
  /// TV sends nothing: typing an address with a remote is no easier than typing the link.
  static bool get _canSendToDevice => PlatformUtils.isAndroid || PlatformUtils.isIOS || PlatformUtils.isDesktop;
}

/// What a profile without a link, or one proxy, is shared as.
enum ShareFormat {
  /// its configuration, which keeps everything and can be encrypted for the Hiddify app
  config,

  /// the share links of its proxies, which any app reads unless they are locked or disguised
  links,
}

/// Shares the proxies of [config] (null while it is built) as their share links, with the same steps as a config. The
/// core writes them, and tells what links have no place for.
class _LinkShare extends HookConsumerWidget {
  const _LinkShare({
    required this.config,
    required this.failed,
    required this.name,
    required this.qrSize,
    required this.wide,
    this.note,
  });

  final String? config;

  /// [config] could not be built.
  final bool failed;
  final String name;
  final double qrSize;
  final bool wide;

  /// What is shared, when it is not a whole profile.
  final String? note;

  /// The most options named in a note.
  static const _maxLost = 6;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final share = ref.watch(translationsProvider).requireValue.pages.profiles.share;
    final format = share.format;
    final core = ref.read(hiddifyCoreServiceProvider);
    final config = this.config;
    final exported = useFuture(
      useMemoized(() => config == null ? null : core.exportLinks(config), [config]),
      preserveState: false,
    );
    final response = exported.data;
    final links = response?.links.map((l) => l.link).join('\n') ?? '';
    final skipped = response?.skipped.firstOrNull;
    final lost = {...?response?.links.expand((l) => l.lost)}.toList();

    return _StealthShare(
      source: links.isEmpty ? null : links,
      failure: switch (response) {
        _ when failed || exported.hasError => share.configFailed,
        final r? when r.error.isNotEmpty => r.error,
        _? when links.isEmpty => format.noLinks,
        _ => null,
      },
      notes: [
        if (skipped != null)
          format.skipped(
            count: response!.skippedLinks,
            reason: [if (skipped.name.isNotEmpty) skipped.name, skipped.reason].join(': '),
          ),
        if (lost.isNotEmpty)
          format.lost(options: [...lost.take(_maxLost), if (lost.length > _maxLost) '…'].join(', ')),
      ],
      // links are for other apps too, which read no disguise
      initialMethod: null,
      name: name,
      qrSize: qrSize,
      wide: wide,
      lockNote: note,
    );
  }
}

/// A line over a result that says what it lacks.
class _NoteLine extends StatelessWidget {
  const _NoteLine(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded, size: 16, color: s.onSurfaceVariant),
          const Gap(6),
          Expanded(
            child: Text(text, style: theme.textTheme.bodySmall?.copyWith(color: s.onSurfaceVariant)),
          ),
        ],
      ),
    );
  }
}

/// Shares an encrypted profile as the encrypted text it came as, or disguised as ordinary text.
class _EncryptedShare extends HookConsumerWidget {
  const _EncryptedShare({required this.name, required this.text});

  final String name;
  final String text;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final wide = ShareProfileDialog.isWide(context);
    final theme = Theme.of(context);
    final s = theme.colorScheme;
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: SizedBox(
        width: wide ? ShareProfileDialog.wideWidth : 380,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                t.pages.profiles.share.title,
                style: theme.textTheme.labelLarge?.copyWith(color: s.onSurfaceVariant),
              ),
              Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.titleLarge),
              _StealthShare(
                source: text,
                name: name,
                qrSize: 200,
                wide: wide,
                allowLock: false,
                allowBase64: false,
                sourceReadable: false,
                lockNote: t.pages.profiles.share.mode.noLockEncrypted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A share of [source] (null while it is built): the lock and disguise steps, then the result as a
/// QR code, when it is short enough, over the start of its text, to copy, send or save.
class _StealthShare extends HookConsumerWidget {
  const _StealthShare({
    required this.source,
    required this.name,
    required this.qrSize,
    this.wide = false,
    this.failure,
    this.notes = const [],
    this.initialMethod = defaultMethod,
    this.allowLock = true,
    this.allowBase64 = true,
    this.sourceReadable = true,
    this.lockNote,
  });

  final String? source;
  final String name;
  final double qrSize;

  /// The steps and the result side by side, not one over the other.
  final bool wide;

  /// Why [source] could not be built.
  final String? failure;

  /// Said over the result: what [source] lacks of what is shared.
  final List<String> notes;

  /// The disguise it starts with.
  final String? initialMethod;
  final bool allowLock;
  final bool allowBase64;

  /// Whether [source], when it has no lock step, can be read as it is.
  final bool sourceReadable;
  final String? lockNote;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final mode = t.pages.profiles.share.mode;
    final core = ref.read(hiddifyCoreServiceProvider);
    final source = this.source;
    // the device ID is ready for when the user locks a disguised text to a device
    final options = useState(
      StealthOptions(
        method: initialMethod,
        deviceId: ref.read(SubscriptionPreferences.hwid),
        lang: defaultDisguiseLang(t.$meta.locale.languageCode, ref.read(ConfigOptions.region)),
      ),
    );
    final o = options.value;
    // passwords are typed a letter at a time, and each change would encrypt again
    const wait = Duration(milliseconds: 350);
    final lockPassword = useDebounced(o.lockPassword, wait) ?? o.lockPassword;
    final openSecret = useDebounced(o.openSecret, wait) ?? o.openSecret;
    // a carrier text is typed a letter at a time too; as one string, so that it is compared by value
    final carriersNow = [for (final k in carrierKeys) o.carriers[k] ?? ''].join('\x00');
    final carriersKey = useDebounced(carriersNow, wait) ?? carriersNow;
    final carriers = useMemoized(() => Map.fromIterables(carrierKeys, carriersKey.split('\x00')), [carriersKey]);
    final allowFields = useMemoized(() => source != null && isJsonText(source), [source]);

    final locked = useFuture(
      useMemoized(() => source == null ? null : lockStage(core, source, o.lock, lockPassword), [
        source,
        o.lock,
        lockPassword,
      ]),
      preserveState: false,
    );
    final lockedText = locked.data;
    // What is disguised is always sealed for the Hiddify app (confenc open mode): with the opening
    // password, or, with none, by the app's key alone; unless the lock already sealed all of it,
    // which is not wrapped again. Only normal with no opening password is the text as it is.
    final alreadySealed = lockedText != null && hasEncryptedConfigPrefix(lockedText);
    final sealed = o.opening != OpenLock.none;
    final needEnvelope = sealed || !alreadySealed;
    final secret = sealed ? openSecret : '';
    final opened = useFuture(
      useMemoized(() => lockedText == null || !needEnvelope ? null : openStage(core, lockedText, secret), [
        lockedText,
        needEnvelope,
        secret,
      ]),
      preserveState: false,
    );
    // the prefix is never shown or shared: the receiving app knows a sealed text without it
    final bare = lockedText == null ? null : stripEncPrefix(lockedText);
    final envelope = opened.data == null ? null : stripEncPrefix(opened.data!);
    // what the methods write: with the prefix, which they keep out of sight, and which tells the
    // receiving app what the text is once the disguise is off
    final disguised = needEnvelope ? opened.data : lockedText;
    final plain = sealed ? envelope : bare; // what normal shows
    // a sealed text is base64 already: a second one would only make it longer, and no app would read it
    final base64 = useMemoized(
      () => plain == null || !allowBase64
          ? null
          : sealed || alreadySealed
          ? plain
          : base64Text(plain),
      [plain, allowBase64, sealed, alreadySealed],
    );
    // the method the core writes, and null for the two that need none
    final coreMethod = isReadableMethod(o.method) ? null : o.method;
    final eager = disguised != null && disguised.length <= eagerEncodeChars;
    final encoded = useFuture(
      useMemoized(
        () => disguised == null
            ? null
            : encodeVariants(
                core,
                disguised,
                eager ? encodifyMethods : [?coreMethod],
                lang: o.lang,
                picked: coreMethod,
                carriers: carriers,
              ).then((variants) => (of: disguised, variants: variants)),
        // the picked method is a key: only its failure is an error, so a pick asks again
        [disguised, o.lang, coreMethod, carriersKey],
      ),
    );
    // useFuture keeps its last data while the next is made, so the lengths of the other methods stay
    // when one is picked. Only what was made of this very text is shown: the text from before a
    // password was set opens without it, and must not be left there to copy or send.
    final variants = disguised != null && encoded.data?.of == disguised ? encoded.data?.variants : null;
    // a password still being typed is not in the text yet
    final passwordPending = lockPassword != o.lockPassword || openSecret != o.openSecret;
    // normal needs no encoding: it shows even while the lengths of the other methods are counted
    final text = passwordPending
        ? null
        : o.method == null
        ? plain
        : o.method == base64Method
        ? base64
        : variants?.texts[o.method];
    final error =
        locked.error ??
        (sealed || coreMethod != null ? opened.error : null) ??
        (coreMethod == null ? null : encoded.error ?? variants?.error);
    final busy =
        failure == null &&
        (source == null ||
            locked.connectionState == ConnectionState.waiting ||
            ((sealed || (coreMethod != null && needEnvelope)) && opened.connectionState == ConnectionState.waiting) ||
            (coreMethod != null && encoded.connectionState == ConnectionState.waiting) ||
            passwordPending ||
            carriersKey != carriersNow);
    final lengths = {
      for (final MapEntry(:key, :value) in (variants?.texts ?? const <String?, String>{}).entries)
        if (key != null) key: value.runes.length,
      null: ?plain?.runes.length,
      base64Method: ?base64?.runes.length,
    };

    final isJson = useMemoized(() => text != null && isJsonText(text), [text]);
    // The QR code holds the text shown, so it changes with the disguise, when that fits a code. When
    // it does not, the code holds the same content in its shortest form (Hiddify's scanner reads
    // every form), and says so. What an opening password seals stays sealed: every form here is of
    // the sealed text.
    final qrData = useMemoized(() {
      if (text == null) return null;
      // the byte limit is under any code's capacity; the package has the last word all the same
      bool fits(String v) => utf8.encode(v).length <= ShareProfileDialog.maxQrBytes && QrCodeImage.fits(v);
      final shown = compactJson(text);
      if (fits(shown)) return shown;
      // of what the picked form holds: the sealed text for a disguise
      final base = coreMethod == null || !needEnvelope ? plain : envelope;
      final shorter = [if (base != null) compactJson(base), ?variants?.texts[compressedMethod]].where(fits).toList()
        ..sort((a, b) => utf8.encode(a).length.compareTo(utf8.encode(b).length));
      return shorter.firstOrNull;
    }, [text, plain, envelope, needEnvelope, coreMethod, variants]);
    // said under the code when it is not the text shown (a JSON's indentation aside)
    final qrDiffers = qrData != null && text != null && qrData != text && !isJson;
    final rtl = coreMethod != null && o.lang == 'fa';

    // arrow keys and a TV remote's D-pad walk the controls as they are read: the steps, then the result
    final steps = FocusTraversalGroup(
      policy: ReadingOrderTraversalPolicy(),
      child: StealthPanel(
        options: o,
        onChanged: (v) => options.value = v,
        lengths: lengths,
        allowLock: allowLock,
        allowFields: allowFields,
        allowBase64: allowBase64,
        sourceReadable: sourceReadable,
        lockNote: lockNote,
      ),
    );
    final result = _ShareResult(
      busy: busy,
      error: failure ?? error?.toString(),
      notes: notes,
      text: text,
      qrData: qrData,
      qrNote: qrDiffers ? mode.qrShortest : null,
      qrSize: qrSize,
      rtl: rtl,
      invisible: o.method == 'zwc',
      name: name,
      extension: isJson ? 'json' : 'txt',
    );
    return _StepsAndResult(wide: wide, steps: steps, result: result);
  }
}

/// The steps of a share and its result: side by side where there is room (a desktop, a tablet, a TV), so that the
/// result stays in sight while the steps are changed.
class _StepsAndResult extends StatelessWidget {
  const _StepsAndResult({required this.wide, required this.steps, required this.result});

  final bool wide;
  final Widget steps;
  final Widget result;

  @override
  Widget build(BuildContext context) {
    if (wide) {
      return Padding(
        padding: const EdgeInsets.only(top: 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: 11, child: steps),
            const Gap(24),
            Expanded(flex: 9, child: result),
          ],
        ),
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [const Gap(14), steps, const Gap(16), result],
    );
  }
}

/// The result of a share: a QR code, when it is short enough, over the start of its text, to copy, send or save.
class _ShareResult extends ConsumerWidget {
  const _ShareResult({
    required this.busy,
    required this.text,
    required this.qrData,
    required this.qrSize,
    required this.name,
    required this.extension,
    this.error,
    this.qrNote,
    this.notes = const [],
    this.rtl = false,
    this.invisible = false,
  });

  /// [text] is still being made.
  final bool busy;
  final String? error;
  final String? text;

  /// What the code holds; null for a text too long for one.
  final String? qrData;

  /// Said under the code.
  final String? qrNote;
  final double qrSize;

  /// Said over the code: what the text does not have of what is shared.
  final List<String> notes;
  final bool rtl;

  /// The text hides its data in invisible characters, which do not survive SMS.
  final bool invisible;
  final String name;

  /// A saved or sent file's.
  final String extension;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final mode = t.pages.profiles.share.mode;
    final theme = Theme.of(context);
    final s = theme.colorScheme;
    final text = this.text;
    final qrData = this.qrData;
    return FocusTraversalGroup(
      policy: ReadingOrderTraversalPolicy(),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(
            begin: AlignmentDirectional.topStart,
            end: AlignmentDirectional.bottomEnd,
            colors: [s.primary.withValues(alpha: 0.55), s.tertiary.withValues(alpha: 0.45)],
          ),
        ),
        child: Padding(
          // the gradient shows as a thin glowing frame
          padding: const EdgeInsets.all(1.5),
          child: Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(color: s.surfaceContainerLow, borderRadius: BorderRadius.circular(18.5)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // an indeterminate bar animates every frame: built only while it is needed
                SizedBox(height: 2, child: busy ? const LinearProgressIndicator(minHeight: 2) : null),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.auto_awesome_rounded, size: 16, color: s.primary),
                          const Gap(8),
                          Expanded(
                            child: Text(
                              mode.result,
                              style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ],
                      ),
                      if (error case final error?) _ErrorLine(error),
                      for (final note in notes) _NoteLine(note),
                      if (text != null) ...[
                        const Gap(8),
                        AnimatedSize(
                          duration: const Duration(milliseconds: 240),
                          curve: Curves.easeOutCubic,
                          alignment: Alignment.topCenter,
                          child: qrData == null
                              ? const SizedBox(width: double.infinity)
                              : Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      // a dense code grows to the card's width, for modules a camera reads
                                      LayoutBuilder(
                                        builder: (context, box) => Center(
                                          child: Semantics(
                                            image: true,
                                            label: mode.viewQr,
                                            child: ExcludeSemantics(
                                              child: QrCodeImage(qrData, size: qrSize, maxSize: box.maxWidth),
                                            ),
                                          ),
                                        ),
                                      ),
                                      if (qrNote case final note?) ...[
                                        const Gap(6),
                                        Text(
                                          note,
                                          textAlign: TextAlign.center,
                                          style: theme.textTheme.bodySmall?.copyWith(color: s.onSurfaceVariant),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                        ),
                        // a tap opens the whole text
                        Tooltip(
                          message: mode.showAll,
                          child: FocusRingInkWell(
                            onTap: () => showDialog<void>(
                              context: context,
                              builder: (_) => _FullTextDialog(title: mode.fullText, text: text, rtl: rtl),
                            ),
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsetsDirectional.fromSTEB(12, 8, 8, 8),
                              decoration: BoxDecoration(
                                color: s.surfaceContainerHighest.withValues(alpha: 0.7),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      // only what two lines show: laying out hundreds of shaped letters
                                      // overflowed Impeller's glyph atlas ("Frame bounds are not present in
                                      // the atlas"), which drew stripes over the dialog
                                      _preview(text),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
                                      style: theme.textTheme.bodySmall?.copyWith(height: 1.6, color: s.onSurface),
                                    ),
                                  ),
                                  const Gap(6),
                                  Icon(Icons.open_in_full_rounded, size: 16, color: s.onSurfaceVariant),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const Gap(8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            _Badge(Icons.text_fields_rounded, mode.chars(n: text.runes.length)),
                            // invisible characters do not survive SMS: the count would mislead
                            if (invisible)
                              _Badge(Icons.sms_outlined, mode.sms(n: smsParts(text)), struck: mode.smsUnsupported)
                            else
                              _Badge(Icons.sms_outlined, mode.sms(n: smsParts(text))),
                          ],
                        ),
                        if (qrData == null) ...[
                          const Gap(6),
                          Text(
                            mode.tooLongForQr,
                            style: theme.textTheme.bodySmall?.copyWith(color: s.onSurfaceVariant),
                          ),
                        ],
                        const Gap(12),
                        _ConfigActions(json: text, name: name, extension: extension),
                      ],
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

/// The start of [text] for a two-line preview, cut at a whole character (not inside a surrogate
/// pair).
String _preview(String text) {
  const max = 140;
  final runes = text.runes;
  return runes.length <= max ? text : '${String.fromCharCodes(runes.take(max))}…';
}

/// The whole of a shared text, selectable, with Copy. Long text is laid out in pieces: one Text of
/// thousands of shaped letters overflows Impeller's glyph atlas.
class _FullTextDialog extends StatelessWidget {
  const _FullTextDialog({required this.title, required this.text, required this.rtl});

  final String title;
  final String text;
  final bool rtl;

  static const _piece = 400;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l = MaterialLocalizations.of(context);
    final runes = text.runes.toList();
    final pieces = [
      for (var i = 0; i < runes.length; i += _piece)
        String.fromCharCodes(runes.sublist(i, (i + _piece).clamp(0, runes.length))),
    ];
    return AlertDialog(
      title: Text(title),
      content: SizedBox(
        width: 560,
        height: 360,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.7),
            borderRadius: BorderRadius.circular(12),
          ),
          child: SelectionArea(
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: pieces.length,
              itemBuilder: (_, i) => Text(
                pieces[i],
                textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
                style: theme.textTheme.bodyMedium?.copyWith(height: 1.6),
              ),
            ),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l.closeButtonLabel)),
        FilledButton.icon(
          autofocus: true,
          icon: const Icon(Icons.copy_rounded, size: 18),
          label: Text(l.copyButtonLabel),
          onPressed: () {
            Clipboard.setData(ClipboardData(text: text));
            Navigator.of(context).pop();
          },
        ),
      ],
    );
  }
}

/// A small pill with an icon and a figure. With [struck], the figure is crossed out and [struck]
/// says why, on hover, long press, tap or focus.
class _Badge extends StatelessWidget {
  const _Badge(this.icon, this.text, {this.struck});

  final IconData icon;
  final String text;
  final String? struck;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = theme.colorScheme;
    final color = struck == null ? s.onSecondaryContainer : s.onSurfaceVariant;
    final pill = Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: struck == null ? s.secondaryContainer : s.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(struck == null ? icon : Icons.sms_failed_outlined, size: 13, color: color),
          const Gap(4),
          Text(
            text,
            style: theme.textTheme.labelSmall?.copyWith(
              color: color,
              decoration: struck == null ? null : TextDecoration.lineThrough,
              decorationColor: color,
              decorationThickness: 2,
            ),
          ),
        ],
      ),
    );
    final why = struck;
    if (why == null) return pill;
    return Tooltip(
      message: why,
      triggerMode: TooltipTriggerMode.tap,
      child: Semantics(label: '$text, $why', excludeSemantics: true, child: pill),
    );
  }
}

class _ErrorLine extends StatelessWidget {
  const _ErrorLine(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.error_outline_rounded, size: 16, color: theme.colorScheme.error),
          const Gap(6),
          Expanded(
            child: Text(text, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error)),
          ),
        ],
      ),
    );
  }
}

/// Sends [link] to Hiddify on another device on the same network: a TV's add profile sheet, or a
/// computer's "Other device". A phone scans the code the receiver shows; a computer, which has no
/// camera, types the address shown under it. The user there then imports the link.
class _SendToDevice extends HookConsumerWidget {
  const _SendToDevice(this.link);

  final String link;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final text = t.pages.profiles.share.toDevice;
    final sending = useState(false);

    Future<void> send() async {
      if (sending.value) return;
      final address = PlatformUtils.isDesktop
          ? await showDialog<String>(context: context, builder: (_) => const _ReceiverAddressDialog())
          : await ref.read(dialogNotifierProvider.notifier).showQrScanner(hint: text.scanHint);
      if (address == null || !context.mounted) return;
      sending.value = true;
      final result = await sendLinkToTv(address, link);
      if (!context.mounted) return;
      sending.value = false;
      final notifications = ref.read(inAppNotificationControllerProvider);
      switch (result) {
        case SendToTvResult.sent:
          notifications.showSuccessToast(text.sent);
        case SendToTvResult.notTvCode:
          notifications.showErrorToast(text.notCode);
        case SendToTvResult.expired:
          notifications.showErrorToast(text.expired);
        case SendToTvResult.busy:
          notifications.showErrorToast(text.busy);
        case SendToTvResult.unreachable:
          notifications.showErrorToast(text.unreachable);
      }
    }

    return FilledButton.tonalIcon(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(40),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      onPressed: sending.value ? null : send,
      icon: sending.value
          ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
          : const Icon(Icons.devices_rounded),
      label: Text(text.button),
    );
  }
}

/// Asks for the address another device shows to receive a link, as it shows it
/// ("192.168.1.20:41234/123456"). Pops it, or null.
class _ReceiverAddressDialog extends HookConsumerWidget {
  const _ReceiverAddressDialog();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final text = t.pages.profiles.share.toDevice;
    final controller = useTextEditingController();
    void submit() {
      if (controller.text.trim().isNotEmpty) Navigator.of(context).pop(controller.text.trim());
    }

    return AlertDialog(
      icon: const Icon(Icons.devices_rounded),
      title: Text(text.button),
      content: ConstrainedBox(
        constraints: AlertDialogConst.boxConstraints,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(text.typeHint),
            const Gap(16),
            TextField(
              controller: controller,
              autofocus: true,
              textDirection: TextDirection.ltr,
              keyboardType: TextInputType.url,
              style: const TextStyle(fontFamily: 'monospace'),
              decoration: InputDecoration(
                labelText: text.typeLabel,
                hintText: '192.168.1.20:41234/123456',
                border: const OutlineInputBorder(),
              ),
              onSubmitted: (_) => submit(),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(t.common.cancel)),
        FilledButton(onPressed: submit, child: Text(text.send)),
      ],
    );
  }
}

/// What can be done with the result, as one row of small buttons: copy and send as text (when it
/// fits the clipboard), send as a file (where the platform's share sheet takes files) and save.
class _ConfigActions extends HookConsumerWidget {
  const _ConfigActions({required this.json, required this.name, this.extension = 'json'});

  final String json;
  final String name;

  /// The saved and shared file's extension: `txt` for a stealthy share that is not JSON.
  final String extension;

  /// Share sheets that take a file: Linux has none, and Windows' does not take files.
  static bool get _canShareFiles => PlatformUtils.isAndroid || PlatformUtils.isIOS || PlatformUtils.isMacOS;

  String get _fileName {
    final safe = name.replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1f]'), '_').trim();
    return '${safe.isEmpty ? 'profile' : safe}.$extension';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final share = t.pages.profiles.share;
    final copied = _useCopiedFlag();
    final fits = json.length <= ShareProfileDialog.maxClipboardChars;
    final notifications = ref.read(inAppNotificationControllerProvider);

    Future<void> copy() async {
      try {
        await Clipboard.setData(ClipboardData(text: json));
        copied.show();
      } on PlatformException {
        notifications.showInfoToast(t.common.msg.export.clipboard.contentTooLarge);
      }
    }

    Future<void> shareFile() async {
      final file = File('${(await getTemporaryDirectory()).path}/$_fileName');
      await file.writeAsString(json);
      // text/plain, not application/json: Android lists only the apps that take the type, and
      // many (Telegram among them) do not take JSON
      await UriUtils.tryShareFile(file.uri, mimeType: 'text/plain');
    }

    Future<void> save() async {
      try {
        final bytes = utf8.encode(json);
        // the picker writes the bytes itself, on every platform
        final saved = await FilePicker.saveFile(fileName: _fileName, bytes: bytes);
        if (saved == null) return;
        notifications.showSuccessToast(t.common.msg.export.file.success);
      } catch (_) {
        notifications.showErrorToast(t.common.msg.export.file.failure);
      }
    }

    Future<void> shareText() => SharePlus.instance.share(ShareParams(text: json));

    {
      // one small row; each way out says in its name what it sends, the text or a file, and in
      // its tooltip the rest
      final ways = [
        if (fits)
          _WayButton(
            primary: true,
            icon: copied.value ? Icons.check_rounded : Icons.content_copy_rounded,
            label: copied.value ? t.dialogs.qrCode.copied : share.copy,
            onTap: copy,
          ),
        if (fits)
          _WayButton(
            icon: Icons.chat_bubble_outline_rounded,
            label: share.mode.shareText,
            tooltip: share.mode.shareTextHint,
            onTap: shareText,
          ),
        if (_canShareFiles)
          _WayButton(
            icon: Icons.attach_file_rounded,
            label: share.mode.shareFile,
            tooltip: share.mode.shareFileHint(ext: extension),
            onTap: shareFile,
          ),
        _WayButton(
          icon: Icons.save_alt_rounded,
          label: share.mode.saveDevice,
          tooltip: share.mode.saveDeviceHint(ext: extension),
          onTap: save,
        ),
      ];
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (i, way) in ways.indexed) ...[if (i > 0) const Gap(6), Expanded(child: way)],
        ],
      );
    }
  }
}

/// A plain ring around a button that has the keyboard's or a TV remote's focus.
ButtonStyle _focusRing(ColorScheme s) => ButtonStyle(
  side: WidgetStateProperty.resolveWith(
    (states) => states.contains(WidgetState.focused) ? BorderSide(color: s.onSurface, width: 2.5) : null,
  ),
);

/// One way to send the result out, as a small button: its icon over a short name, the rest in its
/// tooltip. The [primary] one is filled.
class _WayButton extends StatelessWidget {
  const _WayButton({required this.icon, required this.label, required this.onTap, this.tooltip, this.primary = false});

  final IconData icon;
  final String label;
  final String? tooltip;
  final bool primary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = theme.colorScheme;
    final color = primary ? s.onPrimary : s.onSecondaryContainer;
    final button = Semantics(
      container: true,
      button: true,
      label: tooltip == null ? label : '$label, $tooltip',
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: primary ? s.primary : s.secondaryContainer,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: FocusRingInkWell(
          onTap: onTap,
          child: ConstrainedBox(
            // large enough for a finger
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 17, color: color),
                  const Gap(3),
                  // a name is never cut: one too wide for its button is drawn smaller
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      maxLines: 1,
                      softWrap: false,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: color,
                        letterSpacing: 0,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    return tooltip == null ? button : Tooltip(message: tooltip, excludeFromSemantics: true, child: button);
  }
}

/// The local proxy for this device and for other devices on the network, one tab each. Shown when
/// the user picks proxy mode ([onPick]), from the Manual tab on the home page, and from LAN sharing
/// ([otherDevices]). In VPN mode this device's apps already go through the VPN, so only other
/// devices are shown, without the tabs.
class ProxyDialog extends HookConsumerWidget {
  const ProxyDialog({super.key, this.onPick = false, this.otherDevices = false});

  final bool onPick;
  final bool otherDevices;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final other = useState(otherDevices);
    final mode = ref.watch(ConfigOptions.serviceMode);
    if (mode == ServiceMode.tun || mode == ServiceMode.router) return const LanSharingQrDialog();
    final header = Consumer(
      builder: (context, ref, _) {
        final t = ref.watch(translationsProvider).requireValue;
        return SizedBox(
          width: double.infinity,
          child: SegmentedButton<bool>(
            showSelectedIcon: false,
            segments: [
              ButtonSegment(value: false, label: Text(t.dialogs.localProxy.thisDevice)),
              ButtonSegment(value: true, label: Text(t.dialogs.localProxy.otherDevices)),
            ],
            selected: {other.value},
            onSelectionChanged: (value) => other.value = value.first,
          ),
        );
      },
    );
    return other.value ? LanSharingQrDialog(header: header) : LocalProxyDialog(onPick: onPick, header: header);
  }
}

/// What another device on the local network needs to use the shared proxy: a code to scan, and the
/// values to enter by hand. It opens at once and looks up this device's local IP while open. The
/// network's port always asks for the password.
class LanSharingQrDialog extends HookConsumerWidget {
  const LanSharingQrDialog({super.key, this.header});

  final Widget? header;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final theme = Theme.of(context);
    // One lookup per opening. The time limit keeps a core that never answers from leaving the
    // dialog loading forever.
    final lookup = useFuture(
      useMemoized(() => _findLanIp(ref).timeout(const Duration(seconds: 10), onTimeout: () => null)),
    );
    // Null while the lookup runs. A lookup that ends without an address gets 127.0.0.1, the same
    // answer the core gives when this device has no local network.
    final ip = lookup.connectionState == ConnectionState.done ? (lookup.data ?? InternetAddress.loopbackIPv4) : null;
    // the network has a port of its own, apart from this device's
    final port = ref.watch(ConfigOptions.lanSharingPort);
    final secret = ref.watch(ConfigOptions.lanSharingPassword);
    final shared = ref.watch(ConfigOptions.allowConnectionFromLan);
    Future<void> turnOn() => ref.read(ConfigOptions.allowConnectionFromLan.notifier).update(true);
    // The device that scans would reach itself at 127.0.0.1, so that gets no code and no link.
    final host = ip == null || ip.isLoopback ? null : ip.address;
    const name = QrCodeDialogConst.lanProfileName;
    final link = host == null ? null : 'socks://${_userInfo(secret)}$host:$port#$name';

    final content = Column(
      children: [
        if (link != null) QrCodeImage('#profile-title: $name\n$link') else _QrPlaceholder(loading: ip == null),
        const Gap(10),
        Text(
          t.dialogs.qrCode.lanLine,
          style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          textAlign: TextAlign.center,
        ),
        const Gap(14),
        _ProxyFields(
          hostLabel: t.dialogs.qrCode.ip,
          host: ip?.address,
          port: port,
          onPortSaved: ref.read(ConfigOptions.lanSharingPort.notifier).update,
          // one the user removed in the settings leaves the port open to the whole network
          password: secret.isEmpty ? null : secret,
          onSetPassword: () => ref.read(ConfigOptions.lanSharingPassword.notifier).update(generateProxySecret()),
        ),
      ],
    );

    return _ProxyDialogFrame(
      header: header,
      links: host == null ? null : (telegram: _telegramLink(host, port, secret), full: link!),
      // while it is off there is no link to copy
      copyLink: shared,
      children: [
        if (shared)
          content
        else
          // what turning it on gives, faint and out of reach, under the button that does it
          Stack(
            alignment: Alignment.center,
            children: [
              Opacity(opacity: .25, child: IgnorePointer(child: content)),
              FilledButton.icon(
                onPressed: turnOn,
                icon: const Icon(Icons.power_settings_new_rounded, size: 18),
                label: Text(t.dialogs.localProxy.turnOnSharing),
              ),
            ],
          ),
      ],
    );
  }
}

/// What other apps on this device need to use the local proxy: proxy mode routes nothing by itself,
/// each app is set to use it in its own settings. [onPick] offers not to show it again on picking
/// proxy mode.
class LocalProxyDialog extends ConsumerWidget {
  const LocalProxyDialog({super.key, this.onPick = false, this.header});

  final bool onPick;
  final Widget? header;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final port = ref.watch(ConfigOptions.mixedPort);
    final auth = ref.watch(ConfigOptions.localProxyAuth);
    // the one secret of the user "hiddify", shared with the local network's port
    final secret = ref.watch(ConfigOptions.lanSharingPassword);
    // the local port asks for the secret only while the user has it ask
    final asked = auth ? secret : '';
    const host = '127.0.0.1';
    final link = 'socks://${_userInfo(asked)}$host:$port#${QrCodeDialogConst.localhostProfileName}';

    // A password that is asked must exist: one the user removed in the settings gets a new one.
    Future<void> setPassword() async {
      if (secret.isEmpty) await ref.read(ConfigOptions.lanSharingPassword.notifier).update(generateProxySecret());
      await ref.read(ConfigOptions.localProxyAuth.notifier).update(true);
    }

    return _ProxyDialogFrame(
      header: header,
      links: (telegram: _telegramLink(host, port, asked), full: link),
      footer: onPick ? const _DontShowAgain() : null,
      children: [
        _Steps(t.dialogs.localProxy.steps),
        const Gap(16),
        _ProxyFields(
          hostLabel: t.dialogs.localProxy.server,
          host: host,
          port: port,
          onPortSaved: ref.read(ConfigOptions.mixedPort.notifier).update,
          password: asked.isEmpty ? null : asked,
          onSetPassword: setPassword,
          // the local port need not ask: the secret stays for the local network's port
          onRemovePassword: () => ref.read(ConfigOptions.localProxyAuth.notifier).update(false),
        ),
      ],
    );
  }
}

/// The two links of a proxy dialog's Copy link menu.
typedef _Links = ({String telegram, String full});

/// A proxy dialog: [header] (the tabs), [children], [footer], then Copy link — off while [links]
/// is null, and left out unless [copyLink] — and Close.
class _ProxyDialogFrame extends StatelessWidget {
  const _ProxyDialogFrame({
    required this.header,
    required this.links,
    required this.children,
    this.footer,
    this.copyLink = true,
  });

  final Widget? header;
  final _Links? links;
  final List<Widget> children;
  final Widget? footer;
  final bool copyLink;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: SizedBox(
        width: 360,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (header case final header?) ...[header, const Gap(20)],
              ...children,
              if (footer case final footer?) ...[const Gap(8), footer],
              const Gap(12),
              Row(
                children: [
                  if (copyLink) _CopyLinkButton(links),
                  const Spacer(),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(MaterialLocalizations.of(context).closeButtonLabel),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Copy link: a menu of the Telegram and the full link. Picking one closes it and the button says
/// Copied for a moment.
class _CopyLinkButton extends HookConsumerWidget {
  const _CopyLinkButton(this.links);

  final _Links? links;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = ref.watch(translationsProvider).requireValue.dialogs.localProxy;
    final copied = _useCopiedFlag();
    final links = this.links;
    void copy(String value) {
      Clipboard.setData(ClipboardData(text: value));
      copied.show();
    }

    return MenuAnchor(
      menuChildren: [
        if (links != null) ...[
          MenuItemButton(
            leadingIcon: const Icon(Icons.telegram, color: _telegramBlue),
            onPressed: () => copy(links.telegram),
            child: Text(text.telegramLink),
          ),
          MenuItemButton(
            leadingIcon: const Icon(Icons.link_rounded),
            onPressed: () => copy(links.full),
            child: Text(text.fullLink),
          ),
        ],
      ],
      builder: (context, menu, _) => TextButton(
        onPressed: links == null ? null : () => menu.isOpen ? menu.close() : menu.open(),
        child: _CopiedSwap(label: text.copyLink, copied: copied.value, alignment: Alignment.center),
      ),
    );
  }
}

/// The copyable values of a proxy: [host] (null while it is looked up) and [port], then the user
/// and [password], or, while no password is asked ([password] null), a warning with [onSetPassword].
/// The port and the password are edited in place; the password is seen only while edited. While it
/// is edited, [onRemovePassword], when given, stops asking for it.
class _ProxyFields extends HookConsumerWidget {
  const _ProxyFields({
    required this.hostLabel,
    required this.host,
    required this.port,
    required this.onPortSaved,
    required this.password,
    required this.onSetPassword,
    this.onRemovePassword,
  });

  final String hostLabel;
  final String? host;
  final int port;
  final Future<void> Function(int) onPortSaved;
  final String? password;
  final VoidCallback onSetPassword;
  final Future<void> Function()? onRemovePassword;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final text = t.dialogs.localProxy;
    final editing = useState<_Field?>(null);
    final host = this.host;
    final password = this.password;
    const username = 'hiddify';

    Widget editor(_Field field) => _FieldEditor(
      label: field == _Field.port ? t.dialogs.qrCode.port : t.dialogs.qrCode.password,
      initial: field == _Field.port ? '$port' : password ?? '',
      mono: field == _Field.password,
      validate: (value) => switch (field) {
        _Field.port => switch (int.tryParse(value)) {
          final p? when p >= 1024 && p <= 65535 => null,
          _ => text.portRange,
        },
        _Field.password => value.length < 4 ? text.passwordTooShort : null,
      },
      onSave: (value) async {
        if (field == _Field.port) {
          await onPortSaved(int.parse(value));
        } else {
          await ref.read(ConfigOptions.lanSharingPassword.notifier).update(value);
        }
        editing.value = null;
      },
      onCancel: () => editing.value = null,
      remove: switch ((field, onRemovePassword)) {
        (_Field.password, final remove?) => (
          label: text.removePassword,
          onRemove: () async {
            await remove();
            editing.value = null;
          },
        ),
        _ => null,
      },
    );
    Widget edit(_Field field) => _TileIcon(text.edit, Icons.edit_outlined, () => editing.value = field);

    return AnimatedSize(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: Column(
        children: [
          if (editing.value == _Field.port)
            editor(_Field.port)
          else
            Row(
              children: [
                Expanded(
                  child: _CopyTile(
                    label: hostLabel,
                    value: host != null
                        ? _Value(host)
                        // Held at the text's line height so the tile keeps its height once the IP lands.
                        : const SizedBox(
                            height: 24,
                            child: Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: ShimmerSkeleton(width: 96, height: 16),
                            ),
                          ),
                    copyText: host,
                  ),
                ),
                const Gap(8),
                IntrinsicWidth(
                  child: _CopyTile(
                    label: t.dialogs.qrCode.port,
                    value: _Value('$port'),
                    copyText: '$port',
                    action: edit(_Field.port),
                  ),
                ),
              ],
            ),
          const Gap(8),
          if (password == null)
            _NoPasswordBar(text.noPassword, action: text.setPassword, onAction: onSetPassword)
          else if (editing.value == _Field.password)
            editor(_Field.password)
          else
            Row(
              children: [
                IntrinsicWidth(
                  child: _CopyTile(label: t.dialogs.qrCode.username, value: const _Value(username), copyText: username),
                ),
                const Gap(8),
                Expanded(
                  child: _CopyTile(
                    label: t.dialogs.qrCode.password,
                    value: const _Value('••••••••'),
                    copyText: password,
                    action: edit(_Field.password),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

/// A link that adds the proxy to Telegram, with the user and [secret] when there is one.
String _telegramLink(String host, int port, String secret) => Uri(
  scheme: 'tg',
  host: 'socks',
  queryParameters: {
    'server': host,
    'port': '$port',
    if (secret.isNotEmpty) ...{'user': 'hiddify', 'pass': secret},
  },
).toString();

/// The values of the local proxy dialog that can be edited.
enum _Field { port, password }

/// Telegram's own blue, beside its link.
const _telegramBlue = Color(0xFF2AABEE);

/// A value while it is edited, in place of its tile. [validate] says what is wrong with the text, or
/// null; only a valid text can be saved, and the error shows only for an invalid one.
class _FieldEditor extends HookWidget {
  const _FieldEditor({
    required this.label,
    required this.initial,
    required this.validate,
    required this.onSave,
    required this.onCancel,
    this.mono = false,
    this.remove,
  });

  final String label;
  final String initial;
  final String? Function(String) validate;
  final ValueChanged<String> onSave;
  final VoidCallback onCancel;
  final bool mono;

  /// An action under the field that clears the value instead of saving one.
  final ({String label, VoidCallback onRemove})? remove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final controller = useTextEditingController(text: initial);
    useListenable(controller);
    final value = controller.text.trim();
    final error = validate(value);
    void save() {
      if (error == null) onSave(value);
    }

    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: error != null ? theme.colorScheme.error : theme.colorScheme.primary, width: 2),
    );
    final style = theme.textTheme.bodyLarge;
    final field = TextField(
      controller: controller,
      autofocus: true,
      textDirection: TextDirection.ltr,
      keyboardType: mono ? TextInputType.visiblePassword : TextInputType.number,
      inputFormatters: mono ? null : [FilteringTextInputFormatter.digitsOnly],
      style: mono ? ProxySecretText.styleOf(style) : style,
      onSubmitted: (_) => save(),
      decoration: InputDecoration(
        labelText: label,
        floatingLabelBehavior: FloatingLabelBehavior.always,
        errorText: error,
        enabledBorder: border,
        focusedBorder: border,
        errorBorder: border,
        focusedErrorBorder: border,
        contentPadding: const EdgeInsetsDirectional.fromSTEB(12, 14, 4, 14),
        suffixIcon: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: MaterialLocalizations.of(context).cancelButtonLabel,
              onPressed: onCancel,
              icon: const Icon(Icons.close_rounded),
              visualDensity: VisualDensity.compact,
            ),
            IconButton.filled(
              tooltip: MaterialLocalizations.of(context).saveButtonLabel,
              onPressed: error == null ? save : null,
              // the app's icon theme would tint it like the surface around it
              icon: Icon(Icons.check_rounded, color: error == null ? theme.colorScheme.onPrimary : null),
              visualDensity: VisualDensity.compact,
            ),
            const Gap(10),
          ],
        ),
      ),
    );
    final remove = this.remove;
    if (remove == null) return field;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        field,
        TextButton.icon(
          style: TextButton.styleFrom(foregroundColor: theme.colorScheme.error, visualDensity: VisualDensity.compact),
          onPressed: remove.onRemove,
          icon: const Icon(Icons.lock_open_rounded, size: 18),
          label: Text(remove.label),
        ),
      ],
    );
  }
}

/// Under the local proxy's address while it asks for no password, with the action that turns it on.
class _NoPasswordBar extends StatelessWidget {
  const _NoPasswordBar(this.text, {required this.action, required this.onAction});

  final String text;
  final String action;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final error = theme.colorScheme.error;
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(14, 2, 4, 2),
      decoration: BoxDecoration(color: error.withValues(alpha: .14), borderRadius: BorderRadius.circular(12)),
      child: Row(
        children: [
          Expanded(
            child: Text(text, style: theme.textTheme.bodyMedium?.copyWith(color: error)),
          ),
          TextButton(
            style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
            onPressed: onAction,
            child: Text(action),
          ),
        ],
      ),
    );
  }
}

/// In the local proxy dialog shown on picking proxy mode, over its buttons: not to show it then again.
class _DontShowAgain extends ConsumerWidget {
  const _DontShowAgain();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final theme = Theme.of(context);
    final hide = ref.watch(ConfigOptions.hideLocalProxyOnPick);
    void toggle() => ref.read(ConfigOptions.hideLocalProxyOnPick.notifier).update(!hide);
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: toggle,
        child: Padding(
          padding: const EdgeInsetsDirectional.only(end: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Checkbox(value: hide, onChanged: (_) => toggle(), visualDensity: VisualDensity.compact),
              Text(
                t.dialogs.localProxy.dontShowAgain,
                style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The steps of a setup, each by its number.
class _Steps extends StatelessWidget {
  const _Steps(this.steps);

  final List<String> steps;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, step) in steps.indexed)
          Padding(
            padding: EdgeInsets.only(top: i == 0 ? 0 : 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 22,
                  height: 22,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: colors.primary.withValues(alpha: .14), shape: BoxShape.circle),
                  child: Text(
                    '${i + 1}',
                    style: theme.textTheme.labelMedium?.copyWith(color: colors.primary, fontWeight: FontWeight.w700),
                  ),
                ),
                const Gap(10),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 1),
                    child: Text(step, style: theme.textTheme.bodyMedium),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// The user and secret of a socks link, or none when the proxy has no secret.
String _userInfo(String secret) => secret.isEmpty ? '' : 'hiddify:${Uri.encodeComponent(secret)}@';

/// This device's address on the local network as the core reports it, or null if the core can't say.
Future<InternetAddress?> _findLanIp(WidgetRef ref) async {
  final result = await ref.read(hiddifyCoreServiceProvider).getLANIP().run();
  return result.fold((_) => null, (r) => InternetAddress.tryParse(r.ip));
}

class QrCodeImage extends HookConsumerWidget {
  const QrCodeImage(this.data, {this.size = QrCodeDialogConst.qrBoxSize, this.maxSize});

  final String data;
  final double size;

  /// A dense code grows up to this, so that its modules stay wide enough for a camera.
  final double? maxSize;

  /// Up to this version the logo sits in the middle, on a code with error correction to spare for
  /// it. A denser code has none: the logo would cover too many of its small modules, and the
  /// lower error correction makes it a smaller code with larger modules.
  static const _logoMaxVersion = 10;

  /// A dense code grows, where there is room, until a module is this wide, in logical pixels.
  static const _module = 4.0;

  /// The widest a dense code grows.
  static const _maxBox = 344.0;

  /// The white margin a scanner needs around the code is four modules, kept between these.
  static const _minQuiet = 12.0;
  static const _maxQuiet = 16.0;

  /// Up to this version a code without a logo keeps the medium error correction; a denser one has
  /// the lowest, which makes it a smaller code with larger modules. On a screen little is lost.
  static const _mediumMaxVersion = 14;

  /// Whether [data] fits a QR code at all, at the lowest error correction this widget falls back to.
  static bool fits(String data) => _make(data, QrErrorCorrectLevel.L) != null;

  static QrImage? _make(String data, int level) {
    try {
      return QrImage(QrCode.fromData(data: data, errorCorrectLevel: level));
    } catch (_) {
      return null; // too long for a code at this level
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The code always sits on white so any scanner reads it, so its colors come from the
    // light tones of the theme's primary color, whatever the app's own brightness is.
    final colors = ColorScheme.fromSeed(seedColor: Theme.of(context).colorScheme.primary);
    final (image, logo) = useMemoized(() {
      final spare = _make(data, QrErrorCorrectLevel.Q);
      if (spare != null && spare.typeNumber <= _logoMaxVersion) return (spare, true);
      final medium = _make(data, QrErrorCorrectLevel.M);
      if (medium != null && medium.typeNumber <= _mediumMaxVersion) return (medium, false);
      return (_make(data, QrErrorCorrectLevel.L) ?? medium, false);
    }, [data]);
    // never an error box: what no code holds is said in words, in the code's place
    if (image == null) {
      final theme = Theme.of(context);
      return Container(
        width: size,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.qr_code_2_rounded, color: theme.colorScheme.onSurfaceVariant),
            const Gap(6),
            Text(
              ref.watch(translationsProvider).requireValue.pages.profiles.share.mode.tooLongForQr,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
          ],
        ),
      );
    }

    // The box is made for the code, not the code scaled into a box: a module is a whole number of
    // device pixels, and the box is the modules and the quiet zone around them, nothing more.
    final n = image.moduleCount;
    final pixelRatio = MediaQuery.devicePixelRatioOf(context);
    double moduleIn(double width) => ((width - 2 * _minQuiet) / n * pixelRatio).floorToDouble() / pixelRatio;
    final room = (maxSize == null || maxSize! < size ? size : maxSize!).clamp(size, _maxBox < size ? size : _maxBox);
    var module = moduleIn(size);
    // a dense code takes the room there is, up to modules a camera reads with ease
    if (module < _module) module = moduleIn(room).clamp(module, _module);
    if (module <= 0) module = (size - 2 * _minQuiet) / n; // more modules than pixels: as it comes
    final quiet = (4 * module).clamp(_minQuiet, _maxQuiet);
    final box = n * module + 2 * quiet;
    final logoSize = (box * 0.21).clamp(36.0, 44.0);

    return Container(
      width: box,
      height: box,
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size.square(box),
            painter: _QrPainter(image, eyes: colors.primary, modules: colors.onSurface, module: module, origin: quiet),
          ),
          if (logo)
            Container(
              width: logoSize,
              height: logoSize,
              padding: EdgeInsets.all(logoSize * 0.18),
              decoration: BoxDecoration(
                color: colors.primary,
                borderRadius: BorderRadius.circular(logoSize * 0.3),
                border: Border.all(color: Colors.white, width: 3),
              ),
              child: Assets.images.logo.svg(colorFilter: ColorFilter.mode(colors.onPrimary, BlendMode.srcIn)),
            ),
        ],
      ),
    );
  }
}

/// Paints a QR code's modules as plain squares, each [module] wide from [origin]: every module is
/// as wide as every other, however dense the code, and the three finder patterns are standard
/// square eyes, drawn module by module like the rest (a stroked outline is no longer three modules
/// wide at a pixel or two a module).
class _QrPainter extends CustomPainter {
  const _QrPainter(this.image, {required this.eyes, required this.modules, required this.module, required this.origin});

  final QrImage image;
  final Color eyes;
  final Color modules;
  final double module;
  final double origin;

  bool _inEye(int row, int col) {
    final n = image.moduleCount;
    return (row < 7 && col < 7) || (row < 7 && col >= n - 7) || (row >= n - 7 && col < 7);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final n = image.moduleCount;
    final eyePaint = Paint()
      ..color = eyes
      ..isAntiAlias = false;
    final modulePaint = Paint()
      ..color = modules
      ..isAntiAlias = false;
    for (var row = 0; row < n; row++) {
      var col = 0;
      while (col < n) {
        if (!image.isDark(row, col)) {
          col++;
          continue;
        }
        // a run of dark modules of one kind is one rectangle
        final eye = _inEye(row, col);
        final start = col;
        while (col < n && image.isDark(row, col) && _inEye(row, col) == eye) {
          col++;
        }
        canvas.drawRect(
          Rect.fromLTWH(origin + start * module, origin + row * module, (col - start) * module, module),
          eye ? eyePaint : modulePaint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_QrPainter old) =>
      old.image != image || old.eyes != eyes || old.modules != modules || old.module != module || old.origin != origin;
}

/// Holds the QR code's place, at its size: loading, or saying there's no local network to share on.
class _QrPlaceholder extends ConsumerWidget {
  const _QrPlaceholder({required this.loading});

  final bool loading;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final theme = Theme.of(context);

    return Container(
      width: QrCodeDialogConst.qrBoxSize,
      height: QrCodeDialogConst.qrBoxSize,
      alignment: Alignment.center,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
      ),
      child: loading
          ? const CircularProgressIndicator()
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.wifi_off_rounded, size: 44, color: theme.colorScheme.onSurfaceVariant),
                const Gap(10),
                Text(t.dialogs.qrCode.noLocalNetwork, style: theme.textTheme.titleSmall, textAlign: TextAlign.center),
              ],
            ),
    );
  }
}

/// A labelled value that copies [copyText] when tapped. Without [copyText] it isn't tappable.
class _CopyTile extends HookWidget {
  const _CopyTile({required this.label, required this.value, required this.copyText, this.action});

  final String label;
  final Widget value;
  final String? copyText;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final copied = _useCopiedFlag();
    final copyText = this.copyText;

    return Material(
      color: theme.colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: copyText == null
            ? null
            : () {
                Clipboard.setData(ClipboardData(text: copyText));
                copied.show();
              },
        child: Padding(
          // The action's own padding stands in for the end padding.
          padding: EdgeInsetsDirectional.fromSTEB(12, 6, action == null ? 12 : 2, 6),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _CopiedSwap(
                      label: label,
                      copied: copied.value,
                      style: theme.textTheme.labelMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                    ),
                    const Gap(2),
                    value,
                  ],
                ),
              ),
              ?action,
            ],
          ),
        ),
      ),
    );
  }
}

/// A proxy secret as it is, in a monospace font that keeps look-alike characters apart. A generated
/// one is in parts of four joined by dashes (generateProxySecret), so it needs no spacing here.
class ProxySecretText extends StatelessWidget {
  const ProxySecretText(this.secret, {super.key, this.style});

  final String secret;
  final TextStyle? style;

  /// [base] in the monospace look of a secret.
  static TextStyle? styleOf(TextStyle? base) =>
      base?.copyWith(fontFamily: 'monospace', fontFeatures: const [FontFeature.tabularFigures()], letterSpacing: .5);

  @override
  Widget build(BuildContext context) =>
      Text(secret, textDirection: TextDirection.ltr, style: styleOf(style ?? Theme.of(context).textTheme.bodyLarge));
}

/// An icon button of a credential tile.
class _TileIcon extends StatelessWidget {
  const _TileIcon(this.tooltip, this.icon, this.onPressed);

  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: tooltip,
    onPressed: onPressed,
    icon: Icon(icon),
    iconSize: 20,
    padding: EdgeInsets.zero,
    constraints: const BoxConstraints.tightFor(width: 40, height: 40),
    style: IconButton.styleFrom(tapTargetSize: MaterialTapTargetSize.shrinkWrap),
  );
}

/// A tile's value text.
class _Value extends StatelessWidget {
  const _Value(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      // Addresses and passwords read left to right in every language.
      textDirection: TextDirection.ltr,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: Theme.of(context).textTheme.bodyLarge,
    );
  }
}

/// A flag that turns itself off a moment after each [show], for a short "copied" confirmation.
({bool value, VoidCallback show}) _useCopiedFlag() {
  final copied = useState(false);
  final timer = useRef<Timer?>(null);
  useEffect(
    () =>
        () => timer.value?.cancel(),
    const [],
  );
  return (
    value: copied.value,
    show: () {
      copied.value = true;
      timer.value?.cancel();
      timer.value = Timer(const Duration(milliseconds: 1400), () => copied.value = false);
    },
  );
}

/// Shows [label], or a green "Copied" in its place while [copied] is true. Keeps the size of
/// the wider of the two so nothing around it shifts.
class _CopiedSwap extends ConsumerWidget {
  const _CopiedSwap({
    required this.label,
    required this.copied,
    this.style,
    this.alignment = AlignmentDirectional.centerStart,
  });

  final String label;
  final bool copied;
  final TextStyle? style;
  final AlignmentGeometry alignment;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final theme = Theme.of(context);
    // M3 has no success color role; these greens stay readable on light and dark surfaces.
    final green = theme.brightness == Brightness.dark ? Colors.green.shade300 : Colors.green.shade800;
    const duration = Duration(milliseconds: 200);

    // The hidden text is still laid out to hold the size, so keep it out of hit tests and semantics.
    Widget slot(Widget child, {required bool visible, required Offset hiddenOffset}) => IgnorePointer(
      ignoring: !visible,
      child: ExcludeSemantics(
        excluding: !visible,
        child: AnimatedSlide(
          offset: visible ? Offset.zero : hiddenOffset,
          duration: duration,
          child: AnimatedOpacity(opacity: visible ? 1 : 0, duration: duration, child: child),
        ),
      ),
    );

    return Stack(
      alignment: alignment,
      children: [
        slot(
          Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: style),
          visible: !copied,
          hiddenOffset: const Offset(0, -0.4),
        ),
        slot(
          Semantics(
            liveRegion: true,
            child: Text(
              t.dialogs.qrCode.copied,
              maxLines: 1,
              style: (style ?? DefaultTextStyle.of(context).style).copyWith(color: green),
            ),
          ),
          visible: copied,
          hiddenOffset: const Offset(0, 0.4),
        ),
      ],
    );
  }
}
