package com.hiddify.hiddify.widget

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.net.VpnService
import android.os.Build
import android.os.Bundle
import android.os.SystemClock
import android.graphics.Typeface
import android.text.SpannableString
import android.text.Spanned
import android.text.style.RelativeSizeSpan
import android.text.style.StyleSpan
import android.util.SizeF
import android.view.View
import android.widget.RemoteViews
import androidx.annotation.StringRes
import androidx.work.ExistingWorkPolicy
import androidx.work.OneTimeWorkRequestBuilder
import androidx.work.WorkManager
import androidx.work.Worker
import androidx.work.WorkerParameters
import com.hiddify.hiddify.MainActivity
import com.hiddify.hiddify.R
import com.hiddify.hiddify.Settings
import com.hiddify.hiddify.utils.GrpcClientProvider
import com.hiddify.hiddify.bg.BoxService
import com.hiddify.hiddify.bg.KillSwitch
import com.hiddify.hiddify.constant.Action
import com.hiddify.hiddify.constant.ServiceMode
import com.hiddify.hiddify.constant.Status
import es.antonborri.home_widget.HomeWidgetBackgroundIntent
import es.antonborri.home_widget.HomeWidgetBackgroundReceiver
import es.antonborri.home_widget.HomeWidgetPlugin
import java.util.concurrent.TimeUnit
import org.json.JSONObject
import java.io.File
import java.security.MessageDigest
import java.security.SecureRandom

/**
 * The home screen widget, in four designs, each its own entry in the launcher's list, as on iOS:
 * this one the 4x2, [HiddifyWidgetSmall] the 2x2, [HiddifyWidgetLarge] the 4x4, [HiddifyWidgetBar] the 4x1. Each resizes from
 * 2 x 1 cells and shows the largest design its box holds, one row the bar ([HomeWidget.viewsFor]): a layout made for
 * one size is never stretched or cut on another (res/xml/hiddify_widget_*.xml). This class keeps
 * its name for the widgets added before 6.1, which then had one entry for every size.
 *
 * It shows what the app last told it ([HomeWidget.saveSnapshot]), and the VPN service's own status
 * when that changed later ([HomeWidget.onServiceStatus]), so it stays right while no app UI runs.
 * It never wakes itself: no update period, no polling, no work while nothing changes.
 */
open class HiddifyWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        withPatch(context) { HomeWidget.update(context, manager, ids) }
    }

    /** Takes in what a tap that ran without the app saved ([HomeWidget.applyPatch]), then [redraw]s. */
    private fun withPatch(context: Context, redraw: () -> Unit) {
        val patched = HomeWidget.applyPatch(context)
        redraw()
        // an update's outcome shows for a while, as in the app, also when no app runs to take it back
        if (patched?.get("updateResult") != null) HomeWidget.clearUpdateResult(context, goAsync())
    }

    override fun onAppWidgetOptionsChanged(context: Context, manager: AppWidgetManager, id: Int, options: Bundle) {
        // From Android 12 the launcher picks the layout for each size itself; before, a resize does.
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) HomeWidget.update(context, manager, intArrayOf(id))
    }

    override fun onReceive(context: Context, intent: Intent) {
        // home_widget's update after a tap that ran without the app (home_widget_background.dart
        // _redraw) names this provider's widgets alone: none when only other sizes are on the home
        // screen, and Android then calls no onUpdate. Every size is redrawn with the tap's change.
        if (intent.action == AppWidgetManager.ACTION_APPWIDGET_UPDATE &&
            intent.getBooleanExtra(HomeWidgetPlugin.TRIGGERED_FROM_HOME_WIDGET, false)
        ) {
            withPatch(context) { HomeWidget.refresh(context) }
            return
        }
        if (intent.action == HomeWidget.ACTION_ARM_STOP) {
            HomeWidget.armStop(context, goAsync())
            return
        }
        // the 4x4's own profile list: opened by its card, closed by its button or a pick
        val id = intent.getIntExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, AppWidgetManager.INVALID_APPWIDGET_ID)
        when (intent.action) {
            HomeWidget.ACTION_PICK_OPEN -> return HomeWidget.picking(context, id, true)
            HomeWidget.ACTION_PICK_CLOSE -> return HomeWidget.picking(context, id, false)
            HomeWidget.ACTION_PICKED -> {
                HomeWidget.picking(context, id, false)
                intent.data?.lastPathSegment?.let { HomeWidget.background(context, "profile/${Uri.encode(it)}").send() }
                return
            }
        }
        super.onReceive(context, intent)
    }

    override fun onDeleted(context: Context, ids: IntArray) {
        WidgetConfig.delete(context, ids)
        for (id in ids) HomeWidget.forgetPicking(context, id)
    }

    override fun onRestored(context: Context, oldIds: IntArray, newIds: IntArray) {
        // Android calls onUpdate for the new ids right after
        WidgetConfig.restored(context, oldIds, newIds)
    }
}

/** The 2x2 (res/xml/hiddify_widget_small.xml). */
class HiddifyWidgetSmall : HiddifyWidgetProvider()

/** The 4x4 (res/xml/hiddify_widget_large.xml). */
class HiddifyWidgetLarge : HiddifyWidgetProvider()

/** The 4x1, the bar (res/xml/hiddify_widget_bar.xml). */
class HiddifyWidgetBar : HiddifyWidgetProvider()

/**
 * The layouts, each larger one showing more: the four sizes the launcher's list offers, each with
 * its [provider]. Any of them shows any layout its box holds once resized. Each has a Persian copy in the app's Persian
 * font (tool/gen_widget_fa_layouts.py).
 */
internal enum class WidgetSize(val layout: Int, val layoutFa: Int, val provider: Class<out HiddifyWidgetProvider>) {
    Bar(R.layout.widget_bar, R.layout.widget_bar_fa, HiddifyWidgetBar::class.java),
    Small(R.layout.widget_small, R.layout.widget_small_fa, HiddifyWidgetSmall::class.java),
    Medium(R.layout.widget_medium, R.layout.widget_medium_fa, HiddifyWidgetProvider::class.java),
    Large(R.layout.widget_large, R.layout.widget_large_fa, HiddifyWidgetLarge::class.java),
}

/** What the widget shows: the app's snapshot (lib/features/home_widget/home_widget_sync.dart). */
/** A profile of the widget's list, as the app's profile card shows it (widgetProfileList). */
internal data class WidgetProfile(
    val id: String,
    val name: String,
    val usage: Double?,
    val usageText: String?,
    val remainText: String?,
    val subWarn: Boolean,
) {
    /** [usage] for a ProgressBar of max 1000. */
    val progress: Int get() = ((usage ?: 0.0) * 1000).toInt().coerceIn(0, 1000)
}

internal class WidgetState(private val json: JSONObject, val status: String, val statusText: String, val ping: Int?) {
    val running = status == "on" || status == "waiting" || status == "error"
    val profile: String? = json.text("profile")
    // the proxy only while the core runs: the snapshot may still hold the last connection's, from
    // before the VPN service said it stopped (onServiceStatus), and the next one may pick another
    val proxy: String? = json.text("proxy")?.takeIf { running }
    val group: String? = json.text("group")?.takeIf { running }
    val type: String? = json.text("type")?.takeIf { running }
    val flag: String? = json.text("flag")?.takeIf { running }
    val insecure: Boolean = running && json.optBoolean("insecure")
    val usage: Double? = if (json.has("usage")) json.optDouble("usage") else null
    val usageText: String? = json.text("usageText")
    val remainText: String? = json.text("remainText")
    val subWarn: Boolean = json.optBoolean("subWarn")
    val rtl: Boolean = json.optBoolean("rtl")
    /** Set on every draw, both ways: a launcher puts a widget's new views onto its old ones when
     *  the layout is the same, so a direction set only for RTL would stay after a switch to LTR. */
    val direction: Int get() = if (rtl) View.LAYOUT_DIRECTION_RTL else View.LAYOUT_DIRECTION_LTR
    /** The app shows Persian in Shabnam: the widget does too. */
    val fa: Boolean = json.optBoolean("fa")
    /**
     * The buttons ([WidgetAction.key]) that open the app instead of acting without it: what asks
     * the user first, and what changes the VPN service itself while it runs
     * (home_widget_actions.dart widgetTogglesNeedingApp).
     */
    val needsApp: Set<String> = json.optJSONArray("needsApp")?.let { a -> (0 until a.length()).map { a.optString(it) }.toSet() } ?: emptySet()
    /** The chain hop: "extra" or "unblocker", null when off; its name and mode, and its state. */
    val chain: String? = json.text("chain")
    val chainText: String? = json.text("chainText")
    val chainState: String = json.optString("chainState", "off")
    val chainName: String? = json.text("chainName")
    val chainIp: String? = json.text("chainIp")
    val chainFlag: String? = json.text("chainFlag")

