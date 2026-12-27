package com.hiddify.hiddify.bg

import android.app.AppOpsManager
import android.content.Context
import android.os.Process

/**
 * Whether the user has let this app make a VPN, asked without side effects.
 *
 * VpnService.prepare() is no such question: for an app that has the permission it makes that app the
 * active VPN at once, and Android ends the VPN that is running, another app's too. It belongs right
 * before a start; what only draws (the home screen widget) asks here.
 */
internal object VpnPermission {
    /** The app op Android sets when the user agrees to prepare()'s dialog; a hidden name of AppOpsManager. */
    private const val ACTIVATE_VPN = "android:activate_vpn"

    /** False also when Android does not tell: the tap then opens the app, which asks prepare() itself. */
    @Suppress("DEPRECATION")
    fun given(context: Context): Boolean = try {
        val appOps = context.getSystemService(Context.APP_OPS_SERVICE) as AppOpsManager
        appOps.checkOpNoThrow(ACTIVATE_VPN, Process.myUid(), context.packageName) == AppOpsManager.MODE_ALLOWED
    } catch (_: IllegalArgumentException) {
        false
    } catch (_: SecurityException) {
        false
    }
}
