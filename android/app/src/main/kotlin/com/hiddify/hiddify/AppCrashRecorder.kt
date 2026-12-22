package com.hiddify.hiddify

import android.app.ActivityManager
import android.app.ApplicationExitInfo
import android.app.usage.UsageStatsManager
import android.content.Context
import android.os.Build
import android.os.PowerManager
import android.os.Process
import android.util.Log
import androidx.annotation.RequiresApi
import androidx.core.content.getSystemService
import java.io.File
import java.io.InputStream
import java.io.PrintWriter
import java.io.StringWriter
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.TimeZone
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit

/**
 * The app's own crashes, written where the Dart side keeps its own (app_crash_store_io.dart):
 * `app_crashes/<UTC time>-<kind>.txt` in the working directory, so the next run offers them in a
 * report. The core's crashes are archived by the core.
 *
 * - `android`: an exception nobody caught on a Java or Kotlin thread, written before Android's
 *   own handler ends the process. The VPN service runs in this process, so its crashes are here.
 * - `native` and `anr`: what Android recorded about how earlier runs ended (Android 11 and
 *   later): a native crash, the Flutter engine's among them, with its signal and backtrace from
 *   Android 12 on, or the app not responding.
 * - `exit`: any other way Android says an earlier run ended while it was in the foreground or ran
 *   the VPN's foreground service: killed for memory, by a signal, by the user or a battery
 *   manager, for its resource use. It is no crash of the app (crash_excerpt.dart does not offer it
 *   on its own), but it is the only record of why a VPN that never stopped is gone: the core's
 *   unclean_exits report of that run shows it.
 */
object AppCrashRecorder {
    private const val TAG = "AppCrashRecorder"
    private const val DIRECTORY = "app_crashes"
    private const val KEEP = 10
    private const val KEEP_EXITS = 3
    private const val MAX_TRACE = 256 * 1024
    private const val SEEN_PREFERENCES = "app_crash_recorder"
    private const val SEEN_KEY = "last_exit_timestamp"

    @Volatile
    private var installed = false

    fun install(context: Context) {
        if (installed) return
        installed = true
        val directory = directory(context) ?: return exitReasonsRecorded.countDown()
        val previous = Thread.getDefaultUncaughtExceptionHandler()
        Thread.setDefaultUncaughtExceptionHandler { thread, error ->
            try {
                val stack = StringWriter().also { error.printStackTrace(PrintWriter(it)) }.toString()
                write(
                    directory,
                    "android",
                    System.currentTimeMillis(),
                    "Uncaught ${error.javaClass.name}: ${error.message}\n\n" +
                        "thread: ${thread.name}\n" +
                        "time: ${iso(System.currentTimeMillis())}\n\n" +
                        stack,
                )
            } catch (_: Throwable) {
                // recording a crash must never be what crashes
            }
            previous?.uncaughtException(thread, error)
        }
        // Off the main thread: install runs in Application.onCreate, at every start of the process,
        // also the cold starts of the VPN service from the tile, the widget, boot and Android's
        // restart, whose startForeground deadline counts from there. After a crash this reads and
        // decodes a tombstone or an ANR trace, often megabytes with the core's hundreds of threads:
        // up to seconds on the main thread. The crash dialog waits for it ([awaitExitReasons]).
        Thread({
            try {
                recordExitReasons(context, directory)
            } catch (e: Throwable) {
                Log.w(TAG, "reading the exit reasons failed", e)
            } finally {
                exitReasonsRecorded.countDown()
            }
        }, "AppCrashRecorder").apply { isDaemon = true }.start()
    }

    /** Counted down once [install] has written the exit reasons of earlier runs, or has none. */
    private val exitReasonsRecorded = CountDownLatch(1)

    /**
     * Waits, at most [timeoutMs], until the exit reasons of earlier runs are written to the crash
     * files, which [install] does on a thread of its own: the crash dialog lists the files after
     * it (PlatformSettingsHandler "app_crashes_recorded"), or the newest crash would only be offered
     * at the next start. Whether they were. Never on the main thread.
     */
    fun awaitExitReasons(timeoutMs: Long): Boolean = exitReasonsRecorded.await(timeoutMs, TimeUnit.MILLISECONDS)

    /** At most [max] bytes of [stream]: an ANR trace is kept to [MAX_TRACE], so no more is read. */
    internal fun readAtMost(stream: InputStream, max: Int): ByteArray {
        val buffer = ByteArray(max)
        var size = 0
        while (size < max) {
            val read = stream.read(buffer, size, max - size)
            if (read < 0) break
            size += read
        }
        return buffer.copyOf(size)
    }