    val busy get() = status == "connecting" || status == "disconnecting"

    fun label(context: Context, key: String): String =
        json.optJSONObject("l")?.text(key) ?: context.getString(defaultLabels[key] ?: R.string.widget_off)

    /** A text the app sent in its language, else this build's own [res]. */
    fun label(context: Context, key: String, res: Int): String = json.optJSONObject("l")?.text(key) ?: context.getString(res)

    /** Whether a setting a widget button turns on or off is on, as the app last said. */
    fun isOn(action: WidgetAction): Boolean = json.optJSONObject("toggles")?.optBoolean(action.key) ?: false

    /** Whether this device offers [action]: the app lists the settings it has. */
    fun offers(action: WidgetAction): Boolean = !action.toggle || json.optJSONObject("toggles")?.has(action.key) != false

    /** The profiles for the picker, as the app sorts them: id and name. */
    val profiles: List<WidgetProfile> = json.optJSONArray("profiles")?.let { list ->
        (0 until list.length()).mapNotNull { i ->
            val p = list.optJSONObject(i) ?: return@mapNotNull null
            val id = p.text("id") ?: return@mapNotNull null
            WidgetProfile(
                id, p.text("name") ?: id,
                if (p.has("usage")) p.optDouble("usage") else null,
                p.text("usageText"), p.text("remainText"), p.optBoolean("subWarn"),
            )
        }
    } ?: emptyList()
    val profileId: String? = json.text("profileId")
    /** The active profile has a subscription to update; [updating] while the app updates it. */
    val remote: Boolean = json.optBoolean("remote")
    val updating: Boolean = json.optBoolean("updating")
    /** How the last update went, "ok" or "failed", shown for a while after it. */
    val updateResult: String? = json.text("updateResult")

    companion object {
        private val defaultLabels = mapOf(
            "off" to R.string.widget_off,
            "connecting" to R.string.widget_connecting,
            "disconnecting" to R.string.widget_disconnecting,
            "on" to R.string.widget_on,
            "profile" to R.string.widget_profile,
            "proxy" to R.string.widget_proxy,
            "connect" to R.string.widget_connect,
            "disconnect" to R.string.widget_disconnect,
            "timeout" to R.string.widget_timeout,
            "insecure" to R.string.widget_insecure,
            "addProfile" to R.string.widget_add_profile,
            "ping" to R.string.widget_ping,
        )
    }
}

private fun JSONObject.text(key: String): String? = optString(key, "").takeIf { it.isNotEmpty() }

object HomeWidget {
    private const val PREFS = "hiddify_widget"
    private const val KEY_SNAPSHOT = "snapshot"
    /** As long as UpdateProfileNotifier keeps an update's outcome. */
    private const val UPDATE_RESULT_MS = 2000L
    private const val KEY_SNAPSHOT_AT = "snapshot_at"
    private const val KEY_SERVICE = "service"
    private const val KEY_SERVICE_AT = "service_at"
    private const val KEY_LINK_TOKEN = "link_token"
    private const val KEY_STOP_ARMED_AT = "stop_armed_at"

    /** How long a first tap keeps the stop armed ([armStop]). */
    private const val STOP_WINDOW_MS = 5000L

    /** The widget's own broadcast: the first of the two taps that stop under hold-to-stop. */
    internal const val ACTION_ARM_STOP = "com.hiddify.app.widget.ARM_STOP"
    /** The 4x4's profile list: open it, close it, and a profile picked in it (its id the data's last segment). */
    internal const val ACTION_PICK_OPEN = "com.hiddify.app.widget.PICK_OPEN"
    internal const val ACTION_PICK_CLOSE = "com.hiddify.app.widget.PICK_CLOSE"
    internal const val ACTION_PICKED = "com.hiddify.app.widget.PICKED"
    /** Whether a 4x4 shows its profile list, by its id. */
    private const val KEY_PICKING = "picking_"

    /** The height of the row of buttons, with its gap (widget_dimens.xml widget_actions_*). */
    private const val ACTIONS_DP = 48f

    /** The most buttons a row holds before it wraps. The 2x2 has no row: they do not fit it. */
    private const val ROW_WIDE = 5
    /** The height of each of two rows of buttons, as low as their icons allow (one is widget_actions_height). */
    private const val ROW2_HEIGHT_DP = 32f
    /** The 4x4's Hi button (widget_large.xml), and where the box is short ([build]). */
    private const val HI_LARGE_DP = 96f
    private const val HI_SMALL_DP = 76f
    /** A button of the row, with its margins (widget_action.xml), and the row's own padding. */
    private const val BUTTON_DP = 57f
    private const val ROW_PAD_DP = 20f
    /** The padding under the last row of buttons (widget_frame.xml). */
    private const val ROW_BOTTOM_DP = 8f
    /** The body's padding over the row of buttons. */
    private const val BODY_BOTTOM_DP = 4

    /** The extra a widget's own taps carry: see [guardLink]. */
    internal const val EXTRA_LINK_TOKEN = "com.hiddify.app.widget.TOKEN"

    /** The url-test delay from which a ping is a timeout (ConnectionConst.maxDelay). */
    private const val MAX_DELAY = 65000

    private const val COLOR_GOOD = 0xFF2EAD4B.toInt()
    private const val COLOR_MID = 0xFFF29D0C.toInt()
    private const val COLOR_BAD = 0xFFE5484D.toInt()

    // the Hi mark on the app's connect button (lib/features/home/widget/connection_button.dart)
    private const val COLOR_HI_OFF = 0xFF4A4D8B.toInt()
    private const val COLOR_HI_BUSY = 0xFF455FE9.toInt()
    private const val COLOR_HI_ON = 0xFF44A334.toInt()
    private const val COLOR_HI_DEGRADED = 0xFFE3A63A.toInt()
    private const val COLOR_HI_ERROR = 0xFFE53935.toInt()

    // the chain hop (ChainType.colors)
    private const val COLOR_EXTRA = 0xFF34C077.toInt()
    private const val COLOR_UNBLOCKER = 0xFFFF8A3D.toInt()
    private const val COLOR_CHAIN_IDLE = 0xFF8E8E99.toInt()
    private const val COLOR_EXTRA_TEXT = 0xFF2EAD66.toInt()
    private const val COLOR_UNBLOCKER_TEXT = 0xFFF07A2B.toInt()

    private fun prefs(context: Context) = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    /**
     * home_widget runs each background tap as WorkManager work. WorkManager turns its
     * RescheduleReceiver on while work is left and off once none is (2.11's
     * UnfinishedWorkListener), and each turn changes the package: Android then draws every widget
     * of it from its bare layout until the provider draws it again, so the widget blinked on each
     * tap. One work that never comes due keeps work left, so the receiver is never turned and the
     * package never changes: the blink's cause does not happen, rather than being covered.
     *
     * The cause is a widget's tap going through WorkManager at all. Goes when home_widget runs
     * taps without it (its direct mode, ABausG/home_widget#406, not released yet).
     */
    internal fun keepWorkPending(context: Context) {
        runCatching {
            WorkManager.getInstance(context).enqueueUniqueWork(
                "widget-keep-pending",
                ExistingWorkPolicy.KEEP,
                OneTimeWorkRequestBuilder<IdleWorker>().setInitialDelay(3650, TimeUnit.DAYS).build(),
            )
        }
    }

    /**
     * Merges the keys the widget's background tap saved through home_widget ("snapshotPatch" in
     * its preferences, home_widget_background.dart) into the snapshot, so the widget shows the new
     * state before the app runs again: a null removes a key.
     */
    internal fun applyPatch(context: Context): Map<String, Any?>? {
        val hw = context.getSharedPreferences("HomeWidgetPreferences", Context.MODE_PRIVATE)
        val patch = hw.getString("snapshotPatch", null)?.let { runCatching { JSONObject(it) }.getOrNull() } ?: return null
        hw.edit().remove("snapshotPatch").apply()
        val keys = patch.keys().asSequence().associateWith { patch.opt(it) }
        merge(context, keys)
        return keys
    }

    /** Takes an update's outcome off the widget after [UPDATE_RESULT_MS], as the app's tile does. */
    internal fun clearUpdateResult(context: Context, pending: android.content.BroadcastReceiver.PendingResult) {
        android.os.Handler(android.os.Looper.getMainLooper()).postDelayed({
            patchSnapshot(context, mapOf("updateResult" to null))
            pending.finish()
        }, UPDATE_RESULT_MS)
    }

