package com.hiddify.hiddify.bg

import android.content.Context
import android.content.Intent
import android.net.Uri
import com.hiddify.hiddify.MainActivity
import com.hiddify.hiddify.Settings

/**
 * The kill switch (Settings.killSwitch): with it on, the VPN stops only from the app, by holding
 * its connect button. The quick settings tile, the notification's Stop and the home screen widget
 * open the app instead, which says how to stop (lib/features/home_widget/home_widget_links.dart).
 */
object KillSwitch {
    val on: Boolean get() = Settings.killSwitch

    fun openAppIntent(context: Context): Intent =
        Intent(Intent.ACTION_VIEW, Uri.parse("hiddify://widget/killswitch"), context, MainActivity::class.java)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
}
