package com.hiddify.hiddify.widget

import android.content.Context
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Takes the app's snapshots for the home screen widget (lib/features/home_widget/home_widget_sync.dart),
 * and tells it which acting links the widget itself sent (home_widget_links.dart). [activity] is null
 * in the engine of the taps that run without the app ([WidgetTapWorker]).
 */
class HomeWidgetHandler(private val activity: android.app.Activity?) : FlutterPlugin, MethodChannel.MethodCallHandler {
    private var channel: MethodChannel? = null
    private var context: Context? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        context = binding.applicationContext
        // the taps' engine writes the count as it is: a killed app left its mark behind
        appEngineAttached(binding.applicationContext, if (activity != null) +1 else 0)
        channel = MethodChannel(binding.binaryMessenger, "com.hiddify.app/widget").also { it.setMethodCallHandler(this) }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel?.setMethodCallHandler(null)
        channel = null
        if (activity != null) {
            appEngineAttached(binding.applicationContext, -1)
            HomeWidget.onAppGone(binding.applicationContext)
        }
        context = null
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "update" -> {
                val snapshot = call.arguments as? String
                val context = context
                if (snapshot == null || context == null) {
                    result.error("bad_args", "a snapshot string is required", null)
                    return
                }
                HomeWidget.saveSnapshot(context, snapshot)
                result.success(null)
            }
            // a tap that ran without the app (home_widget_background.dart _redraw)
            "patch" -> {
                context?.let { HomeWidget.patchSnapshot(it, call.arguments as String) }
                result.success(null)
            }
            // whether the widget itself sent this acting link (HomeWidget.guardLink); once per tap
            "takeLink" -> result.success((call.arguments as? String)?.let { HomeWidget.takeLink(it) } ?: false)
            // the widget's profile pick needs no screen: back to the home screen the tap came from
            "toBack" -> { activity?.moveTaskToBack(true); result.success(null) }
            else -> result.notImplemented()
        }
    }

    companion object {
        /** The app's engines attached now (MainActivity's, not the one of the taps). */
        private var appEngines = 0

        /**
         * Tells the widget's background tap (home_widget_background.dart, homeWidgetAppEngineKey)
         * whether the app's engine runs, in home_widget's preferences, which it reads. The name its
         * isolate takes for the taps outlives an engine Android destroyed with the activity while
         * the process lives on (the VPN service): the tap then knows that name is dead, without
         * guessing it from how soon a busy isolate answers. Main thread.
         */
        @Synchronized
        private fun appEngineAttached(context: Context, change: Int) {
            appEngines = maxOf(0, appEngines + change)
            context.getSharedPreferences("HomeWidgetPreferences", Context.MODE_PRIVATE)
                .edit().putBoolean("appEngineRunning", appEngines > 0).apply()
        }
    }
}
