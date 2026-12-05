package com.hiddify.hiddify

import android.app.Activity
import android.content.Intent
import android.content.pm.ShortcutManager
import android.net.Uri
import android.net.VpnService
import android.os.Build
import android.os.Bundle
import androidx.core.content.getSystemService
import androidx.core.content.pm.ShortcutInfoCompat
import androidx.core.content.pm.ShortcutManagerCompat
import androidx.core.graphics.drawable.IconCompat
import com.hiddify.hiddify.bg.BoxService
import com.hiddify.hiddify.bg.KillSwitch
import com.hiddify.hiddify.bg.ServiceConnection
import com.hiddify.hiddify.constant.ServiceMode
import com.hiddify.hiddify.constant.Status
import com.hiddify.hiddify.widget.HomeWidget

class ShortcutActivity : Activity(), ServiceConnection.Callback {

    private val connection = ServiceConnection(this, this, false)

    override fun onCreate(savedInstanceState: Bundle?) {
        Application.initialize(this)
        super.onCreate(savedInstanceState)
        if (intent.action == ACTION_STOP) {
            // the notification's Stop
            if (KillSwitch.holdToStop) startActivity(KillSwitch.openAppIntent(this)) else BoxService.stop()
            finish()
            return
        }
        if (intent.action == Intent.ACTION_CREATE_SHORTCUT) {
            setResult(
                RESULT_OK, ShortcutManagerCompat.createShortcutResultIntent(
                    this,
                    ShortcutInfoCompat.Builder(this, "toggle")
                        .setIntent(
                            Intent(
                                this,
                                ShortcutActivity::class.java
                            ).setAction(Intent.ACTION_MAIN)
                        )
                        .setIcon(
                            IconCompat.createWithResource(
                                this,
                                R.mipmap.ic_launcher
                            )
                        )
                        .setShortLabel(getString(R.string.quick_toggle))
                        .build()
                )
            )
            // No moveTaskToBack here: the launcher starts this activity for result into its own
            // task (Launcher3's ProxyActivityStarter), and moving that task back destroys the
            // activity waiting for the shortcut before the result reaches it.
            finish()
            return
        }
        connection.connect()
        if (Build.VERSION.SDK_INT >= 25) {
            getSystemService<ShortcutManager>()?.reportShortcutUsed("toggle")
        }
        moveTaskToBack(true)
    }

    override fun onServiceStatusChanged(status: Status) {
        when (status) {
            // with the kill switch on, the shortcut and the widget open the app, where holding the button stops
            Status.Started -> if (KillSwitch.holdToStop) startActivity(KillSwitch.openAppIntent(this)) else BoxService.stop()
            Status.Stopped -> {
                if (intent.action == HomeWidget.ACTION_TOGGLE && needsApp()) {
                    // the app asks for what is missing, then connects
                    startActivity(
                        Intent(Intent.ACTION_VIEW, Uri.parse("hiddify://widget/connect"), this, MainActivity::class.java)
                            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    )
                } else {
                    // No app UI starts the core over gRPC here, so the service must start it itself.
                    BoxService.start(startCore = true)
                }
            }
            else -> {}
        }
        finish()
    }

    /** A start from the widget the app must make: no profile yet, or no VPN permission yet. */
    private fun needsApp(): Boolean =
        Settings.activeConfigPath.isEmpty() ||
            (Settings.serviceMode == ServiceMode.VPN && VpnService.prepare(this) != null)

    override fun onDestroy() {
        connection.disconnect()
        super.onDestroy()
    }

    companion object {
        /** The notification's Stop: stops the VPN, or opens the app with the kill switch on. */
        const val ACTION_STOP = "com.hiddify.app.NOTIFICATION_STOP"
    }
}
