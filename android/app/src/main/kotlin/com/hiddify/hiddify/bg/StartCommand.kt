package com.hiddify.hiddify.bg

import android.app.Service
import com.hiddify.hiddify.constant.Status

/**
 * What the VPN or proxy service answers to onStartCommand.
 *
 * Android can end the process while the service runs: low memory, or the device's own memory
 * cleaner (common on TVs). The service was not sticky, so it stayed gone, and the VPN with it,
 * unless always-on was set, which Android TV cannot set (hiddify-app#2937). A sticky service is
 * started again by Android, with no intent, and BoxService starts the core itself on that
 * start (the core reuses the last start request).
 */
internal object StartCommand {
    /** The answer while the service runs, or is starting: Android starts it again if it ends it. */
    const val RUNNING = Service.START_STICKY

    /** The answer when the service does not run on: nothing to start again. */
    const val NOT_RUNNING = Service.START_NOT_STICKY

    /**
     * The answer to a start the service acts on, by the [status] it found. The service runs after
     * each of them, also after one that came while a stop was closing the core ([Status.Stopping]):
     * that start runs once the stop ends, and Android keeps only the last answer, so a non-sticky
     * one there left the reconnected VPN without a restart when Android ended the process.
     */
    fun forStart(status: Status): Int = when (status) {
        Status.Stopped, Status.Starting, Status.Started, Status.Stopping -> RUNNING
    }

    /**
     * Whether a start is Android's restart of a service the user had already stopped: the
     * process ended during the stop, before the service went away. That start runs nothing.
     */
    fun isUnwantedRestart(systemRestart: Boolean, startedByUser: Boolean): Boolean =
        systemRestart && !startedByUser

    /**
     * Whether a start is Android's restart of a service that was blocking all traffic for the
     * kill switch when the process ended: the core had gone down and the user had not stopped.
     * The block must come back, or apps reach the internet around the VPN. Checked before
     * [isUnwantedRestart], which would stop the service.
     */
    fun restoresBlock(systemRestart: Boolean, startedByUser: Boolean, blocked: Boolean, killSwitch: Boolean): Boolean =
        systemRestart && !startedByUser && blocked && killSwitch
}
