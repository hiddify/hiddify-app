package com.hiddify.hiddify.widget

import android.content.Context
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Takes the app's snapshots for the home screen widget (lib/features/home_widget/home_widget_sync.dart),
 * and tells it which acting links the widget itself sent (home_widget_links.dart).
 */
class HomeWidgetHandler(private val activity: android.app.Activity) : FlutterPlugin, MethodChannel.MethodCallHandler {
    private var channel: MethodChannel? = null
    private var context: Context? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        context = binding.applicationContext
        channel = MethodChannel(binding.binaryMessenger, "com.hiddify.app/widget").also { it.setMethodCallHandler(this) }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel?.setMethodCallHandler(null)
        channel = null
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
            // whether the widget itself sent this acting link (HomeWidget.guardLink); once per tap
            "takeLink" -> result.success((call.arguments as? String)?.let { HomeWidget.takeLink(it) } ?: false)
            // the widget's profile pick needs no screen: back to the home screen the tap came from
            "toBack" -> { activity.moveTaskToBack(true); result.success(null) }
            else -> result.notImplemented()
        }
    }
}
