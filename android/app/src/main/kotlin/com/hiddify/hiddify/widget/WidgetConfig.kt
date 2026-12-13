package com.hiddify.hiddify.widget

import android.content.Context
import com.hiddify.hiddify.R
import org.json.JSONArray
import org.json.JSONObject

/**
 * A button a widget can have in its row. [key] is what WidgetConfig stores; a setting's key is
 * also the one the app takes in `hiddify://widget/toggle/<key>/<on|off>` (lib/features/home_widget/
 * home_widget_actions.dart, QuickToggle) and the one its state has in the snapshot's `toggles`.
 */
internal enum class WidgetAction(val key: String, val icon: Int, val label: Int, val toggle: Boolean) {
    Connect("connect", R.drawable.widget_act_power, R.string.widget_a_connect, false),
    // the profile picker and the subscription's update are on the profile card, as in the app;
    // a stored "profile" or "update" button is left out (WidgetConfig.parse)
    Extra("extra", R.drawable.widget_chain_shield, R.string.widget_a_extra, true),
    Unblocker("unblocker", R.drawable.widget_chain_door, R.string.widget_a_unblocker, true),
    Ipv6("ipv6", 0, R.string.widget_a_ipv6, true),
    Apps("apps", R.drawable.widget_act_apps, R.string.widget_a_apps, true),
    Lan("lan", R.drawable.widget_act_lan, R.string.widget_a_lan, true),
    KillSwitch("killswitch", R.drawable.widget_act_killswitch, R.string.widget_a_killswitch, true),
    Mode("mode", R.drawable.widget_act_mode, R.string.widget_a_mode, true);

    companion object {
        fun of(key: String) = values().firstOrNull { it.key == key }
    }
}

/**
 * What the user chose for one widget on its settings screen ([WidgetConfigActivity]): a fixed
 * [size] for launchers that cannot resize widgets (null: the launcher's size picks the layout),
 * and the buttons under it, in order. A widget never configured is the plain widget it always was.
 */
internal data class WidgetConfig(val size: WidgetSize?, val actions: List<WidgetAction>) {
    fun toJson(): String = JSONObject()
        .put("size", size?.name ?: "")
        .put("actions", JSONArray(actions.map { it.key }))
        .toString()

    companion object {
        val DEFAULT = WidgetConfig(null, emptyList())

        private const val PREFS = "hiddify_widget"
        private fun key(id: Int) = "config_$id"

        fun load(context: Context, id: Int): WidgetConfig =
            parse(context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).getString(key(id), null))

        /** A stored config; anything unreadable, or a button this build no longer has, is left out. */
        fun parse(raw: String?): WidgetConfig {
            if (raw == null) return DEFAULT
            return runCatching {
                val json = JSONObject(raw)
                val size = json.optString("size").let { name -> WidgetSize.values().firstOrNull { it.name == name } }
                val list = json.optJSONArray("actions") ?: JSONArray()
                val actions = (0 until list.length()).mapNotNull { WidgetAction.of(list.optString(it)) }.distinct()
                WidgetConfig(size, actions)
            }.getOrDefault(DEFAULT)
        }

        fun save(context: Context, id: Int, config: WidgetConfig) {
            context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit().putString(key(id), config.toJson()).apply()
        }

        /** Forgets the widgets the user removed from the home screen. */
        fun delete(context: Context, ids: IntArray) {
            val edit = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit()
            for (id in ids) edit.remove(key(id))
            edit.apply()
        }

        /**
         * Widgets restored from a backup get new ids: each keeps its config under the new one
         * ([oldIds] and [newIds] pair up by position).
         */
        fun restored(context: Context, oldIds: IntArray, newIds: IntArray) {
            val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            val configs = oldIds.map { prefs.getString(key(it), null) }
            val edit = prefs.edit()
            for (id in oldIds) edit.remove(key(id))
            for ((i, id) in newIds.withIndex()) configs.getOrNull(i)?.let { edit.putString(key(id), it) }
            edit.apply()
        }
    }
}
