package com.hiddify.hiddify.bg

import android.app.Service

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
     * Whether a start is Android's restart of a service the user had already stopped: the
     * process ended during the stop, before the service went away. That start runs nothing.
     */
    fun isUnwantedRestart(systemRestart: Boolean, startedByUser: Boolean): Boolean =
        systemRestart && !startedByUser
}
