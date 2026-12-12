package com.hiddify.hiddify.widget

import android.app.Activity
import android.os.Bundle
import android.util.TypedValue
import android.view.View
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView
import com.hiddify.hiddify.R

/**
 * The widget's profile picker: the profiles the app last sent, as a small list over the home
 * screen. A pick opens the app with `hiddify://widget/profile/<id>`, which makes it the active
 * profile; a running connection follows it, as when it is picked in the app.
 */
class WidgetProfileActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val state = HomeWidget.load(this)
        val pad = TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, 16f, resources.displayMetrics).toInt()
        val column = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(pad, pad, pad, pad)
            if (state.rtl) layoutDirection = View.LAYOUT_DIRECTION_RTL
        }
        title = state.label(this, "a_profile", R.string.widget_a_profile)
        if (state.profiles.isEmpty()) {
            column.addView(TextView(this).apply { text = state.label(this@WidgetProfileActivity, "c_noProfiles", R.string.widget_c_no_profiles) })
        }
        for ((id, name) in state.profiles) {
            column.addView(TextView(this).apply {
                text = if (id == state.profileId) "✓  $name" else name
                setTextSize(TypedValue.COMPLEX_UNIT_SP, 16f)
                setPadding(pad, pad, pad, pad)
                isClickable = true
                val ripple = TypedValue()
                if (theme.resolveAttribute(android.R.attr.selectableItemBackground, ripple, true)) setBackgroundResource(ripple.resourceId)
                setOnClickListener {
                    if (id != state.profileId) startActivity(HomeWidget.linkIntent(this@WidgetProfileActivity, "profile/${android.net.Uri.encode(id)}"))
                    finish()
                }
            })
        }
        setContentView(ScrollView(this).apply { addView(column) })
    }
}
