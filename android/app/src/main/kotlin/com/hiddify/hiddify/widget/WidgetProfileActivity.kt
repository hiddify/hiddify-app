package com.hiddify.hiddify.widget

import android.app.Activity
import android.os.Bundle
import android.widget.TextView
import com.hiddify.hiddify.R

/**
 * The widget's profile picker: the profiles the app last sent, as a small list over the home
 * screen. A pick sends `hiddify://widget/profile/<id>` to the app's Dart code without opening the
 * app (home_widget_background.dart), which makes it the active profile; a running connection
 * follows it, as when it is picked in the app.
 */
class WidgetProfileActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val state = HomeWidget.load(this)
        val column = widgetDialog(state, state.label(this, "a_profile", R.string.widget_a_profile))
        if (state.profiles.isEmpty()) {
            column.addView(TextView(this, null, 0, R.style.WidgetText_Secondary).apply {
                text = state.label(this@WidgetProfileActivity, "c_noProfiles", R.string.widget_c_no_profiles)
            })
        }
        for (p in state.profiles) {
            column.addView(profileCard(state, p, active = p.id == state.profileId).apply {
                findViewById<android.view.View>(R.id.widget_item).setOnClickListener {
                    // the app stays closed (HomeWidget.background)
                    if (p.id != state.profileId) HomeWidget.background(this@WidgetProfileActivity, "profile/${android.net.Uri.encode(p.id)}").send()
                    finish()
                }
            })
        }
    }
}