    /** Merges [keys] into the snapshot (a null removes one) and redraws the widgets. */
    internal fun patchSnapshot(context: Context, keys: Map<String, Any?>) {
        merge(context, keys)
        refresh(context)
    }

    private fun merge(context: Context, keys: Map<String, Any?>) {
        val prefs = prefs(context)
        val json = prefs.getString(KEY_SNAPSHOT, null)?.let { runCatching { JSONObject(it) }.getOrNull() } ?: JSONObject()
        for ((key, value) in keys) {
            if (value == null || value == JSONObject.NULL) json.remove(key) else json.put(key, value)
        }
        prefs.edit().putString(KEY_SNAPSHOT, json.toString()).putLong(KEY_SNAPSHOT_AT, System.currentTimeMillis()).apply()
    }

    /**
     * Stores the app's new snapshot and redraws the widgets. While the core does not run the app
     * sends no proxy, and the widget shows none ([WidgetState.proxy]).
     */
    fun saveSnapshot(context: Context, snapshot: String) {
        val prefs = prefs(context)
        prefs.edit().putString(KEY_SNAPSHOT, snapshot).putLong(KEY_SNAPSHOT_AT, System.currentTimeMillis()).apply()
        refresh(context)
    }

    /**
     * A text the app last sent in its language (the snapshot's `l`), else this build's own [res].
     * The app sends its snapshot whether or not a widget is on the home screen.
     */
    fun label(context: Context, key: String, @StringRes res: Int): String =
        prefs(context).getString(KEY_SNAPSHOT, null)
            ?.let { runCatching { JSONObject(it).optJSONObject("l")?.text(key) }.getOrNull() }
            ?: context.getString(res)

    /**
     * A new process runs no VPN service yet, whatever the stored status says: after a reboot, or
     * when Android ended the process, the last snapshot and service status still said connecting
     * or connected, and the widget showed it (and its Hi button tried to stop what was not there)
     * until the app opened. A service that starts in this process reports its own status after.
     */
    internal fun onProcessStart(context: Context) {
        prefs(context).edit().putString(KEY_SERVICE, Status.Stopped.name).putLong(KEY_SERVICE_AT, System.currentTimeMillis()).commit()
        refresh(context)
    }

    /** The VPN service's status, which the widget follows also while no app UI runs. */
    fun onServiceStatus(context: Context, status: Status) {
        val prefs = prefs(context)
        if (prefs.getString(KEY_SERVICE, null) == status.name) return
        prefs.edit().putString(KEY_SERVICE, status.name).putLong(KEY_SERVICE_AT, System.currentTimeMillis()).apply()
        refresh(context)
    }

    /**
     * With the kill switch's hold-to-stop, the first tap on a running widget's Hi button arms the
     * stop: a widget has no long press, so a second tap within [STOP_WINDOW_MS] is its hold. The
     * widget says "Tap again to stop" until the window ends, then goes back by itself.
     */
    internal fun armStop(context: Context, pending: android.content.BroadcastReceiver.PendingResult) {
        prefs(context).edit().putLong(KEY_STOP_ARMED_AT, SystemClock.elapsedRealtime()).commit()
        refresh(context)
        android.os.Handler(android.os.Looper.getMainLooper()).postDelayed({
            refresh(context)
            pending.finish()
        }, STOP_WINDOW_MS + 200)
    }

    private fun stopArmed(context: Context): Boolean {
        val since = SystemClock.elapsedRealtime() - prefs(context).getLong(KEY_STOP_ARMED_AT, Long.MIN_VALUE / 2)
        return since in 0..STOP_WINDOW_MS
    }

    /** Redraws the widgets on the home screen, of every size; nothing when there are none. */
    fun refresh(context: Context) {
        val manager = AppWidgetManager.getInstance(context) ?: return
        val ids = WidgetSize.values().map { it.provider }.flatMap { provider ->
            runCatching { manager.getAppWidgetIds(ComponentName(context, provider)).toList() }.getOrDefault(emptyList())
        }
        if (ids.isEmpty()) return
        update(context, manager, ids.toIntArray())
    }

    internal fun update(context: Context, manager: AppWidgetManager, ids: IntArray) {
        val state = load(context)
        for (id in ids) manager.updateAppWidget(id, viewsFor(context, manager, id, state))
    }

    /** The size of widget [id]: its provider's, the 4x2 for one the launcher no longer knows. */
    private fun sizeOf(manager: AppWidgetManager, id: Int): WidgetSize {
        val provider = runCatching { manager.getAppWidgetInfo(id)?.provider?.className }.getOrNull()
        return WidgetSize.values().firstOrNull { it.provider.name == provider } ?: WidgetSize.Medium
    }

    /**
     * Opens or closes the profile list of widget [id], in its 4x4 layout, ([profilesView]) and redraws it. Kept per
     * widget: a second 4x4 stays as it is.
     */
    internal fun picking(context: Context, id: Int, open: Boolean) {
        if (id == AppWidgetManager.INVALID_APPWIDGET_ID) return
        prefs(context).edit().putBoolean(KEY_PICKING + id, open).apply()
        val manager = AppWidgetManager.getInstance(context) ?: return
        update(context, manager, intArrayOf(id))
    }

    internal fun forgetPicking(context: Context, id: Int) {
        prefs(context).edit().remove(KEY_PICKING + id).apply()
    }

    private fun isPicking(context: Context, id: Int) = prefs(context).getBoolean(KEY_PICKING + id, false)

