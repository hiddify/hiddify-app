package com.hiddify.hiddify

import android.app.Activity
import android.content.Intent
import android.content.pm.ShortcutManager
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

/**
 * Runs one VPN action from outside the app: the static shortcuts (res/xml/shortcuts.xml, which
 * launchers, Samsung Modes & Routines, Tasker and the like list as app actions). No UI is shown:
 * the activity is translucent, does the work and leaves.
 */
class ShortcutActivity : Activity(), ServiceConnection.Callback {

    private val connection = ServiceConnection(this, this, false)

    override fun onCreate(savedInstanceState: Bundle?) {
        Application.initialize(this)
        super.onCreate(savedInstanceState)
        if (intent.action == Intent.ACTION_CREATE_SHORTCUT) {
            shortcutResult()
            return
        }
        // Any app may start this exported activity, and Android does not say which one did: a user
        // who does not want that turns it off, and all it does then is open the app.
        if (!Settings.externalControl) {
            startActivity(Intent(this, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
            finish()
            return
        }
        when (intent.action) {
            ACTION_CONNECT -> {
                reportUsed("connect")
                startOrOpenApp()
                finish()
                return
            }
            ACTION_DISCONNECT -> {
                reportUsed("disconnect")
                stopOrOpenApp()
                finish()
                return
            }
        }
        // anything else, ACTION_MAIN included: the one shortcut that flips the state
        connection.connect()
        reportUsed("toggle")
        moveTaskToBack(true)
    }

    /** The answer to the launcher's "add a shortcut" request, from the widget's picker. */
    private fun shortcutResult() {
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
    }

    override fun onServiceStatusChanged(status: Status) {
        when (status) {
            // with the kill switch on, the shortcut opens the app, where holding the button stops
            Status.Started -> stopOrOpenApp()
            Status.Stopped -> startOrOpenApp()
            else -> {}
        }
        finish()
    }

    override fun onDestroy() {
        connection.disconnect()
        super.onDestroy()
    }

    /** Starts the VPN, or opens the app, which asks for the VPN permission and then connects. */
    private fun startOrOpenApp() {
        if (Settings.serviceMode == ServiceMode.VPN && VpnService.prepare(this) != null) {
            startActivity(HomeWidget.linkIntent(this, "connect"))
        } else {
            // no app UI is up to start the core over gRPC: the service starts it itself
            BoxService.start(startCore = true)
        }
    }

    /** Stops the VPN, or opens the app when the kill switch asks for a hold to stop. */
    private fun stopOrOpenApp() {
        if (KillSwitch.holdToStop) startActivity(KillSwitch.openAppIntent(this)) else BoxService.stop()
    }

    private fun reportUsed(id: String) {
        if (Build.VERSION.SDK_INT >= 25) getSystemService<ShortcutManager>()?.reportShortcutUsed(id)
    }

    companion object {
        /** The static shortcuts of res/xml/shortcuts.xml. */
        const val ACTION_CONNECT = "com.hiddify.app.CONNECT"
        const val ACTION_DISCONNECT = "com.hiddify.app.DISCONNECT"
    }
}
