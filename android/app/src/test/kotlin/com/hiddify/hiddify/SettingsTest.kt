package com.hiddify.hiddify

import android.content.SharedPreferences
import com.hiddify.hiddify.bg.StartCommand
import com.hiddify.hiddify.constant.SettingsKey
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

/** A phone's memory cleaner ended the process less than a second into a stop (hiddify-app#3160). */
class SettingsTest {
    private val preferences = FakePreferences()

    /** What the next process reads: only what was on the disk when this one ended. */
    private fun startedByUserAfterKill() = preferences.disk[SettingsKey.STARTED_BY_USER] == true

    @Test
    fun `Android's restart after a kill in the middle of a stop does not connect again`() {
        preferences.disk[SettingsKey.STARTED_BY_USER] = true // connected
        Settings.saveStartedByUser(preferences, false)
        assertTrue(StartCommand.isUnwantedRestart(systemRestart = true, startedByUser = startedByUserAfterKill()))
    }

    @Test
    fun `a start does not hold the main thread up for the disk`() {
        Settings.saveStartedByUser(preferences, true)
        assertTrue(preferences.getBoolean(SettingsKey.STARTED_BY_USER, false))
        assertEquals(0, preferences.commits)
    }
}

/** Preferences as Android keeps them: `commit` is on the disk when it returns, `apply` 100 ms later. */
private class FakePreferences : SharedPreferences, SharedPreferences.Editor {
    val disk = mutableMapOf<String, Any?>()
    var commits = 0
    private val memory = mutableMapOf<String, Any?>()
    private val edits = mutableMapOf<String, Any?>()

    override fun edit(): SharedPreferences.Editor = this
    override fun apply() = memory.putAll(edits)
    override fun commit(): Boolean {
        commits++
        memory.putAll(edits)
        disk.putAll(memory)
        return true
    }

    private fun put(key: String, value: Any?) = apply { edits[key] = value }
    override fun putString(key: String, value: String?) = put(key, value)
    override fun putStringSet(key: String, values: Set<String>?) = put(key, values)
    override fun putInt(key: String, value: Int) = put(key, value)
    override fun putLong(key: String, value: Long) = put(key, value)
    override fun putFloat(key: String, value: Float) = put(key, value)
    override fun putBoolean(key: String, value: Boolean) = put(key, value)
    override fun remove(key: String) = throw UnsupportedOperationException()
    override fun clear() = throw UnsupportedOperationException()

    @Suppress("UNCHECKED_CAST")
    private fun <T> get(key: String, default: T): T = memory[key] as T? ?: default
    override fun getAll() = memory
    override fun getString(key: String, default: String?) = get(key, default)
    override fun getStringSet(key: String, default: Set<String>?) = get(key, default)
    override fun getInt(key: String, default: Int) = get(key, default)
    override fun getLong(key: String, default: Long) = get(key, default)
    override fun getFloat(key: String, default: Float) = get(key, default)
    override fun getBoolean(key: String, default: Boolean) = get(key, default)
    override fun contains(key: String) = key in memory
    override fun registerOnSharedPreferenceChangeListener(listener: SharedPreferences.OnSharedPreferenceChangeListener?) {}
    override fun unregisterOnSharedPreferenceChangeListener(listener: SharedPreferences.OnSharedPreferenceChangeListener?) {}
}
