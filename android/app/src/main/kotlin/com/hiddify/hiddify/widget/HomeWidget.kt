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
import com.hiddify.hiddify.bg.BoxService
import com.hiddify.hiddify.bg.KillSwitch
import com.hiddify.hiddify.constant.Action
import com.hiddify.hiddify.constant.ServiceMode
import com.hiddify.hiddify.constant.Status
import es.antonborri.home_widget.HomeWidgetBackgroundIntent
import java.util.concurrent.TimeUnit
import org.json.JSONObject
import java.io.File
import java.security.MessageDigest
import java.security.SecureRandom

/**
 * The home screen widget. It shows what the app last told it ([HomeWidget.saveSnapshot]), and the
 * VPN service's own status when that changed later ([HomeWidget.onServiceStatus]), so it stays
 * right while no app UI runs. It never wakes itself: no update period, no polling, no work while
 * nothing changes.
 */
class HiddifyWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        HomeWidget.applyPatch(context)
        HomeWidget.update(context, manager, ids)
    }

    override fun onAppWidgetOptionsChanged(context: Context, manager: AppWidgetManager, id: Int, options: Bundle) {
        // From Android 12 the launcher picks the layout for each size itself; before, a resize does.
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) HomeWidget.update(context, manager, intArrayOf(id))
    }

    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == HomeWidget.ACTION_ARM_STOP) {
            HomeWidget.armStop(context, goAsync())
            return
        }
        super.onReceive(context, intent)
    }

    override fun onDeleted(context: Context, ids: IntArray) {
        WidgetConfig.delete(context, ids)
    }

    override fun onRestored(context: Context, oldIds: IntArray, newIds: IntArray) {
        // Android calls onUpdate for the new ids right after
        WidgetConfig.restored(context, oldIds, newIds)
    }
}

/**
 * The layouts, from a 2x1 bar to 4x3 and up; each larger one shows more. Each has a Persian copy
 * in the app's Persian font (tool/gen_widget_fa_layouts.py).
 */
internal enum class WidgetSize(val layout: Int, val layoutFa: Int) {
    Tiny(R.layout.widget_tiny, R.layout.widget_tiny_fa),
    Small(R.layout.widget_small, R.layout.widget_small_fa),
    Medium(R.layout.widget_medium, R.layout.widget_medium_fa),
    Large(R.layout.widget_large, R.layout.widget_large_fa),
    LargeTall(R.layout.widget_large_tall, R.layout.widget_large_tall_fa),
}

/** What the widget shows: the app's snapshot (lib/features/home_widget/home_widget_sync.dart). */
internal class WidgetState(private val json: JSONObject, val status: String, val statusText: String, val ping: Int?) {
    val profile: String? = json.text("profile")
    val proxy: String? = json.text("proxy")
    /** The proxy shown is the one of the last connection: the core is not running now. */
    val proxyStale: Boolean = json.optBoolean("proxyStale")
    val group: String? = json.text("group")
    val type: String? = json.text("type")
    val flag: String? = json.text("flag")
    val insecure: Boolean = json.optBoolean("insecure")
    val usage: Double? = if (json.has("usage")) json.optDouble("usage") else null
    val usageText: String? = json.text("usageText")
    val remainText: String? = json.text("remainText")
    val subWarn: Boolean = json.optBoolean("subWarn")
    val rtl: Boolean = json.optBoolean("rtl")
    /** The app shows Persian in Shabnam: the widget does too. */
    val fa: Boolean = json.optBoolean("fa")
    /** Extra security's terms are not agreed to yet: turning it on opens the app, which asks. */
    val extraNeedsApp: Boolean = json.optBoolean("extraNeedsApp")
    /** The chain hop: "extra" or "unblocker", null when off; its name and mode, and its state. */
    val chain: String? = json.text("chain")
    val chainText: String? = json.text("chainText")
    val chainState: String = json.optString("chainState", "off")
    val chainName: String? = json.text("chainName")
    val chainIp: String? = json.text("chainIp")
    val chainFlag: String? = json.text("chainFlag")

