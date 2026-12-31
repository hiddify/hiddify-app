package com.hiddify.hiddify.utils

import android.app.ActivityManager
import android.content.Context
import com.hiddify.hiddify.Application

/**
 * The device's memory, passed to the core when it is set up (both the app's core and the VPN
 * service's, which share the process).
 *
 * One core serves phones and low-RAM TVs. The core is given what it may use on this device, so the
 * "Memory limit" setting has a limit to hold the Go runtime to, and on a device short of memory it
 * relays in its low-memory way.
 */
object DeviceMemory {
    /** Below this a device is short of memory: 2 GB boxes report a little less than 2 GiB. */
    private const val LOW_MEMORY_TOTAL = 2560L shl 20

    private val activityManager: ActivityManager?
        get() = Application.application.getSystemService(Context.ACTIVITY_SERVICE) as? ActivityManager

    /** Three quarters of it, the Go runtime's limit, is 192 MB: at 190 MB large phones lagged (#2521). */
    private const val MIN_BUDGET = 256L shl 20

    /** The core holds about 20 MB when quiet: more than this helps no device. */
    private const val MAX_BUDGET = 640L shl 20

    /**
     * What the core may use on a device with [totalMem] bytes of RAM: an eighth of it, between
     * [MIN_BUDGET] and [MAX_BUDGET]; 0 if unknown.
     *
     * The core holds the Go runtime to three quarters of it: about 270 MB on a 3 GB phone, 350 MB
     * with 4 GB, 480 MB from 6 GB on. Near it the runtime collects garbage and returns memory
     * instead of growing on, which makes the app a smaller target when Android runs short (#3214).
     * It does not bound live data, nor what is outside Go. A quarter of the RAM was too wide to help.
     *
     * Not the per-app heap class (memoryClass): that bounds the Java heap, not native memory, and
     * the core is native.
     */
    internal fun budget(totalMem: Long): Long =
        if (totalMem <= 0) 0 else (totalMem / 8).coerceIn(MIN_BUDGET, MAX_BUDGET)

    /** What the core may use here, in bytes; 0 if unknown. */
    val limit: Long
        get() {
            val manager = activityManager ?: return 0
            val info = ActivityManager.MemoryInfo().also(manager::getMemoryInfo)
            return budget(info.totalMem)
        }

    val isLow: Boolean
        get() {
            val manager = activityManager ?: return false
            if (manager.isLowRamDevice) return true
            val info = ActivityManager.MemoryInfo().also(manager::getMemoryInfo)
            return info.totalMem in 1 until LOW_MEMORY_TOTAL
        }
}