    /** How earlier runs ended, each once: the newest one read is remembered. */
    private fun recordExitReasons(context: Context, directory: File) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) return
        val activityManager = context.getSystemService<ActivityManager>() ?: return
        val preferences = context.getSharedPreferences(SEEN_PREFERENCES, Context.MODE_PRIVATE)
        val seen = preferences.getLong(SEEN_KEY, 0)
        val exits = activityManager.getHistoricalProcessExitReasons(context.packageName, 0, 10)
            .filter { it.timestamp > seen && it.pid != Process.myPid() }
        if (exits.isEmpty()) return
        for (exit in exits.sortedBy { it.timestamp }) {
            val kind = when (exit.reason) {
                ApplicationExitInfo.REASON_CRASH_NATIVE -> "native"
                ApplicationExitInfo.REASON_ANR -> "anr"
                // written by the uncaught exception handler above, with its stack
                ApplicationExitInfo.REASON_CRASH -> continue
                // a cached app's process ending in the background is how Android works and would
                // push the real crashes out of the newest kept; with the VPN running the process
                // runs a foreground service. The service's own state says so too, should Android
                // have counted the process as less important.
                else -> if (
                    exit.importance <= ActivityManager.RunningAppProcessInfo.IMPORTANCE_PERCEPTIBLE ||
                    serviceRan(serviceState(exit))
                ) "exit" else continue
            }
            write(directory, kind, exit.timestamp, describe(context, exit, kind))
        }
        preferences.edit().putLong(SEEN_KEY, exits.maxOf { it.timestamp }).apply()
    }

    @RequiresApi(Build.VERSION_CODES.R)
    private fun describe(context: Context, exit: ApplicationExitInfo, kind: String): String {
        val headline = when (kind) {
            "native" -> "Native crash in ${exit.processName}: ${exit.description ?: "no description"}"
            "anr" -> "App not responding (ANR) in ${exit.processName}: ${exit.description ?: "no description"}"
            else -> "${exitReason(exit)} (${exit.processName}${exit.description?.let { ": $it" } ?: ""})"
        }
        val text = StringBuilder()
            .append(headline).append("\n\n")
            .append("time: ").append(iso(exit.timestamp)).append('\n')
            .append("reason: ").append(exit.reason).append('\n')
            .append("status: ").append(exit.status).append('\n')
            .append("importance: ").append(exit.importance).append('\n')
            .append("pss: ").append(exit.pss).append(" KB, rss: ").append(exit.rss).append(" KB\n")
            // what the VPN service was doing when the process ended (BoxService.recordState)
            .append("service: ").append(serviceState(exit) ?: "not recorded").append('\n')
        if (kind == "exit") {
            // the settings that decide whether Android or a battery manager ends a running VPN; read
            // now, at the next start, so they may have changed since
            text.append(deviceContext(context))
        }
        // an ANR's trace is the threads' stacks as text; a native crash's is a protobuf tombstone
        // from Android 12 on, of which only the signal and the crashing thread's backtrace are
        // kept (TombstoneText). Without them a native crash says no more than "crash".
        try {
            exit.traceInputStream?.use { stream ->
                when (kind) {
                    "anr" -> text.append('\n').append(String(readAtMost(stream, MAX_TRACE)))
                    // a protobuf: decoded whole
                    "native" -> if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                        text.append('\n').append(TombstoneText.format(stream.readBytes()))
                    }
                }
            }
        } catch (e: Throwable) {
            text.append("\ntrace not readable: ").append(e.javaClass.simpleName).append('\n')
        }
        return text.toString()
    }

    /**
     * The reason ([ApplicationExitInfo.getReason]) Android gives for the end of this app's last
     * process before this one, or null when it has none or is older than Android 11, which keeps
     * no exit reasons. One binder call for one record, no trace read: the service asks it on
     * Android's sticky restart (StartCommand.isRestartAfterCrash).
     */
    fun lastExitReason(context: Context): Int? {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) return null
        return try {
            context.getSystemService<ActivityManager>()
                ?.getHistoricalProcessExitReasons(context.packageName, 0, 2)
                ?.filter { it.pid != Process.myPid() }
                ?.maxByOrNull { it.timestamp }
                ?.reason
        } catch (e: Throwable) {
            Log.w(TAG, "reading the last exit reason failed", e)
            null
        }
    }

    /**
     * Keeps what the VPN service is doing with the process (Android 11 and later), so the exit
     * reasons of this run tell it at the next start (#2852). Android keeps 128 bytes.
     */
    fun recordServiceState(context: Context, state: String) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) return
        try {
            val bytes = state.toByteArray(Charsets.UTF_8)
            context.getSystemService<ActivityManager>()
                ?.setProcessStateSummary(if (bytes.size > 128) bytes.copyOf(128) else bytes)
        } catch (e: Throwable) {
            Log.w(TAG, "keeping the service state failed", e)
        }
    }

    @RequiresApi(Build.VERSION_CODES.R)
    private fun serviceState(exit: ApplicationExitInfo): String? =
        exit.processStateSummary?.let { String(it, Charsets.UTF_8) }?.takeIf { it.isNotBlank() }

    /** The service was up, or the kill switch blocked, when the process ended. */
    private fun serviceRan(state: String?): Boolean =
        state != null && listOf("Starting", "Started", "Stopping", "blocking").any { state.contains(it) }

    /** The device and the settings a battery or memory manager goes by. */
    @RequiresApi(Build.VERSION_CODES.R)
    private fun deviceContext(context: Context): String {
        val text = StringBuilder()
            .append("device: ").append(Build.MANUFACTURER).append(' ').append(Build.MODEL)
            .append(", Android ").append(Build.VERSION.RELEASE).append(" (SDK ").append(Build.VERSION.SDK_INT).append(")\n")
        // each read on its own: one a vendor's system refuses does not take the others with it
        fun line(name: String, read: () -> Any?) {
            text.append(name).append(" (now): ").append(runCatching(read).getOrElse { "unknown" }).append('\n')
        }
        line("battery optimization ignored") {
            context.getSystemService<PowerManager>()?.isIgnoringBatteryOptimizations(context.packageName)
        }
        line("power save") { context.getSystemService<PowerManager>()?.isPowerSaveMode }
        // 10 active, 20 working set, 30 frequent, 40 rare, 45 restricted
        line("standby bucket") { context.getSystemService<UsageStatsManager>()?.appStandbyBucket }
        line("background restricted") { context.getSystemService<ActivityManager>()?.isBackgroundRestricted }
        return text.toString()
    }

    /** What Android says ended the process, in words a user can act on. */
    private fun exitReason(exit: ApplicationExitInfo): String = when (exit.reason) {
        ApplicationExitInfo.REASON_LOW_MEMORY -> "Android ended the app because the device was low on memory"
        ApplicationExitInfo.REASON_SIGNALED -> "The app was killed by signal ${exit.status}, by the system or a battery or memory manager"
        // every force stop of the package has this reason, a battery manager's as much as the user's
        ApplicationExitInfo.REASON_USER_REQUESTED -> "The app was force stopped or cleared from recent apps, by the user or a system or battery manager"
        ApplicationExitInfo.REASON_USER_STOPPED -> "The app was stopped because its user profile was stopped"
        ApplicationExitInfo.REASON_EXCESSIVE_RESOURCE_USAGE -> "Android ended the app for using too much battery or CPU"
        ApplicationExitInfo.REASON_PERMISSION_CHANGE -> "Android ended the app because a permission was changed"
        ApplicationExitInfo.REASON_DEPENDENCY_DIED -> "Android ended the app because a process it depended on died"
        ApplicationExitInfo.REASON_INITIALIZATION_FAILURE -> "The app failed to start"
        ApplicationExitInfo.REASON_EXIT_SELF -> "The app ended itself with exit status ${exit.status}"
        ApplicationExitInfo.REASON_FREEZER -> "Android ended the app while it was frozen"
        ApplicationExitInfo.REASON_PACKAGE_STATE_CHANGE -> "Android ended the app because it was disabled or its state changed"
        ApplicationExitInfo.REASON_PACKAGE_UPDATED -> "Android ended the app to update it"
        // the description follows in the headline (describe)
        else -> "Android ended the app (reason ${exit.reason})"
    }

    private fun directory(context: Context): File? {
        // the working directory the Dart side uses on Android: getExternalStorageDirectory()
        val working = context.getExternalFilesDir(null) ?: return null
        return File(working, DIRECTORY).takeIf { it.isDirectory || it.mkdirs() }
    }

    private fun write(directory: File, kind: String, time: Long, text: String) {
        // the Dart side's names: UTC to the millisecond, a taken one moved on by a millisecond, so
        // files sort by when they were written
        val format = SimpleDateFormat("yyyy-MM-dd'T'HH-mm-ss-SSS", Locale.US)
            .apply { timeZone = TimeZone.getTimeZone("UTC") }
        var at = time
        var file = File(directory, "${format.format(Date(at))}-$kind.txt")
        while (file.exists()) file = File(directory, "${format.format(Date(++at))}-$kind.txt")
        file.writeText(text)
        val files = directory.listFiles()?.sortedBy { it.name } ?: return
        // an exit is no crash and can come at every start, and nothing drops it for its age: only
        // the newest few are kept, so they push no crash out of the files kept here, nor out of
        // the newest ones a report carries
        val oldExits = files.filter { it.name.endsWith("-exit.txt") }.dropLast(KEEP_EXITS)
        (oldExits + (files - oldExits.toSet()).dropLast(KEEP)).forEach { it.delete() }
    }

    fun iso(time: Long): String =
        SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss'Z'", Locale.US)
            .apply { timeZone = TimeZone.getTimeZone("UTC") }
            .format(Date(time))
}
