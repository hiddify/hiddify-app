import 'package:flutter/services.dart';
import 'package:hiddify/features/connection/model/connection_status.dart';
import 'package:hiddify/utils/platform_utils.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

/// What the color of the tray icon and of the Dock icon / taskbar button tells. The names are sent to
/// the native code.
///
/// - [none]: disconnected — blue, the app's own icon
/// - [pending]: on the way, or the core is up but no proxy answers — amber
/// - [ok]: connected with a valid ping — green
/// - [error]: the connection failed — red, until the next one starts
///
/// Linux: no-op (no standard taskbar badge API).
enum DesktopBadgeStatus {
  none,
  pending,
  ok,
  error;

  factory DesktopBadgeStatus.of(AsyncValue<ConnectionStatus> connection) => switch (connection) {
    AsyncError() || AsyncValue(value: Disconnected(connectionFailure: _?)) => error,
    AsyncValue(value: Connected()) => ok,
    AsyncValue(value: Connecting() || Waiting() || NoAvailableProxies() || HotReloading() || Disconnecting()) =>
      pending,
    _ => none,
  };
}

class DesktopStatusBadge {
  DesktopStatusBadge._();

  static const _channel = MethodChannel('com.hiddify.app/desktop_status');

  static Future<void> setStatus(DesktopBadgeStatus status) async {
    if (!PlatformUtils.isDesktop || PlatformUtils.isLinux) return;
    try {
      await _channel.invokeMethod<void>('setStatus', {'status': status.name});
    } on MissingPluginException {
      // Hot-restart / older builds without the native handler.
    } catch (_) {
      // Best-effort UI hint; never fail tray updates on badge errors.
    }
  }
}
