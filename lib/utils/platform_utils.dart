import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

abstract class PlatformUtils {
  static bool get isWindows => !kIsWeb && (Platform.isWindows);

  static bool get isDesktop => !kIsWeb && (Platform.isLinux || Platform.isWindows || Platform.isMacOS);

  static bool get isInAppStore => !kIsWeb && (Platform.isIOS);

  static bool get isMobile => !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  static bool get isWeb => kIsWeb;

  static bool get isLinux => !kIsWeb && Platform.isLinux;

  static bool get isMacOS => !kIsWeb && Platform.isMacOS;

  static bool get isIOS => !kIsWeb && Platform.isIOS;

  /// The iOS Simulator: it runs no Network Extension, so the app has no VPN there and runs the
  /// connection's core in its own process, as a proxy (ios/Runner/VPN/VPNManager.swift).
  static bool get isIOSSimulator => isIOS && Platform.environment.containsKey('SIMULATOR_DEVICE_NAME');

  /// Whether the app can run a VPN here: not in a browser, nor in the iOS Simulator.
  static bool get hasVpn => !isWeb && !isIOSSimulator;

  static bool get isAndroid => !kIsWeb && Platform.isAndroid;

  /// The phone opens into a tablet: its unfolded screen is still one hand holds, so the
  /// compact layout stays. Read at startup by [readFormFactor], and again whenever the window
  /// changes (see App), since moving to a display of its own changes the answer.
  static bool get isFoldable => foldable.value;
  static set isFoldable(bool value) => foldable.value = value;

  /// [isFoldable] to listen to: widgets that lay out by it rebuild when it changes.
  static final foldable = ValueNotifier<bool>(false);

  /// Reads what the device is made of. A failure leaves the defaults: an unknown device is
  /// treated as a plain phone or tablet by its width alone.
  static Future<void> readFormFactor() async {
    if (!isAndroid) return;
    try {
      isFoldable = await const MethodChannel('com.hiddify.app/platform').invokeMethod<bool>('is_foldable') ?? false;
    } catch (_) {
      // the channel is missing in tests and on a platform without it: the width decides then
    }
  }
}