    val running get() = status == "on" || status == "waiting" || status == "error"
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
    val profiles: List<Pair<String, String>> = json.optJSONArray("profiles")?.let { list ->
        (0 until list.length()).mapNotNull { i ->
            val p = list.optJSONObject(i) ?: return@mapNotNull null
            val id = p.text("id") ?: return@mapNotNull null
            id to (p.text("name") ?: id)
        }
    } ?: emptyList()
    val profileId: String? = json.text("profileId")
    /** The active profile has a subscription to update; [updating] while the app updates it. */
    val remote: Boolean = json.optBoolean("remote")
    val updating: Boolean = json.optBoolean("updating")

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
    private const val KEY_SNAPSHOT_AT = "snapshot_at"
    private const val KEY_SERVICE = "service"
    private const val KEY_SERVICE_AT = "service_at"
    private const val KEY_LINK_TOKEN = "link_token"
    private const val KEY_STOP_ARMED_AT = "stop_armed_at"

    /** How long a first tap keeps the stop armed ([armStop]). */
    private const val STOP_WINDOW_MS = 5000L

    /** The widget's own broadcast: the first of the two taps that stop under hold-to-stop. */
    internal const val ACTION_ARM_STOP = "com.hiddify.app.widget.ARM_STOP"

    /** The height of the row of buttons, with its gap (widget_dimens.xml widget_actions_*). */
    private const val ACTIONS_DP = 48f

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
     * home_widget runs each background tap as WorkManager work, and WorkManager turns
     * its RescheduleReceiver off once no work is left. That changes the package, and Android then
     * draws every widget of it from its bare layout until the provider draws it again: the widget
     * blinked on each tap. One work that never comes due keeps the receiver on.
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
     * state before the app runs again: a null removes a key, and "toggles.<key>" sets one button.
     */
    internal fun applyPatch(context: Context) {
        val hw = context.getSharedPreferences("HomeWidgetPreferences", Context.MODE_PRIVATE)
        val patch = hw.getString("snapshotPatch", null)?.let { runCatching { JSONObject(it) }.getOrNull() } ?: return
        val prefs = prefs(context)
        val json = prefs.getString(KEY_SNAPSHOT, null)?.let { runCatching { JSONObject(it) }.getOrNull() } ?: JSONObject()
        for (key in patch.keys()) {
            val value = patch.opt(key)
            if (key.startsWith("toggles.")) {
                val toggles = json.optJSONObject("toggles") ?: JSONObject().also { json.put("toggles", it) }
                toggles.put(key.removePrefix("toggles."), value)
            } else if (value == null || value == JSONObject.NULL) {
                json.remove(key)
            } else {
                json.put(key, value)
            }
        }
        prefs.edit().putString(KEY_SNAPSHOT, json.toString()).putLong(KEY_SNAPSHOT_AT, System.currentTimeMillis()).apply()
        hw.edit().remove("snapshotPatch").apply()
    }

