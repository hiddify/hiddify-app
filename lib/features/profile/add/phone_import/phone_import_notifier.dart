import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/features/profile/add/phone_import/phone_import_server.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service_provider.dart';
import 'package:hiddify/utils/platform_utils.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'phone_import_notifier.g.dart';

/// Whether this is an Android TV, which shows the code to send it a link from a phone by itself.
@Riverpod(keepAlive: true)
Future<bool> isAndroidTv(Ref ref) => isAndroidTelevision();

/// [isAndroidTv] for code without a ref; the platform is asked once.
Future<bool> isAndroidTelevision() => _isTelevision ??= _askIsTelevision();

Future<bool>? _isTelevision;

Future<bool> _askIsTelevision() async {
  if (!PlatformUtils.isAndroid) return false;
  try {
    return await const MethodChannel('com.hiddify.app/platform').invokeMethod<bool>('is_television') ?? false;
  } on PlatformException {
    return false;
  }
}

/// What the receiving side shows: a TV speaks of a phone, a computer of any other device.
typedef ReceiverText = ({
  String title,
  String scan,
  String sameNetwork,
  String noNetwork,
  String locked,
  String received,
  String Function({required Object address}) from,
  PhoneImportPageText page,
});

/// [ReceiverText] in the language of [t]: a computer's on desktop, a TV's elsewhere.
ReceiverText receiverText(Translations t) {
  final lang = t.$meta.locale.languageCode;
  final rtl = const {'ar', 'fa', 'he', 'ur'}.contains(lang);
  if (PlatformUtils.isDesktop) {
    final text = t.pages.profiles.fromDevice;
    final page = text.page;
    final steps = page.steps;
    return (
      title: text.title,
      scan: text.scan,
      sameNetwork: text.sameNetwork,
      noNetwork: text.noNetwork,
      locked: text.locked,
      received: text.received,
      from: text.from,
      page: (
        lang: lang,
        rtl: rtl,
        title: page.title,
        intro: page.intro,
        network: (title: steps.network.title, body: steps.network.body),
        copy: (title: steps.copy.title, body: steps.copy.body),
        paste: (title: steps.paste.title, body: steps.paste.body),
        confirm: (title: steps.confirm.title, body: steps.confirm.body),
        label: page.label,
        hint: page.hint,
        send: page.send,
        sentTitle: page.sentTitle,
        sent: page.sent,
        empty: page.empty,
        footer: page.footer,
      ),
    );
  }
  final text = t.pages.profiles.fromPhone;
  final page = text.page;
  final steps = page.steps;
  return (
    title: text.title,
    scan: text.scan,
    sameNetwork: text.sameNetwork,
    noNetwork: text.noNetwork,
    locked: text.locked,
    received: text.received,
    from: text.from,
    page: (
      lang: lang,
      rtl: rtl,
      title: page.title,
      intro: page.intro,
      network: (title: steps.network.title, body: steps.network.body),
      copy: (title: steps.copy.title, body: steps.copy.body),
      paste: (title: steps.paste.title, body: steps.paste.body),
      confirm: (title: steps.confirm.title, body: steps.confirm.body),
      label: page.label,
      hint: page.hint,
      send: page.send,
      sentTitle: page.sentTitle,
      sent: page.sent,
      empty: page.empty,
      footer: page.footer,
    ),
  );
}

/// This device has no address on a local network, so no other device could reach it.
class PhoneImportNoNetwork implements Exception {
  const PhoneImportNoNetwork();
}

class PhoneImportState {
  const PhoneImportState({required this.url, required this.entries, this.locked = false});

  /// The page's address with its secret, for the QR code.
  final Uri url;

  /// What other devices sent, oldest first, waiting for the user here.
  final List<PhoneEntry> entries;

  /// Too many wrong codes were tried: the page answers no one until the sheet is opened again.
  final bool locked;

  PhoneImportState copyWith({List<PhoneEntry>? entries, bool? locked}) =>
      PhoneImportState(url: url, entries: entries ?? this.entries, locked: locked ?? this.locked);
}

/// The page another device sends a link to, served while something watches this: the add profile
/// sheet on Android TV, or the "Other device" dialog on desktop. It closes with them, so each opening
/// has a new address and secret.
@riverpod
class PhoneImport extends _$PhoneImport {
  PhoneImportServer? _server;

  @override
  Future<PhoneImportState> build() async {
    // Registered first: the sheet can close while the server starts, and it then served on (#3211)
    var closed = false;
    PhoneImportServer? started;
    StreamSubscription<PhoneEntry>? entries;
    ref.onDispose(() {
      closed = true;
      unawaited(entries?.cancel());
      unawaited(started?.close());
    });
    final lanIp = await ref
        .read(hiddifyCoreServiceProvider)
        .getLANIP()
        .run()
        .timeout(const Duration(seconds: 10), onTimeout: () => throw const PhoneImportNoNetwork());
    final address = lanIp.fold((_) => null, (r) => InternetAddress.tryParse(r.ip));
    // the core answers 127.0.0.1 when this device has no local network
    if (closed || address == null || address.isLoopback || !isLocalNetwork(address)) throw const PhoneImportNoNetwork();

    final t = ref.read(translationsProvider).requireValue;
    final server = await PhoneImportServer.start(address, receiverText(t).page);
    if (closed) {
      await server.close();
      throw const PhoneImportNoNetwork();
    }
    _server = started = server;
    entries = server.entries.listen((entry) {
      final current = state.value;
      if (current != null) state = AsyncData(current.copyWith(entries: [...current.entries, entry]));
    });
    unawaited(
      server.whenLocked.then((_) {
        final current = state.value;
        if (current != null) state = AsyncData(current.copyWith(locked: true));
      }),
    );
    return PhoneImportState(url: server.url, entries: const []);
  }

  /// [entry] was imported or discarded here.
  void handled(PhoneEntry entry) {
    final current = state.value;
    if (current == null) return;
    _server?.handled();
    state = AsyncData(current.copyWith(entries: current.entries.where((e) => e != entry).toList()));
  }
}
