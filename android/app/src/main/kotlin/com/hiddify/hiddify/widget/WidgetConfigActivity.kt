package com.hiddify.hiddify.widget

import android.app.Activity
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Intent
import android.os.Bundle
import android.util.TypedValue
import android.view.Gravity
import android.view.View
import android.view.ViewGroup
import android.widget.Button
import android.widget.CheckBox
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView
import com.hiddify.hiddify.R

/**
 * A widget's settings, shown when it is added and again from the launcher's "reconfigure"
 * (widgetFeatures="reconfigurable"): the buttons in a row under it. Each widget keeps its own
 * ([WidgetConfig]). It speaks the app's language, from the app's last snapshot.
 */
class WidgetConfigActivity : Activity() {
    private var widgetId = AppWidgetManager.INVALID_APPWIDGET_ID

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        widgetId = intent?.extras?.getInt(AppWidgetManager.EXTRA_APPWIDGET_ID, AppWidgetManager.INVALID_APPWIDGET_ID)
            ?: AppWidgetManager.INVALID_APPWIDGET_ID
        // backing out leaves no widget on the home screen, as Android expects of a first setup;
        // with its id, so the launcher can drop the widget it had set aside
        setResult(RESULT_CANCELED, Intent().putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, widgetId))
        // the activity is open to the launcher, so to any app: it sets up only this app's widgets
        val manager = AppWidgetManager.getInstance(this)
        val provider = runCatching { manager.getAppWidgetInfo(widgetId)?.provider }.getOrNull()
        if (widgetId == AppWidgetManager.INVALID_APPWIDGET_ID || WidgetSize.values().none { provider == ComponentName(this, it.provider) }) {
            finish()
            return
        }
        setContentView(buildContent(WidgetConfig.load(this, widgetId), HomeWidget.load(this)))
    }

    private fun dp(value: Int) = TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, value.toFloat(), resources.displayMetrics).toInt()

    private fun buildContent(config: WidgetConfig, state: WidgetState): View {
        val pad = dp(20)
        val column = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(pad, pad, pad, pad)
            if (state.rtl) layoutDirection = View.LAYOUT_DIRECTION_RTL
        }

        fun heading(text: String, top: Int) = TextView(this).apply {
            this.text = text
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 16f)
            setPadding(0, dp(top), 0, dp(4))
            setTypeface(typeface, android.graphics.Typeface.BOLD)
        }.also(column::addView)

        fun hint(text: String) = TextView(this).apply {
            this.text = text
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 13f)
            alpha = 0.7f
        }.also(column::addView)

        // the dialog theme shows the title in its own bar, as on the profile picker
        title = state.label(this, "c_title", R.string.widget_c_title)

        // the buttons, in the order the row shows them
        heading(state.label(this, "c_buttons", R.string.widget_c_buttons), 0)
        hint(state.label(this, "c_buttonsHint", R.string.widget_c_buttons_hint))
        val boxes = WidgetAction.values().filter { state.offers(it) }.map { action ->
            action to CheckBox(this).apply {
                text = state.label(this@WidgetConfigActivity, "a_${action.key}", action.label)
                isChecked = action in config.actions
                minHeight = dp(44)
                // by its first letter, a Latin name (IPv6) went to the far side of a right-to-left list
                if (state.rtl) textDirection = View.TEXT_DIRECTION_RTL
            }.also(column::addView)
        }

        Button(this).apply {
            text = state.label(this@WidgetConfigActivity, "c_save", R.string.widget_c_save)
            layoutParams = LinearLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT).apply {
                topMargin = dp(20)
                gravity = Gravity.END
            }
            setOnClickListener {
                save(WidgetConfig(boxes.filter { it.second.isChecked }.map { it.first }))
            }
        }.also(column::addView)

        return ScrollView(this).apply { addView(column) }
    }

    private fun save(config: WidgetConfig) {
        WidgetConfig.save(this, widgetId, config)
        HomeWidget.update(this, AppWidgetManager.getInstance(this), intArrayOf(widgetId))
        setResult(RESULT_OK, Intent().putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, widgetId))
        finish()
    }
}
