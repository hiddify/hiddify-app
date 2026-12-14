package com.hiddify.hiddify

import android.app.Activity
import android.content.ContentResolver
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.provider.OpenableColumns
import android.util.Log
import java.io.ByteArrayOutputStream
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Takes a file another app opens with Hiddify (a `.ovpn` or `.conf` tapped in a file manager or a
 * chat, "Open with"). It reads the file while the grant to read it lasts, keeps it in [OpenedFiles]
 * and brings up the app, which asks the user before it adds it (lib/features/profile/add/opened_files.dart).
 *
 * A separate translucent activity, not MainActivity: the opening app may start it in its own task,
 * and MainActivity must stay single, in its own task; and the intent that reaches MainActivity has
 * no content:// data, which Flutter's deep linking and app_links would take for a route.
 */
class OpenFileActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // an activity made again from its saved state has its old intent: the file was taken then
        val uri = if (savedInstanceState == null) intent?.takeIf { it.action == Intent.ACTION_VIEW }?.data else null
        if (uri == null || uri.scheme != ContentResolver.SCHEME_CONTENT) {
            finish()
            return
        }
        val context = applicationContext
        Thread {
            OpenedFiles.read(context, uri)?.let { OpenedFiles.add(it) }
            runOnUiThread {
                startActivity(
                    Intent(context, MainActivity::class.java)
                        .setAction(Intent.ACTION_MAIN)
                        .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_REORDER_TO_FRONT),
                )
                finish()
            }
        }.start()
    }
}

/** The files [OpenFileActivity] took, until the app takes them over the `com.hiddify.app/opened_files` channel. */
object OpenedFiles {
    private const val TAG = "A/OpenedFiles"

    /** A file bigger than this is not read: a config is a few KB, a zip of them some hundred. Same as maxOpenedFileBytes in Dart. */
    private const val MAX_BYTES = 8 * 1024 * 1024

    private val pending = mutableListOf<Map<String, Any>>()

    /** Called on the main thread when a file was added, while the app's engine is attached. */
    @Volatile
    var onAdded: (() -> Unit)? = null

    fun add(file: Map<String, Any>) {
        synchronized(pending) { pending.add(file) }
        Handler(Looper.getMainLooper()).post { onAdded?.invoke() }
    }

    fun take(): List<Map<String, Any>> = synchronized(pending) { pending.toList().also { pending.clear() } }

    /** The file at [uri] as `{name, bytes}`; null when it cannot be read, is empty or is over [MAX_BYTES]. */
    fun read(context: Context, uri: Uri): Map<String, Any>? {
        try {
            val resolver = context.contentResolver
            val name = resolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)?.use { cursor ->
                if (cursor.moveToFirst() && !cursor.isNull(0)) cursor.getString(0) else null
            } ?: uri.lastPathSegment ?: "file"
            val input = resolver.openInputStream(uri) ?: return null
            val out = ByteArrayOutputStream()
            input.use {
                val buffer = ByteArray(64 * 1024)
                while (true) {
                    val n = it.read(buffer)
                    if (n < 0) break
                    out.write(buffer, 0, n)
                    if (out.size() > MAX_BYTES) {
                        Log.w(TAG, "the opened file is over $MAX_BYTES bytes")
                        return null
                    }
                }
            }
            val bytes = out.toByteArray()
            if (bytes.isEmpty()) return null
            return mapOf("name" to name, "bytes" to bytes)
        } catch (e: Exception) {
            Log.w(TAG, "cannot read the opened file", e)
            return null
        }
    }
}

/** The `com.hiddify.app/opened_files` channel: Dart takes the files with `take`; `opened` tells it more came. */
class OpenedFilesHandler : FlutterPlugin, MethodChannel.MethodCallHandler {
    private var channel: MethodChannel? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        val channel = MethodChannel(binding.binaryMessenger, "com.hiddify.app/opened_files").also { it.setMethodCallHandler(this) }
        this.channel = channel
        OpenedFiles.onAdded = { channel.invokeMethod("opened", null) }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        OpenedFiles.onAdded = null
        channel?.setMethodCallHandler(null)
        channel = null
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "take" -> result.success(OpenedFiles.take())
            else -> result.notImplemented()
        }
    }
}
