package com.hiddify.hiddify.bg

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.util.Log
import com.hiddify.hiddify.Application
import com.hiddify.hiddify.Settings
import com.hiddify.hiddify.constant.ServiceMode

/**
 * Brings the VPN back after a reboot or an update of the app, when it was on as the device went
 * down (Settings.startedByUser: every stop and every failure clears it). Both broadcasts let an app
 * start a foreground service from the background, also on Android 15, whose limits at boot are for
 * other service types than specialUse.
 */
class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != Intent.ACTION_BOOT_COMPLETED && intent.action != Intent.ACTION_MY_PACKAGE_REPLACED) return
        Application.initialize(context)
        if (!Settings.startedByUser) return
        // Nobody is there to answer the permission dialog. Asked without prepare(), which would end
        // the VPN of another app that is up by now.
        if (Settings.serviceMode == ServiceMode.VPN && !VpnPermission.given(context)) {
            Log.w("A/BootReceiver", "no VPN permission: not starting")
            return
        }
        BoxService.start(startCore = true)
    }
}