    /** A broadcast to widget [id] itself, with [action]: any provider takes it (onReceive). */
    private fun toWidget(context: Context, id: Int, action: String, flags: Int = PendingIntent.FLAG_IMMUTABLE): PendingIntent =
        PendingIntent.getBroadcast(
            context, id,
            Intent(context, HiddifyWidgetLarge::class.java).setAction(action).putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, id),
            flags or PendingIntent.FLAG_UPDATE_CURRENT,
        )

    /**
     * The views of widget [id], as the user set it up ([WidgetConfig]). Every size comes in the
     * forms of [Fit], each with the room it needs to show this state whole ([room]), and the
     * largest that fits the widget's real box is shown: the row of buttons, then the subscription's
     * use, give way before anything is cut. So each provider shows its own size, and a widget of
     * another size (one added before 6.1, then resized freely) shows the size its box holds, not a
     * layout stretched or cut. From Android 12 the launcher picks among them itself; before, the
     * size it reports picks one here.
     *
     * The 4x4's layout shows its own profile list instead while it is open ([picking]).
     */
    private fun viewsFor(context: Context, manager: AppWidgetManager, id: Int, state: WidgetState): RemoteViews {
        if (isPicking(context, id) && Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            return profilesView(context, state, id)
        }
        val config = WidgetConfig.load(context, id)
        // the Hi button connects and disconnects in every size: a Connect button in the row only
        // said it twice, so one saved by an older version is left out
        val actions = config.actions.filter { it != WidgetAction.Connect && state.offers(it) }
        val fits = fitsFor(actions)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val sizes = LinkedHashMap<SizeF, RemoteViews>()
            for (fit in fits) {
                val room = room(fit, state).let { SizeF(it.width, it.height) }
                // a form that needs the room of one before it shows instead: it is worth more
                // (the user's row of buttons over the use; the use where there is none to show)
                sizes[room] = views(context, state, fit, actions, id)
            }
            return RemoteViews(sizes)
        }
        val options = manager.getAppWidgetOptions(id)
        val width = options?.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH) ?: 0
        val height = options?.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT) ?: 0
        // a launcher that says no size gets its provider's size, whole
        val fit = if (width == 0 || height == 0) fitsFor(actions).filter { it.size == sizeOf(manager, id) }.last()
        // (the Hi button's size is set from Android 12 alone)
        else pick(fits.filterNot { it.smallHi }, width.toFloat(), height.toFloat(), state)
        return views(context, state, fit, actions, id)
    }

    /**
     * One form of the widget: a layout, with or without the subscription's use; with or without
     * the row of buttons under it, in its [rows] (the buttons wrap to a second one) of [perRow] each.
     */
    internal data class Fit(val size: WidgetSize, val sub: Boolean = true, val row: Boolean = false, val rows: Int = 1, val wide: Boolean = false, val perRow: Int = 0, val smallHi: Boolean = false)

    /**
     * Every form, from the least to the most: the launcher shows the largest that fits (at most 16,
     * the most a RemoteViews takes). The subscription's use gives way on the 4x2 alone, or for the
     * user's buttons: a larger layout without it showed less, not more. The 2x2 and the bar have
     * no row of buttons: next to their Hi button they left no room. The bar names the proxy from 3
     * cells wide ([wide][Fit.wide]): on 2 its line was cut to a word, so there it has the state or
     * the ping alone.
     */
    private val FITS = listOf(
        Fit(WidgetSize.Bar), Fit(WidgetSize.Bar, wide = true),
        Fit(WidgetSize.Small),
        Fit(WidgetSize.Medium, sub = false), Fit(WidgetSize.Medium), Fit(WidgetSize.Medium, sub = false, row = true), Fit(WidgetSize.Medium, row = true),
        Fit(WidgetSize.Large), Fit(WidgetSize.Large, sub = false, row = true),
        Fit(WidgetSize.Large, row = true, smallHi = true), Fit(WidgetSize.Large, row = true),
    )

    /**
     * The forms of [size], from the least to the most. The row without the subscription's use is
     * for the user's [buttons] alone: they are worth its line, the button that opens the app alone
     * is not.
     */
    internal fun fitsOf(size: WidgetSize, buttons: Boolean, rows: Int = 1, perRow: Int = 0): List<Fit> =
        FITS.filter { it.size == size && (buttons || !it.row || it.sub) }.map { if (it.row) it.copy(rows = rows, perRow = perRow) else it }

    /** The forms of every size for the [actions]. */
    private fun fitsFor(actions: List<WidgetAction>) =
        WidgetSize.values().flatMap { fitsOf(it, actions.isNotEmpty(), rowsOf(actions), perRowOf(actions)) }

    /** The rows the [actions] and the button that opens the app take ([compose]). */
    internal fun rowsOf(actions: List<WidgetAction>) = (actions.size + 1 + ROW_WIDE - 1) / ROW_WIDE

    /** The most buttons in one of those rows: they are shared out evenly ([compose]). */
    internal fun perRowOf(actions: List<WidgetAction>) = (actions.size + 1 + rowsOf(actions) - 1) / rowsOf(actions)

    /**
     * The largest of [fits] that fits [width] x [height] dp, the later of two as large (as the
     * launcher's map keeps it, [viewsFor]), else the least of them.
     */
    internal fun pick(fits: List<Fit>, width: Float, height: Float, s: WidgetState): Fit {
        fun area(f: Fit) = room(f, s).let { it.width * it.height }
        return fits.filter { room(it, s).let { r -> r.width <= width && r.height <= height } }.asReversed().maxByOrNull(::area)
            ?: fits.minBy(::area)
    }

    /**
     * The least room, in dp, [fit] needs to show [s] whole: the heights of its layout's parts
     * (res/layout/widget_*.xml), as they measure on the lab's Android 17 (the 4x2's column of the
     * Hi button, its state and the ping: 142.5), and a few dp to spare. Change them with the
     * layouts: a part the sum leaves out is cut on the widgets just its size.
     *
     * The ping counts while there is none: the widget keeps its form when it connects, where one
     * that changed jumped under the finger that tapped it.
     */
    internal fun room(fit: Fit, s: WidgetState): Room {
        // never less than a form before it: the launcher shows the largest that fits, and the
        // user's row of buttons is worth more than the use, though without its padding it is lower
        val before = FITS.takeWhile { it != fit.copy(rows = 1) }.filter { it.size == fit.size }
        val own = ownRoom(fit, s)
        return own.copy(height = (before.map { ownRoom(it, s).height } + own.height).max())
    }

    private fun ownRoom(fit: Fit, s: WidgetState): Room {
        val sub = fit.sub && s.profile != null && s.usageText != null
        val chain = s.chain != null
        val update = s.profile != null && s.remote
        // the padding over and under the layout: under it only a little over the row ([compose])
        val outer = if (fit.size == WidgetSize.Large) 14f else 12f
        val pad = outer + if (fit.row) BODY_BOTTOM_DP.toFloat() else outer
        val body = when (fit.size) {
            // the Hi button, centered in the row
            WidgetSize.Bar -> 46f
            // padding, the profile's line (its update button 22), the Hi button, the state or the
            // ping, the proxy's line
            WidgetSize.Small -> pad + (if (update) 22f else 16f) + 4f + 64f + 4f + 21.5f + 3f + 13f
            WidgetSize.Medium -> {
                // the Hi button's column: the button, the state or the ping in its place
                val column = pad + 70f + 5f + 21.5f
                // the profile and the proxy share the rest in halves: the larger of the two counts twice
                val profile = 40f + (if (sub) 25f else 0f)
                // with the row, the hop is named over the server: no row of its own
                val proxy = if (chain && !fit.row) 61.5f else 46.5f
                maxOf(column, pad + 8f + 2 * maxOf(profile, proxy))
            }
            // padding, the profile's card, the Hi button with the state or the ping under it, the
            // proxy's card
            WidgetSize.Large -> pad + 46f + (if (sub) 33f else 0f) + 8f + (if (fit.smallHi) HI_SMALL_DP else HI_LARGE_DP) + 8f + 21.5f + 8f + 55.5f
        }
        // the width: Android's own for 2, 3 and 4 cells on a typical phone (73 x cells - 16), the
        // least the designs were made for. Narrower, the 4x2's cards cut their names (a 3 x 2
        // widget, about 250): the 2x2 shows there instead
        // (the bar on 2 cells: its button and the ping, which a phone's 2 cells hold: Android's
        // least, 130, cut the ping). The 4x4's column holds on 3 cells; its row of buttons, each
        // as wide as its icon, as wide as they are
        val width = when {
            fit.size == WidgetSize.Bar -> if (fit.wide) 203f else 160f
            fit.size == WidgetSize.Small -> 130f
            fit.size == WidgetSize.Large -> 203f
            else -> 276f
        }.let { if (fit.row) maxOf(it, ROW_PAD_DP + fit.perRow * BUTTON_DP) else it }
        // the row: one, or two lower ones, the second with the widget's bottom padding under it
        val actions = when {
            !fit.row -> 0f
            fit.rows > 1 -> 2 * ROW2_HEIGHT_DP + ROW_BOTTOM_DP
            else -> ACTIONS_DP
        }
        return Room(width, body + SPARE_DP + actions)
    }

    /** Width and height in dp (android.util.SizeF has no body in the unit tests). */
    internal data class Room(val width: Float, val height: Float)

    /** dp each form keeps to spare: text measures a little larger on some phones. */
    private const val SPARE_DP = 4f

    internal fun views(context: Context, s: WidgetState, fit: Fit, actions: List<WidgetAction>, id: Int = AppWidgetManager.INVALID_APPWIDGET_ID): RemoteViews =
        if (fit.row) compose(context, s, fit, actions, id) else build(context, s, fit, id)

    /**
     * The layout of [fit] with the row under it on one glass card (widget_frame.xml): the user's
     * [actions], then the button that opens the app.
     */
    private fun compose(context: Context, s: WidgetState, fit: Fit, actions: List<WidgetAction>, id: Int): RemoteViews {
        // the buttons, then the one that opens the app, each as wide as its icon; more than a row
        // holds wrap to a second row, the two shared out evenly and centered
        val rows = rowsOf(actions)
        val body = build(context, s, fit, id)
        // the frame draws the glass for both: the body's own would be a second card in the first
        body.setInt(android.R.id.background, "setBackgroundResource", 0)
        // the row sits close under the body: the body's own padding under it would be a gap
        // over the buttons (the sizes' padding: widget_small.xml … widget_large.xml)
        val outer = (if (fit.size == WidgetSize.Large) 14 else 12) * context.resources.displayMetrics.density
        body.setViewPadding(android.R.id.background, outer.toInt(), outer.toInt(), outer.toInt(), (BODY_BOTTOM_DP * context.resources.displayMetrics.density).toInt())
        val frame = RemoteViews(context.packageName, R.layout.widget_frame)
        // the frame's root (widget_frame.xml): the first view with this id, before the body's own
        frame.setInt(android.R.id.background, "setLayoutDirection", s.direction)
        frame.removeAllViews(R.id.widget_body)
        frame.addView(R.id.widget_body, body)
        frame.removeAllViews(R.id.widget_actions)
        frame.removeAllViews(R.id.widget_actions2)
        val buttons = actions.map { actionView(context, s, it) } + openAppView(context, s, alone = actions.isEmpty())
        val width = (buttons.size + rows - 1) / rows
        buttons.chunked(width).forEachIndexed { i, row ->
            val id = if (i == 0) R.id.widget_actions else R.id.widget_actions2
            row.forEach { frame.addView(id, it) }
        }
        // both cases set every value the other changes: a launcher puts the new views onto the old
        // ones (the same widget_frame), so a second row left from before would stay, empty
        val density = context.resources.displayMetrics.density
        val pad = (10 * density).toInt()
        frame.setViewVisibility(R.id.widget_actions2, if (rows > 1) View.VISIBLE else View.GONE)
        frame.setViewPadding(R.id.widget_actions, pad, 0, pad, if (rows > 1) 0 else (ROW_BOTTOM_DP * density).toInt())
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            // two rows a little lower than one, their buttons of one height: the second keeps
            // the widget's bottom padding under them
            val one = context.resources.getDimension(R.dimen.widget_actions_height)
            // two rows close up to the body: its own padding parts them
            val gap = if (rows > 1) 0f else context.resources.getDimension(R.dimen.widget_actions_gap)
            frame.setViewLayoutMargin(R.id.widget_actions, RemoteViews.MARGIN_TOP, gap, android.util.TypedValue.COMPLEX_UNIT_PX)
            if (rows > 1) {
                frame.setViewLayoutHeight(R.id.widget_actions, ROW2_HEIGHT_DP, android.util.TypedValue.COMPLEX_UNIT_DIP)
                frame.setViewLayoutHeight(R.id.widget_actions2, ROW2_HEIGHT_DP + ROW_BOTTOM_DP, android.util.TypedValue.COMPLEX_UNIT_DIP)
            } else {
                frame.setViewLayoutHeight(R.id.widget_actions, one, android.util.TypedValue.COMPLEX_UNIT_PX)
            }
        }
        return frame
    }

    /**
     * The profiles as the app's list: each as the app's profile card ([fillProfileItem]), the
     * active one outlined; a tap closes the list of the 4x4 [id] and makes the profile the active
     * one without the app ([ACTION_PICKED]). The list scrolls when it holds more than its room.
     */
    @androidx.annotation.RequiresApi(Build.VERSION_CODES.S)
    private fun profileList(context: Context, s: WidgetState, v: RemoteViews, id: Int) {
        val items = RemoteViews.RemoteCollectionItems.Builder().setHasStableIds(true)
        for (p in s.profiles) {
            val item = RemoteViews(context.packageName, if (s.fa) R.layout.widget_profile_item_fa else R.layout.widget_profile_item)
            item.setInt(R.id.widget_item, "setLayoutDirection", s.direction)
            fillProfileItem(p, item, active = p.id == s.profileId)
            item.setOnClickFillInIntent(R.id.widget_item, Intent().setData(Uri.parse("hiddify://widget/profile/${Uri.encode(p.id)}")))
            items.addItem(p.id.hashCode().toLong(), item)
        }
        v.setRemoteAdapter(R.id.widget_profile_list, items.build())
        // each item fills in its profile; mutable for that, to this app's own receiver alone
        v.setPendingIntentTemplate(R.id.widget_profile_list, toWidget(context, id, ACTION_PICKED, PendingIntent.FLAG_MUTABLE))
    }

    /** Shows [p] in the item [v] (widget_profile_item.xml): its name, and its subscription's use. */
    internal fun fillProfileItem(p: WidgetProfile, v: RemoteViews, active: Boolean = false) {
        v.setTextViewText(R.id.widget_item_name, p.name)
        // the active one outlined, as in the app's list
        if (active) v.setInt(R.id.widget_item, "setBackgroundResource", R.drawable.widget_profile_card)
        v.setViewVisibility(R.id.widget_item_sub, if (p.usageText != null) View.VISIBLE else View.GONE)
        if (p.usageText == null) return
        // the use's bar shows unlimited too, empty, as in the app: it parts the name from the use
        v.setViewVisibility(R.id.widget_item_usage, if (!p.subWarn) View.VISIBLE else View.GONE)
        v.setViewVisibility(R.id.widget_item_usage_warn, if (p.subWarn) View.VISIBLE else View.GONE)
        v.setProgressBar(if (p.subWarn) R.id.widget_item_usage_warn else R.id.widget_item_usage, 1000, p.progress, false)
        v.setTextViewText(R.id.widget_item_usage_text, p.usageText)
        v.setTextViewText(R.id.widget_item_remain_text, p.remainText ?: "")
        if (p.subWarn) v.setTextColor(R.id.widget_item_remain_text, COLOR_BAD)
    }

    /**
     * The whole 4x4 [id] as the profile list: every profile as the app's profile card, the active
     * one outlined, under its title and a close button.
     */
    @androidx.annotation.RequiresApi(Build.VERSION_CODES.S)
    internal fun profilesView(context: Context, s: WidgetState, id: Int): RemoteViews {
        val v = RemoteViews(context.packageName, if (s.fa) R.layout.widget_profiles_fa else R.layout.widget_profiles)
        v.setInt(android.R.id.background, "setLayoutDirection", s.direction)
        // "Profile": the 2x2 has no room for "Choose profile"
        v.setTextViewText(R.id.widget_profiles_title, s.label(context, "profile", R.string.widget_profile))
        v.setContentDescription(R.id.widget_profiles_close, s.label(context, "close", R.string.widget_close))
        v.setOnClickPendingIntent(R.id.widget_profiles_close, toWidget(context, id, ACTION_PICK_CLOSE))
        profileList(context, s, v, id)
        return v
    }

    /** The ping, while connected and known. */
    private fun pingOf(s: WidgetState): Int? = s.ping?.takeIf { s.running && it > 0 }

    /** Shows [s]'s ping in the pill [chip], with its [text] and [icon], in its color. */
    private fun showPing(context: Context, s: WidgetState, v: RemoteViews, chip: Int, text: Int, icon: Int) {
        val ping = pingOf(s) ?: return
        val timeout = ping >= MAX_DELAY
        val color = when {
            timeout || ping >= 1500 -> COLOR_BAD
            ping >= 800 -> COLOR_MID
            else -> COLOR_GOOD
        }
        v.setViewVisibility(chip, View.VISIBLE)
        v.setTextViewText(text, if (timeout) s.label(context, "timeout") else pingText(ping))
        v.setInt(icon, "setColorFilter", color)
        v.setContentDescription(chip, "${s.label(context, "ping")} ${if (timeout) s.label(context, "timeout") else "$ping ms"}")
    }

    /** The row's last button: opens the app. Alone it fills the row with its name, else an icon. */
    private fun openAppView(context: Context, s: WidgetState, alone: Boolean): RemoteViews {
        val v = RemoteViews(context.packageName, R.layout.widget_open_app)
        val label = s.label(context, "openApp", R.string.widget_open_app)
        if (alone) {
            v.setViewVisibility(R.id.widget_open_app_text, View.VISIBLE)
            v.setTextViewText(R.id.widget_open_app_text, label)
        }
        v.setContentDescription(R.id.widget_open_app, label)
        v.setOnClickPendingIntent(R.id.widget_open_app, link(context, "home", 5))
        return v
    }

    /**
     * One button: lit in its setting's color while that is on. A setting changes in the app,
     * which opens for the tap: the change goes through its settings, so a running connection
     * follows it, and a step that needs the user (the kill switch's warning) can ask.
     */
    private fun actionView(context: Context, s: WidgetState, action: WidgetAction): RemoteViews {
        val v = RemoteViews(context.packageName, R.layout.widget_action)
        val on = if (action == WidgetAction.Connect) s.running || s.busy else action.toggle && s.isOn(action)
        val color = when {
            !on -> COLOR_CHAIN_IDLE
            action == WidgetAction.Extra -> COLOR_EXTRA
            action == WidgetAction.Unblocker -> COLOR_UNBLOCKER
            action == WidgetAction.KillSwitch -> COLOR_BAD
            action == WidgetAction.Connect -> COLOR_HI_ON
            else -> COLOR_HI_BUSY
        }
        v.setInt(R.id.widget_action, "setBackgroundResource", if (on) R.drawable.widget_action_on else R.drawable.widget_action_off)
        if (action.icon == 0) {
            v.setViewVisibility(R.id.widget_action_icon, View.GONE)
            v.setViewVisibility(R.id.widget_action_text, View.VISIBLE)
            v.setTextViewText(R.id.widget_action_text, "IPv6")
            v.setTextColor(R.id.widget_action_text, color)
        } else {
            v.setImageViewResource(R.id.widget_action_icon, action.icon)
            v.setInt(R.id.widget_action_icon, "setColorFilter", color)
        }
        v.setContentDescription(
            R.id.widget_action,
            // the power button says what a tap does, as the Hi button
            if (action == WidgetAction.Connect && on) s.label(context, "disconnect") else s.label(context, "a_${action.key}", action.label),
        )
        val requestCode = 20 + action.ordinal
        val tap = when (action) {
            WidgetAction.Connect -> if (s.profile == null) link(context, "add", 2) else toggleIntent(context, s)
            // with the state the tap asks for, so a tap the app gets twice does not turn it back; it
            // turns without the app ([background]), unless the app must ask: what the snapshot
            // says, or the VPN permission a connection moving to VPN mode needs
            else -> "toggle/${action.key}/${if (on) "off" else "on"}".let {
                val vpnAsked = action == WidgetAction.Mode && on && s.running && VpnService.prepare(context) != null
                if (action.key in s.needsApp || vpnAsked) link(context, it, requestCode) else background(context, it)
            }
        }
        v.setOnClickPendingIntent(R.id.widget_action, tap)
        return v
    }

    /**
     * The app's snapshot, with the service's status when that changed after it: the app may not
     * run (the service started from the quick settings tile, or stopped from its notification).
     */
    internal fun load(context: Context): WidgetState {
        val prefs = prefs(context)
        val json = prefs.getString(KEY_SNAPSHOT, null)?.let { runCatching { JSONObject(it) }.getOrNull() } ?: JSONObject()
        var status = json.optString("status", "off")
        var ping: Int? = if (json.has("ping")) json.optInt("ping") else null
        var statusText = json.text("statusText")
        val service = prefs.getString(KEY_SERVICE, null)?.let { name -> Status.values().firstOrNull { it.name == name } }
        if (service != null && prefs.getLong(KEY_SERVICE_AT, 0) > prefs.getLong(KEY_SNAPSHOT_AT, 0)) {
            val fromService = when (service) {
                Status.Started -> "on"
                Status.Starting -> "connecting"
                Status.Stopping -> "disconnecting"
                Status.Stopped -> "off"
            }
            if (phase(fromService) != phase(status)) {
                status = fromService
                ping = null
                statusText = null
            }
        }
        val state = WidgetState(json, status, statusText ?: "", ping)
        return if (statusText != null) state else WidgetState(json, status, state.label(context, status), ping)
    }

    /** 0 stopped, 1 starting, 2 running, 3 stopping. */
    private fun phase(status: String) = when (status) {
        "off" -> 0
        "connecting" -> 1
        "disconnecting" -> 3
        else -> 2
    }

    /**
     * One layout filled in. The layouts follow the app's home page: the profile on top, the Hi
     * button in the middle (a tap connects or disconnects), the state and the ping under it, and
     * the active proxy at the bottom. Views a layout does not have are skipped by RemoteViews.
     */
    internal fun build(context: Context, s: WidgetState, fit: Fit, id: Int = AppWidgetManager.INVALID_APPWIDGET_ID): RemoteViews {
        val size = fit.size
        val v = RemoteViews(context.packageName, if (s.fa) size.layoutFa else size.layout)
        val root = android.R.id.background
        v.setInt(root, "setLayoutDirection", s.direction)

        // the Hi button, its mark in the state's color as on the app's connect button
        v.setInt(
            R.id.widget_hi,
            "setColorFilter",
            when {
                s.status == "on" && (s.ping ?: 0) >= MAX_DELAY -> COLOR_HI_DEGRADED
                s.status == "on" -> COLOR_HI_ON
                s.status == "error" -> COLOR_HI_ERROR
                s.status == "waiting" -> COLOR_HI_DEGRADED
                s.busy -> COLOR_HI_BUSY
                else -> COLOR_HI_OFF
            }
        )
        // a ring turns round the button until the service is up or down: the tap was taken
        v.setViewVisibility(R.id.widget_hi_busy, if (s.busy) View.VISIBLE else View.GONE)
        // the 4x4's button gives the row of buttons its room where the box is short, with the use
        // still shown; its logo and badge as on its full size. Every size set: the launcher keeps
        // the views it had
        if (fit.size == WidgetSize.Large && Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val scale = if (fit.smallHi) HI_SMALL_DP / HI_LARGE_DP else 1f
            for ((view, dp) in listOf(R.id.widget_hi_tap to HI_LARGE_DP, R.id.widget_hi to 46f, R.id.widget_chain to 32f)) {
                v.setViewLayoutWidth(view, dp * scale, android.util.TypedValue.COMPLEX_UNIT_DIP)
                v.setViewLayoutHeight(view, dp * scale, android.util.TypedValue.COMPLEX_UNIT_DIP)
            }
        }
        // hold-to-stop armed by a first tap: the state says what the second does, the mark turns red
        val armed = s.running && KillSwitch.holdToStop && stopArmed(context)
        val statusText = if (armed) s.label(context, "tapAgain", R.string.widget_tap_again) else s.statusText
        if (armed) v.setInt(R.id.widget_hi, "setColorFilter", COLOR_HI_ERROR)
        v.setTextViewText(R.id.widget_status, statusText)
        // the host may reapply onto the views of the last update: undo a hide the ping made then
        v.setViewVisibility(R.id.widget_status, View.VISIBLE)
        val actionText = s.label(context, if (s.running || s.busy) "disconnect" else "connect")
        v.setContentDescription(R.id.widget_hi_tap, "$actionText · $statusText")

        // the chain hop, as the badge on the app's button: extra security a shield in green, the
        // unblocker a door in orange; red when it failed, grey while it waits
        if (s.chain == null) {
            v.setViewVisibility(R.id.widget_chain, View.GONE)
        } else {
            val unblocker = s.chain == "unblocker"
            val glyph = when {
                unblocker && (s.chainState == "on" || s.chainState == "connecting") -> R.drawable.widget_chain_door_open
                unblocker -> R.drawable.widget_chain_door
                s.chainState == "on" -> R.drawable.widget_chain_shield_ok
                s.chainState == "failed" -> R.drawable.widget_chain_shield_bad
                else -> R.drawable.widget_chain_shield
            }
            val color = when (s.chainState) {
                "failed" -> COLOR_BAD
                "waiting", "off" -> COLOR_CHAIN_IDLE
                else -> if (unblocker) COLOR_UNBLOCKER else COLOR_EXTRA
            }
            v.setViewVisibility(R.id.widget_chain, View.VISIBLE)
            v.setImageViewResource(R.id.widget_chain_icon, glyph)
            v.setInt(R.id.widget_chain_icon, "setColorFilter", color)
            v.setContentDescription(R.id.widget_chain, s.chainText)

            // the hop's row on the proxy card, as in the app: the unblocker above the server (the
            // server dials through it), extra security below (it dials through the server). The 4x2
            // shows it small, without the line over the server's name; the short 4x4 and the 4x2 with the
            // row have no room and name the hop over the server.
            val tint = when (s.chainState) {
                "failed" -> COLOR_BAD
                "waiting", "off" -> COLOR_CHAIN_IDLE
                else -> if (unblocker) COLOR_UNBLOCKER_TEXT else COLOR_EXTRA_TEXT
            }
            val kind = when (s.chainState) {
                "failed" -> "failed"
                "waiting", "off" -> "idle"
                else -> if (unblocker) "unblocker" else "extra"
            }
            if (size == WidgetSize.Medium && !fit.row) {
                v.setViewVisibility(R.id.widget_proxy_detail, View.GONE)
                val top = unblocker
                val row = if (top) R.id.widget_hop_t else R.id.widget_hop_b
                v.setViewVisibility(row, View.VISIBLE)
                v.setInt(row, "setBackgroundResource", hopBackground(kind, top))
                val flag = if (top) R.id.widget_hop_flag_t else R.id.widget_hop_flag_b
                v.setTextViewText(flag, s.chainFlag ?: "")
                val ip = if (top) R.id.widget_hop_ip_t else R.id.widget_hop_ip_b
                v.setTextViewText(ip, "")
                v.setTextColor(ip, tint)
                val chip = if (top) R.id.widget_hop_chip_t else R.id.widget_hop_chip_b
                v.setInt(chip, "setBackgroundResource", hopChip(kind))
                val icon = if (top) R.id.widget_hop_icon_t else R.id.widget_hop_icon_b
                v.setImageViewResource(icon, glyph)
                v.setInt(icon, "setColorFilter", tint)
                val name = if (top) R.id.widget_hop_name_t else R.id.widget_hop_name_b
                v.setTextViewText(name, s.chainName ?: "")
                v.setTextColor(name, tint)
                v.setContentDescription(row, listOfNotNull(s.chainName, s.chainIp).joinToString(" "))
            } else if (size == WidgetSize.Large || size == WidgetSize.Medium) {
                v.setTextViewText(R.id.widget_proxy_detail, s.chainName ?: s.label(context, "proxy"))
                v.setTextColor(R.id.widget_proxy_detail, tint)
            }
        }

        // ping: in the state's place once connected, in every size: the green mark already says
        // connected. An error or a wait keeps its words: the mark's color alone does not say which
        v.setViewVisibility(R.id.widget_ping_chip, View.GONE)
        v.setViewVisibility(R.id.widget_status, View.VISIBLE)
        if (pingOf(s) != null && s.status == "on") {
            v.setViewVisibility(R.id.widget_status, View.GONE)
            showPing(context, s, v, R.id.widget_ping_chip, R.id.widget_ping, R.id.widget_ping_icon)
        }

        // profile
        v.setTextViewText(R.id.widget_profile_name, s.profile ?: s.label(context, "addProfile"))
        v.setViewVisibility(R.id.widget_profile_add, if (s.profile == null) View.VISIBLE else View.GONE)
        v.setContentDescription(R.id.widget_profile_card, "${s.label(context, "profile")}: ${s.profile ?: s.label(context, "addProfile")}")
        // the subscription's update, a disc before the name as the app's button before it:
        // turning while it runs
        val canUpdate = s.profile != null && s.remote
        val result = s.updateResult.takeIf { canUpdate && !s.updating }
        v.setViewVisibility(R.id.widget_profile_update, if (canUpdate && !s.updating && result == null) View.VISIBLE else View.GONE)
        v.setViewVisibility(R.id.widget_profile_updating, if (canUpdate && s.updating) View.VISIBLE else View.GONE)
        // then a check or an error, as the app's profile tile
        v.setViewVisibility(R.id.widget_profile_update_result, if (result != null) View.VISIBLE else View.GONE)
        if (result != null) {
            v.setImageViewResource(R.id.widget_profile_update_result, if (result == "ok") R.drawable.widget_update_ok else R.drawable.widget_update_failed)
            v.setInt(R.id.widget_profile_update_result, "setBackgroundResource", if (result == "ok") R.drawable.widget_update_chip_ok else R.drawable.widget_update_chip_failed)
        }
        v.setContentDescription(R.id.widget_profile_update, s.label(context, "a_update", R.string.widget_a_update))
        // the subscription's use, in the forms with room for it ([room])
        if (fit.sub && s.profile != null && s.usageText != null) {
            v.setViewVisibility(R.id.widget_sub, View.VISIBLE)
            // the use's bar shows unlimited too, empty, as in the app: it parts the name from the use
            v.setViewVisibility(R.id.widget_usage, if (!s.subWarn) View.VISIBLE else View.GONE)
            v.setViewVisibility(R.id.widget_usage_warn, if (s.subWarn) View.VISIBLE else View.GONE)
            val progress = ((s.usage ?: 0.0) * 1000).toInt().coerceIn(0, 1000)
            v.setProgressBar(if (s.subWarn) R.id.widget_usage_warn else R.id.widget_usage, 1000, progress, false)
            v.setTextViewText(R.id.widget_usage_text, s.usageText)
            v.setTextViewText(R.id.widget_remain_text, s.remainText ?: "")
            // the 4x2's card has room for the use alone
            if (size == WidgetSize.Medium && s.usage != null) v.setViewVisibility(R.id.widget_remain_text, View.GONE)
            // the layout's own color follows the night mode; only one that reads on both is set here
            if (s.subWarn) v.setTextColor(R.id.widget_remain_text, COLOR_BAD)
        } else {
            v.setViewVisibility(R.id.widget_sub, View.GONE)
        }

        // proxy
        val proxyName = s.proxy ?: "—"
        // the 2x2 and the bar name it in one line under the state; the bar's state alone, centered
        // beside the button, while there is none, and on 2 cells
        val compact = size == WidgetSize.Small || size == WidgetSize.Bar
        if (size == WidgetSize.Bar) v.setViewVisibility(R.id.widget_proxy_name, if (!fit.wide || compactProxyLine(s).isEmpty()) View.GONE else View.VISIBLE)
        if (size == WidgetSize.Bar) {
            // on 2 cells the state, two lines at most; once connected the ping at the end alone.
            // Both forms set both: the launcher puts the new views onto the old ones
            val alone = !fit.wide && pingOf(s) != null && s.status == "on"
            v.setViewVisibility(R.id.widget_bar_text, if (alone) View.GONE else View.VISIBLE)
            v.setInt(R.id.widget_status, "setMaxLines", if (fit.wide) 1 else 2)
            v.setTextViewTextSize(R.id.widget_status, android.util.TypedValue.COMPLEX_UNIT_SP, if (fit.wide) 15f else 13f)
        }
        if (size == WidgetSize.Bar && fit.wide && pingOf(s) != null && s.status == "on" && s.proxy != null) {
            // the bar's ping is at its end: the server takes the state's line, the group under it,
            // so neither is cut to a word beside the ping
            v.setViewVisibility(R.id.widget_status, View.VISIBLE)
            v.setTextViewText(R.id.widget_status, listOfNotNull(s.flag, s.proxy).joinToString(" "))
            v.setTextViewText(R.id.widget_proxy_name, s.group ?: "")
            v.setViewVisibility(R.id.widget_proxy_name, if (s.group != null) View.VISIBLE else View.GONE)
        } else if (compact) {
            v.setTextViewText(R.id.widget_proxy_name, compactProxyLine(s))
        } else {
            v.setTextViewText(R.id.widget_proxy_name, proxyName)
            // the type and the group over the name, as the app; "Active proxy" while there are none
            val detail = listOfNotNull(s.type, s.group).joinToString(" · ")
            // the 4x2 and the 4x4 put the hop's name here, set with the chain above
            if (s.chain == null) {
                v.setTextViewText(
                    R.id.widget_proxy_detail,
                    detail.ifEmpty { s.label(context, "proxy") }
                )
            }
        }
        // no proxy, faded: by the text's color, because
        // View.setAlpha can be called through RemoteViews only from Android 12 (before, the whole widget
        // showed "Problem loading widget"); the layout's own color: the 2x2 shows the proxy as
        // secondary text
        val proxyColor = context.getColor(
            if (compact) R.color.widget_text_secondary else R.color.widget_text
        )
        v.setTextColor(
            R.id.widget_proxy_name,
            if (s.proxy == null) (proxyColor and 0x00FFFFFF) or (0x8C shl 24) else proxyColor,
        )
        v.setViewVisibility(R.id.widget_proxy_flag, if (s.flag != null) View.VISIBLE else View.GONE)
        v.setViewVisibility(R.id.widget_proxy_globe, if (s.flag != null) View.GONE else View.VISIBLE)
        v.setTextViewText(R.id.widget_proxy_flag, s.flag ?: "")
        v.setViewVisibility(R.id.widget_insecure, if (s.insecure && size == WidgetSize.Large) View.VISIBLE else View.GONE)
        v.setTextViewText(R.id.widget_insecure, s.label(context, "insecure"))
        // the 2x2 says what its line shows: the group, with the server when it is sure
        val proxySpoken = if (s.proxy != null && compact) compactProxyLine(s) else proxyName
        v.setContentDescription(R.id.widget_proxy_card, "${s.label(context, "proxy")}: $proxySpoken")

        // taps: the Hi button connects or disconnects; the profile opens the 4x4's own list in its
        // place, else the widget's profile picker over the home screen (the list needs Android 12),
        // and its update button updates the subscription; the proxy opens its list in the app
        v.setOnClickPendingIntent(root, link(context, "home", 1))
        v.setOnClickPendingIntent(R.id.widget_hi_tap, if (s.profile == null) link(context, "add", 2) else toggleIntent(context, s))
        v.setOnClickPendingIntent(
            R.id.widget_profile_card,
            when {
                s.profile == null -> link(context, "add", 3)
                size == WidgetSize.Large && id != AppWidgetManager.INVALID_APPWIDGET_ID &&
                    Build.VERSION.SDK_INT >= Build.VERSION_CODES.S -> toWidget(context, id, ACTION_PICK_OPEN)
                else -> profilePicker(context)
            },
        )
        // the proxies page of the app: a group's proxies, their pings and the chain are more than a
        // widget or its dialog shows well
        v.setOnClickPendingIntent(R.id.widget_proxy_card, link(context, "proxies", 4))
        if (canUpdate) v.setOnClickPendingIntent(R.id.widget_profile_update, background(context, "update"))
        return v
    }

    /** The profile picker ([WidgetProfileActivity]). */
    private fun profilePicker(context: Context): PendingIntent = PendingIntent.getActivity(
        context, 6,
        // a new picker for each tap: one left open behind the home screen would come back with the
        // list and the active profile it was opened with
        Intent(context, WidgetProfileActivity::class.java)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TASK),
        PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
    )

    /**
     * The proxy line of the 2x2, which has room for one line. When an auto group
     * (lowest, balance) picked the server, the group comes first, as on the app's card: the server
     * alone reads as a manual pick (#2833).
     */
    internal fun compactProxyLine(s: WidgetState): String {
        val server = listOfNotNull(s.flag, s.proxy).joinToString(" ")
        val group = s.group?.takeIf { s.proxy != null } ?: return server
        return "$group · $server"
    }

    private fun hopBackground(kind: String, top: Boolean) = when (kind) {
        "extra" -> if (top) R.drawable.widget_hop_extra_top else R.drawable.widget_hop_extra_bottom
        "unblocker" -> if (top) R.drawable.widget_hop_unblocker_top else R.drawable.widget_hop_unblocker_bottom
        "failed" -> if (top) R.drawable.widget_hop_failed_top else R.drawable.widget_hop_failed_bottom
        else -> if (top) R.drawable.widget_hop_idle_top else R.drawable.widget_hop_idle_bottom
    }

    private fun hopChip(kind: String) = when (kind) {
        "extra" -> R.drawable.widget_hop_extra_chip
        "unblocker" -> R.drawable.widget_hop_unblocker_chip
        "failed" -> R.drawable.widget_hop_failed_chip
        else -> R.drawable.widget_hop_idle_chip
    }

    /** "86 ms", the number bold and the unit smaller, as the app's pill. */
    private fun pingText(ping: Int): CharSequence {
        val number = ping.toString()
        return SpannableString("$number ms").apply {
            setSpan(StyleSpan(Typeface.BOLD), 0, number.length, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
            setSpan(RelativeSizeSpan(0.85f), number.length, length, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
        }
    }

    /** Opens the app at `hiddify://widget/<action>` (lib/features/home_widget/home_widget_links.dart). */
    private fun link(context: Context, action: String, requestCode: Int): PendingIntent = PendingIntent.getActivity(
        context,
        requestCode,
        linkIntent(context, action),
        PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
    )

    /**
     * A tap that the app's Dart code runs without the app's UI, in home_widget's background engine
     * (home_widget_background.dart), or in the app when it runs. Only this app can send it: the
     * receiver is not exported, so it needs no [linkToken].
     */
    internal fun background(context: Context, action: String): PendingIntent =
        if (load(context).running && !coreReachable()) {
            link(context, action, 7)
        } else {
            HomeWidgetBackgroundIntent.getBroadcast(context, Uri.parse("hiddify://widget/$action"))
        }

    /**
     * Whether the background engine can send a change to the running core: with mutual TLS it
     * needs the server certificate that BoxService leaves when it sets the core up. When there is
     * none (that write failed), the engine could not send it: the tap goes to the app, which asks
     * the service for it, rather than change a setting the connection never gets.
     */
    private fun coreReachable(): Boolean =
        !GrpcClientProvider.usesMutualTls || File(File(Settings.baseDir, "grpc"), "server.pem").exists()

    /** The intent of [link], with the widget's token: its own screens open the app with it too. */
    internal fun linkIntent(context: Context, action: String): Intent =
        Intent(Intent.ACTION_VIEW, Uri.parse("hiddify://widget/$action"), context, MainActivity::class.java)
            .putExtra(EXTRA_LINK_TOKEN, linkToken(context))
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)

    /**
     * Starts or stops the VPN without opening the app, as the quick settings tile does: the tap
     * goes straight to the service, with no activity in between. An activity drew a window over
     * the home screen on every tap, and on a cold start it had moved itself to the back before the
     * service answered, so Android refused the foreground start from the background and the tap
     * did nothing. A widget tap may start a foreground service.
     *
     * The app opens only for what needs its UI: the VPN permission not yet given, or stopping
     * with the kill switch's hold-to-stop.
     */
    private fun toggleIntent(context: Context, s: WidgetState): PendingIntent {
        if (s.running || s.busy) {
            // hold-to-stop: the first tap arms, a second one within the window stops ([armStop])
            if (KillSwitch.holdToStop && !stopArmed(context)) {
                return PendingIntent.getBroadcast(
                    context, 11,
                    Intent(context, HiddifyWidgetProvider::class.java).setAction(ACTION_ARM_STOP),
                    PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
                )
            }
            return PendingIntent.getBroadcast(
                context, 12, Intent(Action.SERVICE_CLOSE).setPackage(context.packageName),
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
            )
        }
        // The service alone starts again what the core last ran (BoxService: Mobile.start with no
        // config), with the app's options as they are now (BoxService). So the app connects when
        // it never has (the service then fails: nothing to start), or when the active profile is
        // no longer the one last started (picked in the widget while disconnected): the core's
        // start without the app takes only a path, and would keep that request, without the
        // profile's name and the memory limit setting, for every later start (tile, always-on).
        // And it asks for the VPN permission.
        val started = Settings.activeConfigPath.takeIf { it.isNotBlank() }?.let { File(it).nameWithoutExtension }
        val profileChanged = s.profileId != null && s.profileId != started
        if (started == null || profileChanged ||
            (Settings.serviceMode == ServiceMode.VPN && VpnService.prepare(context) != null)
        ) {
            return link(context, "connect", 13)
        }
        // no app UI starts the core over gRPC here, so the service starts it itself
        val start = Intent(context, Settings.serviceClass()).putExtra(BoxService.EXTRA_START_CORE, true)
        val flags = PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            PendingIntent.getForegroundService(context, 10, start, flags)
        } else {
            PendingIntent.getService(context, 10, start, flags)
        }
    }

    /**
     * A secret only this app knows, put on the widget's own taps. MainActivity takes any
     * `hiddify://` link, from any app; a link that changes a setting or the profile without the
     * user seeing it must come from the widget the user tapped.
     */
    private fun linkToken(context: Context): String {
        val prefs = prefs(context)
        prefs.getString(KEY_LINK_TOKEN, null)?.let { return it }
        val bytes = ByteArray(16).also { SecureRandom().nextBytes(it) }
        val token = bytes.joinToString("") { "%02x".format(it) }
        prefs.edit().putString(KEY_LINK_TOKEN, token).commit()
        return token
    }

    /** The widget links that act without asking: a setting, the subscription update, the profile, connect and disconnect. */
    private val actingLinks = setOf("toggle", "update", "profile", "connect", "disconnect")

    /** The acting links the widget itself just sent, each with its time, until the app takes it ([takeLink]). */
    private val vouched = ArrayList<Pair<String, Long>>()

    /** How long a vouched link waits for the app: on a cold start Flutter reads it only once it is up. */
    private const val VOUCH_MS = 60_000L

    /**
     * Checks a widget link that acts without asking. One that carries this app's [linkToken] is
     * the widget's own tap: it is kept for [takeLink], and the app acts only on a link it finds
     * there. Any other becomes a plain "open the app": another app sent it. So does one the system
     * hands over again ([replayed]: the activity made again from its saved state, or opened from
     * the recents), which would act a second time. Called on every intent MainActivity gets,
     * before Flutter reads it.
     *
     * Android and Dart do not read a link the same way (the host's case, `.` segments, a link
     * inside another one's `url` query), so the app does not rely on the rewrite here alone.
     */
    fun guardLink(context: Context, intent: Intent?, replayed: Boolean = false) {
        val data = intent?.data ?: return
        if (!"hiddify".equals(data.scheme, ignoreCase = true) || !"widget".equals(data.host, ignoreCase = true)) return
        val segments = data.pathSegments
        if (segments.firstOrNull() !in actingLinks) return
        val token = intent.getStringExtra(EXTRA_LINK_TOKEN)
        val own = token != null && MessageDigest.isEqual(token.toByteArray(), linkToken(context).toByteArray())
        val again = replayed || (intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY) != 0
        if (own && !again) {
            synchronized(vouched) { vouched.add(segments.joinToString("/") to SystemClock.elapsedRealtime()) }
            return
        }
        intent.data = Uri.parse("hiddify://widget/home")
    }

    /**
     * Whether the widget itself just sent the acting link [action] (its path, as `toggle/lan/on`):
     * true once for each tap [guardLink] let through.
     */
    fun takeLink(action: String): Boolean = synchronized(vouched) {
        val now = SystemClock.elapsedRealtime()
        vouched.removeAll { now - it.second > VOUCH_MS }
        val at = vouched.indexOfFirst { it.first == action }
        if (at >= 0) vouched.removeAt(at)
        at >= 0
    }
}

/** Never comes due: see [HomeWidget.keepWorkPending]. */
internal class IdleWorker(context: Context, params: WorkerParameters) : Worker(context, params) {
    override fun doWork(): Result = Result.success()
}
