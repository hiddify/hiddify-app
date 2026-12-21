package com.hiddify.hiddify.widget

import android.app.Activity
import android.content.Context
import android.graphics.Color
import android.util.TypedValue
import android.view.LayoutInflater
import android.view.View
import android.widget.LinearLayout
import android.widget.ProgressBar
import android.widget.ScrollView
import android.widget.TextView
import com.hiddify.hiddify.R

/**
 * The frame of the widget's pickers, as the app's sheets: the card of WidgetDialogTheme, its
 * [title], and a scrolling column for the rows, which it returns.
 */
internal fun Activity.widgetDialog(state: WidgetState, title: String): LinearLayout {
    val (frame, column) = widgetDialogView(this, state, title)
    setContentView(frame)
    return column
}

/** The views of [widgetDialog]: the frame, and the column in it for the rows. */
internal fun widgetDialogView(context: Context, state: WidgetState, title: String): Pair<View, LinearLayout> {
    val pad = context.dp(20)
    val column = LinearLayout(context).apply {
        orientation = LinearLayout.VERTICAL
        setPadding(context.dp(16), 0, context.dp(16), context.dp(16))
    }
    val frame = LinearLayout(context).apply {
        orientation = LinearLayout.VERTICAL
        if (state.rtl) layoutDirection = View.LAYOUT_DIRECTION_RTL
        addView(TextView(context, null, 0, R.style.WidgetText_Title).apply {
            text = title
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 18f)
            if (state.fa) typeface = androidx.core.content.res.ResourcesCompat.getFont(context, R.font.shabnam)
            setPadding(pad, pad, pad, context.dp(14))
        }, LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT))
        addView(ScrollView(context).apply { addView(column) })
    }
    return frame to column
}

/**
 * A profile as the app's profile card (widget_profile_item.xml, as in the widget's own list): the
 * active one outlined, as in the app.
 */
internal fun Context.profileCard(state: WidgetState, p: WidgetProfile, active: Boolean): View {
    val view = LayoutInflater.from(this).inflate(if (state.fa) R.layout.widget_profile_item_fa else R.layout.widget_profile_item, null)
    val card = view.findViewById<View>(R.id.widget_item)
    if (active) card.setBackgroundResource(R.drawable.widget_profile_card)
    view.findViewById<TextView>(R.id.widget_item_name).text = p.name
    if (p.usageText != null) {
        view.findViewById<View>(R.id.widget_item_sub).visibility = View.VISIBLE
        val bar = view.findViewById<ProgressBar>(if (p.subWarn) R.id.widget_item_usage_warn else R.id.widget_item_usage)
        view.findViewById<View>(R.id.widget_item_usage).visibility = View.GONE
        // unlimited too, empty, as in the app: it parts the name from the use
        bar.visibility = View.VISIBLE
        bar.progress = p.progress
        view.findViewById<TextView>(R.id.widget_item_usage_text).text = p.usageText
        view.findViewById<TextView>(R.id.widget_item_remain_text).apply {
            text = p.remainText ?: ""
            if (p.subWarn) setTextColor(Color.parseColor("#E5484D"))
        }
    }
    return view
}

private fun Context.dp(value: Int) =
    TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, value.toFloat(), resources.displayMetrics).toInt()
