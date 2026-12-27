package com.hiddify.hiddify.bg

import android.content.Context
import android.content.Intent
import android.net.Uri
import android.net.VpnService
import com.hiddify.hiddify.MainActivity
import com.hiddify.hiddify.Settings

/**
 * The kill switch (Settings.killSwitch): with it on, the VPN stops only from the app, by holding
 * its connect button, or by tapping the home screen widget's twice (HomeWidget.armStop). The quick
 * settings tile and the notification's Stop open the app instead, which says how to stop
 * (lib/features/home_widget/home_widget_links.dart).
 *
 * While the core starts, and after it stops by itself (a crash, a failed start or reload), the
 * service keeps a TUN that takes every app's traffic and drops it ([block]), so nothing goes out
 * around the tunnel until the core is up again or the user stops (hiddify-app#2486). The notification
 * says so, and its Stop ends the block with one tap: there is no connection to hold a button for.
 */
object KillSwitch {
    val on: Boolean get() = Settings.killSwitch

    /** The tile and the notification open the app instead of stopping; the widget takes two taps. */
    val holdToStop: Boolean get() = Settings.killSwitch && Settings.killSwitchHold

    fun openAppIntent(context: Context): Intent =
        Intent(Intent.ACTION_VIEW, Uri.parse("hiddify://widget/killswitch"), context, MainActivity::class.java)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)

    /** The local networks [block] lets through when the user allows the LAN. */
    private val lan4 = listOf(
        "10.0.0.0/8", "172.16.0.0/12", "192.168.0.0/16", "169.254.0.0/16", "224.0.0.0/4", "255.255.255.255/32",
    )

    /**
     * The TUN of a blocked device: every route into it, and nothing reads it, so whatever goes in
     * is dropped; DNS too, to an address inside it. The app itself stays out, as it does of the
     * running VPN (its core's sockets are protected anyway). With [allowLan], the local networks
     * stay outside: IPv4 by routing all but them, IPv6 by routing the global unicast range alone.
     */
    fun block(service: VpnService, allowLan: Boolean): android.os.ParcelFileDescriptor? {
        val builder = service.Builder()
            .setSession("hiddify kill switch")
            .setMtu(1500)
            .addAddress("172.19.0.1", 30)
            .addAddress("fdfe:dcba:9876::1", 126)
            .addDnsServer("172.19.0.2")
        for ((address, prefix) in ipv4Routes(if (allowLan) lan4 else emptyList())) builder.addRoute(address, prefix)
        if (allowLan) builder.addRoute("2000::", 3) else builder.addRoute("::", 0)
        try {
            builder.addDisallowedApplication(service.packageName)
        } catch (_: Exception) {
        }
        return builder.establish()
    }

    /** The IPv4 space without [excluded], as the fewest prefixes. */
    internal fun ipv4Routes(excluded: List<String>): List<Pair<String, Int>> {
        val ranges = excluded.map { cidr ->
            val (ip, bits) = cidr.split("/")
            val start = ip.split(".").fold(0L) { acc, part -> acc * 256 + part.toLong() }
            start to bits.toInt()
        }
        val out = mutableListOf<Pair<String, Int>>()
        fun overlaps(start: Long, prefix: Int, other: Pair<Long, Int>): Boolean {
            val size = 1L shl (32 - prefix)
            val otherSize = 1L shl (32 - other.second)
            return start < other.first + otherSize && other.first < start + size
        }
        fun inside(start: Long, prefix: Int, other: Pair<Long, Int>): Boolean =
            prefix >= other.second && (start shr (32 - other.second)) == (other.first shr (32 - other.second))
        fun walk(start: Long, prefix: Int) {
            if (ranges.any { inside(start, prefix, it) }) return
            if (ranges.none { overlaps(start, prefix, it) }) {
                out += listOf(24, 16, 8, 0).joinToString(".") { ((start shr it) and 255).toString() } to prefix
                return
            }
            walk(start, prefix + 1)
            walk(start + (1L shl (31 - prefix)), prefix + 1)
        }
        walk(0, 0)
        return out
    }
}
