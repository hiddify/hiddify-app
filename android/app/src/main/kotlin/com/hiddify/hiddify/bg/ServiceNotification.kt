package com.hiddify.hiddify.bg

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.Build
import android.util.Log
import androidx.annotation.StringRes
import androidx.core.app.NotificationCompat
import androidx.core.app.ServiceCompat
import androidx.lifecycle.MutableLiveData
import com.hiddify.core.api.v2.hcommon.Empty
import com.hiddify.core.api.v2.hcore.CoreClient
import com.hiddify.core.api.v2.hcore.SystemInfo
import com.hiddify.hiddify.Application
import com.hiddify.hiddify.MainActivity
import com.hiddify.hiddify.R
import com.hiddify.hiddify.Settings
import com.hiddify.hiddify.constant.Action
import com.hiddify.hiddify.constant.ServiceMode
import com.hiddify.hiddify.constant.Status
import com.hiddify.core.libbox.Libbox
import com.hiddify.hiddify.utils.GrpcClientProvider
import com.hiddify.hiddify.widget.HomeWidget
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.isActive

import kotlinx.coroutines.Job
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import kotlinx.coroutines.delay
import kotlinx.coroutines.CancellationException
/**
 * The persistent notification of the running service.
 *
 * Title: the active profile. Text: the outbound in use, prefixed with the live speed when
 * "Display speed in notification" is on. Header: VPN or Proxy. Everything comes from the core
 * (SystemInfo), so a profile or outbound switched while connected shows up within one poll.
 * Polling stops while the screen is off and nothing is re-posted when nothing changed.
 */
