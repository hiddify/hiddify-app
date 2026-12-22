package com.hiddify.hiddify.widget

import android.content.Context
import android.util.Log
import androidx.work.CoroutineWorker
import androidx.work.OneTimeWorkRequestBuilder
import androidx.work.WorkManager
import androidx.work.WorkerParameters
import androidx.work.workDataOf
import com.hiddify.hiddify.MethodHandler
import io.flutter.FlutterInjector
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.dart.DartExecutor
import io.flutter.plugin.common.MethodChannel
import kotlinx.coroutines.CompletableDeferred
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.MainScope
import kotlinx.coroutines.withContext

/**
 * Runs a widget tap in the app's Dart code without the app's UI (home_widget_background.dart), in a
 * Flutter engine of the widget's own. It is not home_widget's engine because that one takes no
 * handler of the app's, and a subscription's update needs [MethodHandler] to set up the core that
 * downloads it. The work lasts as long as the tap does, so Android keeps the process for it.
 */
class WidgetTapWorker(context: Context, params: WorkerParameters) : CoroutineWorker(context, params) {
    override suspend fun doWork(): Result = withContext(Dispatchers.Main) {
        val link = inputData.getString(LINK) ?: return@withContext Result.failure()
        val done = CompletableDeferred<Unit>()
        try {
            channel(applicationContext).await().invokeMethod("tap", link, object : MethodChannel.Result {
                override fun success(result: Any?) { done.complete(Unit) }
                override fun notImplemented() { done.complete(Unit) }
                override fun error(code: String, message: String?, details: Any?) {
                    Log.w(TAG, "$link failed: $message")
                    done.complete(Unit)
                }
            })
            done.await()
        } finally {
            HomeWidget.tapDone(applicationContext, link)
        }
        Result.success()
    }

    companion object {
        private const val TAG = "A/WidgetTapWorker"
        private const val LINK = "link"

        /** Main thread only. Kept once made: the next tap needs no start. */
        private var channel: CompletableDeferred<MethodChannel>? = null

        /** The engine's channel, once its Dart code listens. */
        private fun channel(context: Context): CompletableDeferred<MethodChannel> = channel ?: run {
            val ready = CompletableDeferred<MethodChannel>()
            val engine = FlutterEngine(context)
            engine.plugins.add(MethodHandler(MainScope()))
            engine.plugins.add(HomeWidgetHandler(null))
            val taps = MethodChannel(engine.dartExecutor.binaryMessenger, "com.hiddify.app/widget_tap")
            taps.setMethodCallHandler { _, result ->
                ready.complete(taps)
                result.success(null)
            }
            engine.dartExecutor.executeDartEntrypoint(
                DartExecutor.DartEntrypoint(
                    FlutterInjector.instance().flutterLoader().findAppBundlePath(),
                    "package:hiddify/features/home_widget/home_widget_background.dart",
                    "homeWidgetBackground",
                ),
            )
            channel = ready
            ready
        }

        fun enqueue(context: Context, link: String) {
            WorkManager.getInstance(context).enqueue(
                OneTimeWorkRequestBuilder<WidgetTapWorker>().setInputData(workDataOf(LINK to link)).build(),
            )
        }
    }
}
