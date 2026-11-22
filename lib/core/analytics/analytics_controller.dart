import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:hiddify/core/analytics/analytics_filter.dart';
import 'package:hiddify/core/logger/sinks/sentry_sink.dart';

import 'package:hiddify/core/model/environment.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/utils/custom_loggers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

part 'analytics_controller.g.dart';

const String enableAnalyticsPrefKey = "enable_analytics";

bool _testCrashReport = false;

bool readAnalyticsEnabled(SharedPreferences preferences) {
  return preferences.getBool(enableAnalyticsPrefKey) ?? false;
}

@Riverpod(keepAlive: true)
class AnalyticsController extends _$AnalyticsController with AppLogger {
  @override
  Future<bool> build() async {
    return readAnalyticsEnabled(_preferences);
  }

  SharedPreferences get _preferences => ref.read(sharedPreferencesProvider).requireValue;

  Future<void> enableAnalytics() async {
    if (state case AsyncData(value: final enabled)) {
      loggy.debug("enabling analytics");
      state = const AsyncLoading();
      if (!enabled) {
        await _preferences.setBool(enableAnalyticsPrefKey, true);
      }

      // final env = ref.read(environmentProvider);
      // final appInfo = await ref.read(appInfoProvider.future);
      final dsn = !kDebugMode || _testCrashReport ? Environment.sentryDSN : "";
      logEnableSentry();

      await SentryFlutter.init((options) {
        options.dsn = dsn;
        // options.environment = env.name;
        // options.dist = appInfo.release.name;
        options.debug = kDebugMode;
        options.enableNativeCrashHandling = true;
        options.enableNdkScopeSync = true;
        // options.autoAppStart = false;
        // options.attachScreenshot = true;
        options.serverName = "";
        options.attachThreads = true;
        options.tracesSampleRate = 0.20;
        options.enableUserInteractionTracing = true;
        options.addIntegration(SentryLogIntegration());
        options.beforeSend = sentryBeforeSend;
      });

      state = const AsyncData(true);
    }
  }

  Future<void> disableAnalytics() async {
    if (state case AsyncData()) {
      loggy.debug("disabling analytics");
      state = const AsyncLoading();
      await _preferences.setBool(enableAnalyticsPrefKey, false);
      if (Platform.isAndroid) await _closeNativeSentry();
      await Sentry.close();
      logDisableSentry();
      state = const AsyncData(false);
    }
  }

  /// Closes the native Android SDK off the main thread, without flushing what it has not sent.
  /// sentry_flutter's own close runs sentry-java's on the main thread, which waits up to 17 s for
  /// a send that a blocked network holds, and the app stops responding (#2645). After this, the
  /// native close in [Sentry.close] finds nothing left to close.
  Future<void> _closeNativeSentry() async {
    try {
      await const MethodChannel("com.hiddify.app/platform").invokeMethod<void>("close_native_sentry");
    } on PlatformException catch (e) {
      loggy.warning("closing the native Sentry SDK failed", e);
    }
  }
}