class ServiceNotification(private val status: MutableLiveData<Status>, private val service: Service) : BroadcastReceiver() {
    companion object {
        private const val notificationId = 1
        private const val notificationChannel = "service"
        private const val speedInterval = 1_000L
        private const val idleInterval = 5_000L
        val flags =
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0

        fun checkPermission(): Boolean {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
                return true
            }
            return Application.notification.areNotificationsEnabled()
        }
    }

    private val scope = CoroutineScope(Dispatchers.IO + SupervisorJob())
    private var pollJob: Job? = null
    private var receiverRegistered = false

    /** What is on screen right now; an unchanged refresh is skipped. */
    private data class Shown(val title: String, val text: String, val header: String, val holdToStop: Boolean)

    private var shown: Shown? = null

    /**
     * Re-renders when the kill switch or its hold-to-stop changes, so the Stop button follows it at
     * once instead of at the next poll (up to [idleInterval], none while the screen is off): a
     * plain stop left on the button would stop the VPN the user just asked to hold. Kept here, as
     * the preferences hold it weakly. Guarded by [lock].
     */
    private var holdWatch: android.content.SharedPreferences.OnSharedPreferenceChangeListener? = null

    /**
     * Whether the service notification is up: from [show] until [close]. A poll whose blocking
     * SystemInfo call was already in flight when the service stopped returns after [close]; with
     * this cleared, it is dropped instead of posting the notification again, which then stayed,
     * ongoing, after the VPN was stopped. Guarded by [lock], with [shown].
     */
    private var active = false
    private val lock = Any()

    private val modeLabel: String
        get() = service.getString(
            if (Settings.serviceMode == ServiceMode.VPN) R.string.mode_vpn else R.string.mode_proxy
        )

    private val notificationBuilder by lazy {
        NotificationCompat.Builder(service, notificationChannel)
            .setShowWhen(false)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setSmallIcon(R.drawable.ic_stat_logo)
            .setCategory(NotificationCompat.CATEGORY_SERVICE)
            .setContentIntent(
                PendingIntent.getActivity(
                    service,
                    0,
                    Intent(service, MainActivity::class.java).setFlags(Intent.FLAG_ACTIVITY_REORDER_TO_FRONT),
                    flags
                )
            )
            .setPriority(NotificationCompat.PRIORITY_LOW)
    }

    /**
     * The Stop button. It stops the VPN with a broadcast to the service, so nothing opens and the
     * user stays in the app they are in. Only with the kill switch's hold-to-stop does it open the
     * app instead, which says how to stop; that is an activity intent, since a broadcast started
     * from a notification may not open an activity on Android 12+. An activity in between for the
     * plain stop drew a window (a white flash) and left the user's app (hiddify-app#2886).
     */
    private fun stopAction(holdToStop: Boolean): NotificationCompat.Action {
        val intent = if (holdToStop) {
            PendingIntent.getActivity(service, 2, KillSwitch.openAppIntent(service), flags)
        } else {
            PendingIntent.getBroadcast(
                service, 1, Intent(Action.SERVICE_CLOSE).setPackage(service.packageName), flags
            )
        }
        return NotificationCompat.Action.Builder(0, service.getText(R.string.stop), intent).build()
    }

    /** Puts the service in the foreground with a static status line (starting / connected). */
    fun show(profileName: String, @StringRes contentTextId: Int) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Application.notification.createNotificationChannel(
                NotificationChannel(notificationChannel, "hiddify service", NotificationManager.IMPORTANCE_LOW)
            )
        }
        synchronized(lock) {
            active = true
            if (holdWatch == null) holdWatch = Settings.watchWidgetTap {
                synchronized(lock) { shown?.let { render(it.title, it.text, it.header) } }
            }
            render(profileName, service.getString(contentTextId), modeLabel, foreground = true)
        }
    }

    private fun render(profile: String, text: String, header: String, foreground: Boolean = false) {
        synchronized(lock) {
            if (!active) return
            // the kill switch can change while connected: the Stop button follows it
            val next = Shown(profile.ifBlank { "Hiddify" }, text, header, KillSwitch.holdToStop)
            if (!foreground && next == shown) return
            shown = next
            val built = notificationBuilder
                .setContentTitle(next.title)
                .setContentText(next.text)
                .setSubText(next.header)
                .clearActions()
                .addAction(stopAction(next.holdToStop))
                .build()
            if (foreground) service.startForeground(notificationId, built)
            else Application.notification.notify(notificationId, built)
        }
    }

    /** Whether the core's server, set up by the service, serves mTLS: the polling client's mode. */
    private var mutualTls = false

    suspend fun start(mutualTls: Boolean) {
        this.mutualTls = mutualTls
        if (!checkPermission()) return
        startPolling()
        withContext(Dispatchers.Main) { registerReceiver() }
    }

    private fun registerReceiver() {
        service.registerReceiver(this, IntentFilter().apply {
            addAction(Intent.ACTION_SCREEN_ON)
            addAction(Intent.ACTION_SCREEN_OFF)
        })
        receiverRegistered = true
    }

    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            Intent.ACTION_SCREEN_ON -> startPolling()
            Intent.ACTION_SCREEN_OFF -> stopPolling()
        }
    }

    fun close() {
        stopPolling()
        synchronized(lock) {
            active = false
            shown = null
            holdWatch?.let { Settings.unwatch(it) }
            holdWatch = null
            ServiceCompat.stopForeground(service, ServiceCompat.STOP_FOREGROUND_REMOVE)
            // and by its id, in case a refresh reposted it with notify()
            Application.notification.cancel(notificationId)
        }
        if (receiverRegistered) {
            service.unregisterReceiver(this)
            receiverRegistered = false
        }
    }

    private fun startPolling() {
        pollJob?.cancel()
        val showSpeed = Settings.dynamicNotification
        val interval = if (showSpeed) speedInterval else idleInterval
        pollJob = scope.launch {
            // Made inside the loop: with mTLS the client needs the core's server certificate, which
            // exists only once the core is set up, so building it early fails until then.
            var coreClient: CoreClient? = null
            var previous: SystemInfo? = null
            while (isActive) {
                try {
                    val client = coreClient
                        ?: GrpcClientProvider.grpcClient(mutualTls).create(CoreClient::class).also { coreClient = it }
                    val info = client.GetSystemInfo().executeBlocking(Empty())
                    if (!isActive) break // stopped while the call was in flight
                    update(previous, info, showSpeed)
                    previous = info
                } catch (e: CancellationException) {
                    throw e
                } catch (e: Exception) {
                    // The service reports Started before the core listens; keep trying.
                    Log.d("notification", "SystemInfo not available yet: ${e.message}")
                    previous = null
                    coreClient = null // built again, in case the core changed its certificate

                }
                delay(interval)
            }
        }
    }

    private fun stopPolling() {
        pollJob?.cancel()
        pollJob = null
    }

    private fun update(previous: SystemInfo?, info: SystemInfo, showSpeed: Boolean) {
        val outbound = OutboundText.shown(info.current_outbound, ::groupName)
            .ifBlank { service.getString(R.string.status_started) }
        val text = if (showSpeed && previous != null) {
            val up = Libbox.formatBytes(info.uplink_total - previous.uplink_total)
            val down = Libbox.formatBytes(info.downlink_total - previous.downlink_total)
            "$outbound  ·  ↑ $up/s  ↓ $down/s"
        } else {
            outbound
        }
        render(info.current_profile, text, modeLabel)
    }

    /** The core's own groups by the name the app gives them, in the app's language. */
    private fun groupName(tag: String): String? = when (tag) {
        OutboundText.LOWEST -> HomeWidget.label(service, "g_lowest", R.string.group_lowest)
        OutboundText.BALANCE -> HomeWidget.label(service, "g_balance", R.string.group_balance)
        else -> null
    }
}

/**
 * The core's current outbound (SystemInfo.current_outbound) as the notification shows it. The core
 * sends config tags: the choice of its `select` group, then `→` and the server that group chose
 * (hiddify-core v2/hcore/commands.go). Its own groups are named there by their tags, `lowest` and
 * `balance`; the notification shows them by the names the app sends (home_widget_sync.dart): lowest
 * as Fastest, balance as the auto select goal it runs (Gaming, Streaming, Most stable, ...).
 */
internal object OutboundText {
    // the tags hiddify-core gives its own groups (v2/config/builder.go)
    const val LOWEST = "lowest"
    const val BALANCE = "balance"
    private const val SEPARATOR = "→"

    fun shown(current: String, groupName: (String) -> String?): String {
        val group = current.substringBefore(SEPARATOR)
        val name = groupName(group) ?: return current
        return name + current.substring(group.length)
    }
}
