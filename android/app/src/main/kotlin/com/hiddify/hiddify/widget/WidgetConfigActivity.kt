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
import android.widget.RadioButton
import android.widget.RadioGroup
import android.widget.ScrollView
import android.widget.TextView
import com.hiddify.hiddify.R

/**
 * A widget's settings, shown when it is added and again from the launcher's "reconfigure"
 * (widgetFeatures="reconfigurable"): a fixed size, for launchers that cannot resize widgets
 * (hiddify-app#2805), and the buttons in a row under it. Each widget keeps its own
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
        if (widgetId == AppWidgetManager.INVALID_APPWIDGET_ID || provider != ComponentName(this, HiddifyWidgetProvider::class.java)) {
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

        // the size: auto, or one of the layouts
        heading(state.label(this, "c_size", R.string.widget_c_size), 0)
        hint(state.label(this, "c_sizeHint", R.string.widget_c_size_hint))
        val sizes = listOf<Pair<WidgetSize?, Pair<String, Int>>>(
            null to ("c_auto" to R.string.widget_c_auto),
            WidgetSize.Tiny to ("c_tiny" to R.string.widget_c_tiny),
            WidgetSize.Small to ("c_small" to R.string.widget_c_small),
            WidgetSize.Medium to ("c_medium" to R.string.widget_c_medium),
            WidgetSize.Large to ("c_large" to R.string.widget_c_large),
            WidgetSize.LargeTall to ("c_largeTall" to R.string.widget_c_large_tall),
        )
        val group = RadioGroup(this)
        val sizeOfButton = HashMap<Int, WidgetSize?>()
        for ((size, label) in sizes) {
            val button = RadioButton(this).apply {
                id = View.generateViewId()
                text = state.label(this@WidgetConfigActivity, label.first, label.second)
                minHeight = dp(44)
            }
            sizeOfButton[button.id] = size
            group.addView(button)
            if (size == config.size) group.check(button.id)
        }
        column.addView(group)

        // the buttons, in the order the row shows them
        heading(state.label(this, "c_buttons", R.string.widget_c_buttons), 20)
        hint(state.label(this, "c_buttonsHint", R.string.widget_c_buttons_hint))
        val boxes = WidgetAction.values().filter { it != WidgetAction.Connect && state.offers(it) }.map { action ->
            action to CheckBox(this).apply {
                text = state.label(this@WidgetConfigActivity, "a_${action.key}", action.label)
                isChecked = action in config.actions
                minHeight = dp(44)
            }.also(column::addView)
        }

        Button(this).apply {
            text = state.label(this@WidgetConfigActivity, "c_save", R.string.widget_c_save)
            layoutParams = LinearLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT).apply {
                topMargin = dp(20)
                gravity = Gravity.END
            }
            setOnClickListener {
                val chosen = WidgetConfig(
                    sizeOfButton[group.checkedRadioButtonId],
                    boxes.filter { it.second.isChecked }.map { it.first },
                )
                save(chosen)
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