    /**
     * Stores the app's new snapshot and redraws the widgets. While the core does not run the app
     * sends no proxy; the last one is kept, marked, so the widget still says which proxy the next
     * connection uses, as long as the profile is the same.
     */
    fun saveSnapshot(context: Context, snapshot: String) {
        val prefs = prefs(context)
        var stored = snapshot
        runCatching {
            val next = JSONObject(snapshot)
            val last = prefs.getString(KEY_SNAPSHOT, null)?.let(::JSONObject)
            if (!next.has("proxy") && last != null && last.has("proxy") && last.optString("profile") == next.optString("profile")) {
                for (key in listOf("proxy", "group", "type", "flag", "insecure")) {
                    if (last.has(key)) next.put(key, last.get(key))
                }
                next.put("proxyStale", true)
                stored = next.toString()
            }
        }
        prefs.edit().putString(KEY_SNAPSHOT, stored).putLong(KEY_SNAPSHOT_AT, System.currentTimeMillis()).apply()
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

    /** Redraws the widgets on the home screen; nothing when there are none. */
    fun refresh(context: Context) {
        val manager = AppWidgetManager.getInstance(context) ?: return
        val ids = runCatching {
            manager.getAppWidgetIds(ComponentName(context, HiddifyWidgetProvider::class.java))
        }.getOrNull()
        if (ids == null || ids.isEmpty()) return
        update(context, manager, ids)
    }

    internal fun update(context: Context, manager: AppWidgetManager, ids: IntArray) {
        val state = load(context)
        for (id in ids) manager.updateAppWidget(id, viewsFor(context, manager, id, state))
    }

    /**
     * The views of widget [id], as the user set it up ([WidgetConfig]). Each layout comes in the
     * forms of [Fit], each with the room it needs to show this state whole ([room]), and the
     * largest that fits is shown: the row of buttons, then the subscription's use, give way
     * before anything is cut. From Android 12 the launcher picks among them itself, by the
     * widget's real size, also on resize; before, the size it reports picks one here.
     *
     * A size picked on the settings screen is the largest layout shown: one that does not fit
     * gives way to a smaller one, as in the auto size, for a layout drawn larger than its widget
     * was cut in half. Before Android 12 the picked size is shown whatever the reported size, for
     * launchers that report none or a wrong one.
     */
    private fun viewsFor(context: Context, manager: AppWidgetManager, id: Int, state: WidgetState): RemoteViews {
        val config = WidgetConfig.load(context, id)
        // the Hi button connects and disconnects in every size: a Connect button in the row only
        // said it twice, so one saved by an older version is left out
        val actions = config.actions.filter { it != WidgetAction.Connect && state.offers(it) }
        val fixed = config.size
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val fits = fitsUpTo(fixed, buttons = actions.isNotEmpty())
            val sizes = LinkedHashMap<SizeF, RemoteViews>()
            for (fit in fits) {
                val room = room(fit, state).let { SizeF(it.width, it.height) }
                // a form with nothing more to show than a smaller one (no subscription) needs the same room
                if (room !in sizes) sizes[room] = views(context, state, fit, actions)
            }
            return RemoteViews(sizes)
        }
        val options = manager.getAppWidgetOptions(id)
        val width = options?.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH) ?: 0
        val height = options?.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT) ?: 0
        val fits = fitsUpTo(null, buttons = actions.isNotEmpty()).filter { fixed == null || it.size == fixed }
        // a launcher that says no size gets the 4x2, the size the widget is added in
        val fit = if (width == 0 || height == 0) {
            fits.firstOrNull { it.size == (fixed ?: WidgetSize.Medium) && !it.row } ?: fits.first()
        } else {
            pick(fits, width.toFloat(), height.toFloat(), state)
        }
        return views(context, state, fit, actions)
    }

    /**
     * One form of the widget: a layout; for the bar, its wide form, with the ping at its end; with
     * or without the subscription's use; with or without the row of buttons under it.
     */
    internal data class Fit(val size: WidgetSize, val wide: Boolean = false, val sub: Boolean = true, val row: Boolean = false)

    /**
     * Every form, from the least to the most: the launcher shows the largest that fits (at most 16,
     * the most a RemoteViews takes). The subscription's use gives way on the 4x2 alone, or for the
     * user's buttons: a larger layout without it showed less, not more.
     */
    private val FITS = listOf(
        Fit(WidgetSize.Tiny), Fit(WidgetSize.Tiny, wide = true),
        Fit(WidgetSize.Tiny, row = true), Fit(WidgetSize.Tiny, wide = true, row = true),
        Fit(WidgetSize.Small), Fit(WidgetSize.Small, row = true),
        Fit(WidgetSize.Medium, sub = false), Fit(WidgetSize.Medium), Fit(WidgetSize.Medium, sub = false, row = true), Fit(WidgetSize.Medium, row = true),
        Fit(WidgetSize.Large), Fit(WidgetSize.Large, sub = false, row = true), Fit(WidgetSize.Large, row = true),
        Fit(WidgetSize.LargeTall), Fit(WidgetSize.LargeTall, row = true),
    )

    /**
     * The forms shown from Android 12: those of the picked size and the smaller ones, or all. The
     * row without the subscription's use is for the user's [buttons] alone: they are worth its
     * line, the button that opens the app alone is not.
     */
    internal fun fitsUpTo(fixed: WidgetSize?, buttons: Boolean): List<Fit> =
        FITS.filter { (fixed == null || it.size.ordinal <= fixed.ordinal) && (buttons || !it.row || it.sub) }

    /** The largest of [fits] that fits [width] x [height] dp, else the least of them. */
    internal fun pick(fits: List<Fit>, width: Float, height: Float, s: WidgetState): Fit {
        fun area(f: Fit) = room(f, s).let { it.width * it.height }
        return fits.filter { room(it, s).let { r -> r.width <= width && r.height <= height } }.maxByOrNull(::area)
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
        val sub = fit.sub && s.profile != null && s.usageText != null
        val chain = s.chain != null
        val update = s.profile != null && s.remote
        val body = when (fit.size) {
            // the Hi button, 46
            WidgetSize.Tiny -> 46f
            // padding, the profile's line (its update button 22), the Hi button, the state or the
            // ping, the proxy's line
            WidgetSize.Small -> 24f + (if (update) 22f else 16f) + 4f + 64f + 4f + 21.5f + 3f + 13f
            WidgetSize.Medium -> {
                // the Hi button's column: the button, the state, the ping (with the row, the ping is in it)
                val column = 24f + 70f + 7f + 15.5f + (if (fit.row) 0f else 5f + 21.5f)
                // the profile and the proxy share the rest in halves: the larger of the two counts twice
                val profile = 40f + (if (sub) 27f else 0f)
                // with the row, the hop is named over the server: no row of its own
                val proxy = if (chain && !fit.row) 61.5f else 45f
                maxOf(column, 24f + 8f + 2 * maxOf(profile, proxy))
            }
            // padding, the profile's card, the row of the state, the Hi button and the ping, the proxy's card
            WidgetSize.Large -> 28f + 46f + (if (sub) 33f else 0f) + 8f + 96f + 8f + 55.5f
            // padding, the profile's card, the Hi button, the state, the ping, the proxy's card and the hop's row
            WidgetSize.LargeTall -> 28f + 46f + (if (sub) 33f else 0f) + 8f + 112f + 8f + 20f +
                8f + 21.5f + 8f + 55.5f + (if (chain) 34f else 0f)
        }
        val width = if (fit.size == WidgetSize.Tiny && !fit.wide || fit.size == WidgetSize.Small) 110f else 250f
        return Room(width, body + SPARE_DP + if (fit.row) ACTIONS_DP else 0f)
    }

    /** Width and height in dp (android.util.SizeF has no body in the unit tests). */
    internal data class Room(val width: Float, val height: Float)

    /** dp each form keeps to spare: text measures a little larger on some phones. */
    private const val SPARE_DP = 4f

    private fun views(context: Context, s: WidgetState, fit: Fit, actions: List<WidgetAction>): RemoteViews =
        if (fit.row) compose(context, s, fit, actions) else build(context, s, fit)

    /**
     * The layout of [fit] with the row under it on one glass card (widget_frame.xml): the user's
     * [actions], then the button that opens the app.
     */
    private fun compose(context: Context, s: WidgetState, fit: Fit, actions: List<WidgetAction>): RemoteViews {
        val body = build(context, s, fit)
        // the frame draws the glass for both: the body's own would be a second card in the first
        body.setInt(android.R.id.background, "setBackgroundResource", 0)
        val frame = RemoteViews(context.packageName, R.layout.widget_frame)
        // the frame's root (widget_frame.xml): the first view with this id, before the body's own
        if (s.rtl) frame.setInt(android.R.id.background, "setLayoutDirection", View.LAYOUT_DIRECTION_RTL)
        frame.removeAllViews(R.id.widget_body)
        frame.addView(R.id.widget_body, body)
        frame.removeAllViews(R.id.widget_actions)
        for (action in actions) frame.addView(R.id.widget_actions, actionView(context, s, action))
        frame.addView(R.id.widget_actions, openAppView(context, s, alone = actions.isEmpty()))
        // the 4x2's ping, at the row's end (build): after the buttons, or a space after the lone one
        if (fit.size == WidgetSize.Medium && pingOf(s) != null) {
            if (actions.isEmpty()) frame.addView(R.id.widget_actions, RemoteViews(context.packageName, R.layout.widget_row_space))
            val chip = RemoteViews(context.packageName, if (s.fa) R.layout.widget_ping_chip_end_fa else R.layout.widget_ping_chip_end)
            showPing(context, s, chip, R.id.widget_ping_chip_end, R.id.widget_ping_end, R.id.widget_ping_icon_end)
            frame.addView(R.id.widget_actions, chip)
        }
        return frame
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
            // extra security turns in a Flutter engine without UI (home_widget), the app stays closed;
            // terms not agreed to yet are asked in the app
            WidgetAction.Extra -> if (!on && s.extraNeedsApp) {
                link(context, "toggle/extra/on", requestCode)
            } else {
                HomeWidgetBackgroundIntent.getBroadcast(context, Uri.parse("hiddify://widget/toggle/extra/${if (on) "off" else "on"}"))
            }
            // with the state the tap asks for, so a tap the app gets twice does not turn it back
            else -> link(context, "toggle/${action.key}/${if (on) "off" else "on"}", requestCode)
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
    internal fun build(context: Context, s: WidgetState, fit: Fit): RemoteViews {
        val size = fit.size
        val v = RemoteViews(context.packageName, if (s.fa) size.layoutFa else size.layout)
        val root = android.R.id.background
        if (s.rtl) v.setInt(root, "setLayoutDirection", View.LAYOUT_DIRECTION_RTL)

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
            if (size == WidgetSize.LargeTall || size == WidgetSize.Medium && !fit.row) {
                if (size == WidgetSize.Medium) v.setViewVisibility(R.id.widget_proxy_detail, View.GONE)
                val top = unblocker
                val row = if (top) R.id.widget_hop_t else R.id.widget_hop_b
                v.setViewVisibility(row, View.VISIBLE)
                v.setInt(row, "setBackgroundResource", hopBackground(kind, top))
                val flag = if (top) R.id.widget_hop_flag_t else R.id.widget_hop_flag_b
                v.setTextViewText(flag, s.chainFlag ?: "")
                val ip = if (top) R.id.widget_hop_ip_t else R.id.widget_hop_ip_b
                // the 4x2 has room for the flag and the name; the IP waits for the 4x4
                v.setTextViewText(ip, if (size == WidgetSize.Medium) "" else s.chainIp ?: "")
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

        // ping: in its pill under the state; at the end of the wide bar, beside the state and the
        // proxy, where under the state it pushed the proxy's line down; on the 4x2 with the row, at
        // the row's end (compose): under the state it left the row no room
        v.setViewVisibility(R.id.widget_ping_chip, View.GONE)
        v.setViewVisibility(R.id.widget_ping_chip_end, View.GONE)
        if (pingOf(s) != null && !(size == WidgetSize.Medium && fit.row)) {
            if (fit.wide) {
                showPing(context, s, v, R.id.widget_ping_chip_end, R.id.widget_ping_end, R.id.widget_ping_icon_end)
            } else {
                showPing(context, s, v, R.id.widget_ping_chip, R.id.widget_ping, R.id.widget_ping_icon)
            }
            // the 2x2 and the narrow bar have no room for both: the green mark already says
            // connected. An error or a wait keeps its words: the mark's color alone does not say which
            if (s.status == "on" && (size == WidgetSize.Small || size == WidgetSize.Tiny && !fit.wide)) {
                v.setViewVisibility(R.id.widget_status, View.GONE)
            }
        }

        // profile
        v.setTextViewText(R.id.widget_profile_name, s.profile ?: s.label(context, "addProfile"))
        v.setViewVisibility(R.id.widget_profile_add, if (s.profile == null) View.VISIBLE else View.GONE)
        v.setContentDescription(R.id.widget_profile_card, "${s.label(context, "profile")}: ${s.profile ?: s.label(context, "addProfile")}")
        // the subscription's update, beside the profile as in the app: turning while it runs
        val canUpdate = s.profile != null && s.remote
        v.setViewVisibility(R.id.widget_profile_update, if (canUpdate && !s.updating) View.VISIBLE else View.GONE)
        v.setViewVisibility(R.id.widget_profile_updating, if (canUpdate && s.updating) View.VISIBLE else View.GONE)
        v.setContentDescription(R.id.widget_profile_update, s.label(context, "a_update", R.string.widget_a_update))
        // the subscription's use, in the forms with room for it ([room])
        if (fit.sub && s.profile != null && s.usageText != null) {
            v.setViewVisibility(R.id.widget_sub, View.VISIBLE)
            val usage = s.usage
            v.setViewVisibility(R.id.widget_usage, if (usage != null && !s.subWarn) View.VISIBLE else View.GONE)
            v.setViewVisibility(R.id.widget_usage_warn, if (usage != null && s.subWarn) View.VISIBLE else View.GONE)
            val progress = ((usage ?: 0.0) * 1000).toInt().coerceIn(0, 1000)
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
        if (size == WidgetSize.Tiny || size == WidgetSize.Small) {
            // one line under the state: the proxy, else the profile on the bar
            v.setTextViewText(R.id.widget_proxy_name, compactProxyLine(s, size))
        } else {
            v.setTextViewText(R.id.widget_proxy_name, proxyName)
            // the medium card names what it is; the large one shows the type there, as the app
            val detail = listOfNotNull(s.type, s.group).joinToString(" · ")
            // the 4x2 and the short 4x4 put the hop's name here, set with the chain above
            if (s.chain == null || size == WidgetSize.LargeTall) {
                v.setTextViewText(
                    R.id.widget_proxy_detail,
                    if ((size == WidgetSize.Large || size == WidgetSize.LargeTall) && detail.isNotEmpty()) detail else s.label(context, "proxy")
                )
            }
        }
        // the last connection's proxy, faded while the core does not run: by the text's color, because
        // View.setAlpha can be called through RemoteViews only from Android 12 (before, the whole widget
        // showed "Problem loading widget"); the layout's own color: the bar and the 2x2 show the proxy as
        // secondary text
        val proxyColor = context.getColor(
            if (size == WidgetSize.Tiny || size == WidgetSize.Small) R.color.widget_text_secondary else R.color.widget_text
        )
        v.setTextColor(
            R.id.widget_proxy_name,
            if (s.proxyStale || s.proxy == null) (proxyColor and 0x00FFFFFF) or (0x8C shl 24) else proxyColor,
        )
        v.setViewVisibility(R.id.widget_proxy_flag, if (s.flag != null) View.VISIBLE else View.GONE)
        v.setViewVisibility(R.id.widget_proxy_globe, if (s.flag != null) View.GONE else View.VISIBLE)
        v.setTextViewText(R.id.widget_proxy_flag, s.flag ?: "")
        v.setViewVisibility(R.id.widget_insecure, if (s.insecure && (size == WidgetSize.Large || size == WidgetSize.LargeTall)) View.VISIBLE else View.GONE)
        v.setTextViewText(R.id.widget_insecure, s.label(context, "insecure"))
        // the bar and the 2x2 say what their line shows: the group, with the server when it is sure
        val proxySpoken = if (s.proxy != null && (size == WidgetSize.Tiny || size == WidgetSize.Small)) compactProxyLine(s, size) else proxyName
        v.setContentDescription(R.id.widget_proxy_card, "${s.label(context, "proxy")}: $proxySpoken")

        // taps: the Hi button connects or disconnects; the profile opens the widget's own profile
        // picker over the home screen, and its update button updates the subscription; the proxy
        // opens its list in the app
        v.setOnClickPendingIntent(root, link(context, "home", 1))
        v.setOnClickPendingIntent(R.id.widget_hi_tap, if (s.profile == null) link(context, "add", 2) else toggleIntent(context, s))
        v.setOnClickPendingIntent(R.id.widget_profile_card, if (s.profile == null) link(context, "add", 3) else profilePicker(context))
        v.setOnClickPendingIntent(R.id.widget_proxy_card, link(context, "proxies", 4))
        if (canUpdate) v.setOnClickPendingIntent(R.id.widget_profile_update, link(context, "update", 5))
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
     * The proxy line of the bar and the 2x2, which have room for one line. When an auto group
     * (lowest, balance) picked the server, the group comes first, as on the app's card: the server
     * alone reads as a manual pick (#2833). The server of the last connection is left out while the
     * core does not run: the next connection lets the group pick again, so only the group is sure.
     */
    internal fun compactProxyLine(s: WidgetState, size: WidgetSize): String {
        val server = listOfNotNull(s.flag, s.proxy ?: if (size == WidgetSize.Tiny) s.profile else null).joinToString(" ")
        val group = s.group?.takeIf { s.proxy != null } ?: return server
        return if (s.proxyStale) group else "$group · $server"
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
        // config). So the app connects when it never has (the service then fails: nothing to start),
        // or when the active profile is no longer the one last started (picked in the widget while
        // disconnected: it would connect the old one); and it asks for the VPN permission.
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
