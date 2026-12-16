package com.hiddify.hiddify

import android.app.Application
import android.app.NotificationManager
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.content.IntentFilter
import android.net.ConnectivityManager
import android.os.PowerManager
import androidx.core.content.getSystemService
import com.hiddify.hiddify.bg.AppChangeReceiver
import com.hiddify.hiddify.widget.HomeWidget
import go.Seq

class Application : Application() {

    override fun attachBaseContext(base: Context?) {
        super.attachBaseContext(base)
        application = this
    }

    override fun onCreate() {
        super.onCreate()
        initialize(this)
    }

    companion object {
        lateinit var application: android.app.Application
            private set
        private var initialized = false

        /**
         * Sets up what every component needs. [onCreate] does it, but Android does not always use this
         * class: for an Auto Backup or a restore it runs the process with the plain
         * android.app.Application, and an activity or service started in that process found
         * [application] unset. So each component calls this first, with any of its contexts.
         */
        @Synchronized
        fun initialize(context: Context) {
            if (initialized) return
            val app = context.applicationContext as android.app.Application
            application = app
            AppCrashRecorder.install(app)
            Seq.setContext(app)
            app.registerReceiver(AppChangeReceiver(), IntentFilter().apply {
                addAction(Intent.ACTION_PACKAGE_ADDED)
                addDataScheme("package")
            })
            // a widget's connect button is built for these settings: rebuild it when they change
            widgetTapWatch = Settings.watchWidgetTap { HomeWidget.refresh(app) }
            HomeWidget.onProcessStart(app)
            initialized = true
        }

        private var widgetTapWatch: SharedPreferences.OnSharedPreferenceChangeListener? = null
        val notification by lazy { application.getSystemService<NotificationManager>()!! }
        val connectivity by lazy { application.getSystemService<ConnectivityManager>()!! }
        val packageManager by lazy { application.packageManager }
        val powerManager by lazy { application.getSystemService<PowerManager>()!! }
        val notificationManager by lazy { application.getSystemService<NotificationManager>()!! }


    }

}