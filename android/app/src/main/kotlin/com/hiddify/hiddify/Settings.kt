package com.hiddify.hiddify

import android.content.Context
import android.content.SharedPreferences
import android.util.Base64
import com.hiddify.hiddify.bg.CorePorts
import com.hiddify.hiddify.bg.ProxyService
import com.hiddify.hiddify.bg.VPNService
import com.hiddify.hiddify.constant.PerAppProxyMode
import com.hiddify.hiddify.constant.ServiceMode
import com.hiddify.hiddify.constant.SettingsKey
import org.json.JSONObject
import java.io.ByteArrayInputStream
import java.io.File
import java.io.ObjectInputStream


object Settings {

    private val preferences by lazy {
        val context = Application.application.applicationContext
        context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
    }

    private const val LIST_IDENTIFIER = "VGhpcyBpcyB0aGUgcHJlZml4IGZvciBhIGxpc3Qu"

    var perAppProxyMode: String
        get() = preferences.getString(SettingsKey.PER_APP_PROXY_MODE, PerAppProxyMode.EXCLUDE)!!
        set(value) = preferences.edit().putString(SettingsKey.PER_APP_PROXY_MODE, value).apply()

    // Older versions saved it as the mode's "off". The tile can start the VPN before the app moves it.
    val perAppProxyEnabled: Boolean
        get() = preferences.getBoolean(
            SettingsKey.PER_APP_PROXY_ENABLED,
            preferences.getString(SettingsKey.PER_APP_PROXY_MODE, PerAppProxyMode.OFF) != PerAppProxyMode.OFF
        )

    val perAppProxyList: List<String>
        get() {
            val stringValue = if (perAppProxyMode == PerAppProxyMode.INCLUDE) {
                preferences.getString(SettingsKey.PER_APP_PROXY_INCLUDE_LIST, "")!!
            } else {
                preferences.getString(SettingsKey.PER_APP_PROXY_EXCLUDE_LIST, "")!!
            }
            if (!stringValue.startsWith(LIST_IDENTIFIER)) {
                return stringValue.split(";")
            }
            return try {
                decodeListString(stringValue.substring(LIST_IDENTIFIER.length))
            } catch (e: java.lang.Exception) {
                emptyList()
            }
        }

    private fun decodeListString(listString: String): List<String> {
        val stream = ObjectInputStream(ByteArrayInputStream(Base64.decode(listString, 0)))
        return stream.readObject() as List<String>
    }

    var activeConfigPath: String
        get() = preferences.getString(SettingsKey.ACTIVE_CONFIG_PATH, "")!!
        set(value) = preferences.edit().putString(SettingsKey.ACTIVE_CONFIG_PATH, value).apply()

    var activeProfileName: String
        get() = preferences.getString(SettingsKey.ACTIVE_PROFILE_NAME, "")!!
        set(value) = preferences.edit().putString(SettingsKey.ACTIVE_PROFILE_NAME, value).apply()

    var serviceMode: String
        get() = preferences.getString(SettingsKey.SERVICE_MODE, ServiceMode.VPN)!!
        set(value) = preferences.edit().putString(SettingsKey.SERVICE_MODE, value).apply()

    /** The kill switch (ConfigOptions.killSwitch): only holding the app's connect button stops the VPN. */
    val killSwitch: Boolean
        get() = preferences.getBoolean(SettingsKey.KILL_SWITCH, false)

    /** With the kill switch on, only holding the app's connect button stops the VPN. */
    val killSwitchHold: Boolean
        get() = preferences.getBoolean(SettingsKey.KILL_SWITCH_HOLD, true)

    /** While the kill switch blocks, the local network still gets through (printers, a NAS, the router). */
    val killSwitchAllowLan: Boolean
        get() = preferences.getBoolean(SettingsKey.KILL_SWITCH_ALLOW_LAN, true)

    /** Shortcuts and other apps connect and disconnect through ShortcutActivity; off, they only open the app. */
    val externalControl: Boolean
        get() = preferences.getBoolean(SettingsKey.EXTERNAL_CONTROL, true)

    /** Uses every network of the device at once (ConfigOptions.combineNetworks, bg/CombinedNetworks.kt). */
    val combineNetworks: Boolean
        get() = preferences.getBoolean(SettingsKey.COMBINE_NETWORKS, false)

    /** Calls [onOff] once the kill switch is turned off; the returned listener must be kept and unwatched. */
    fun watchKillSwitchOff(onOff: () -> Unit): SharedPreferences.OnSharedPreferenceChangeListener =
        SharedPreferences.OnSharedPreferenceChangeListener { _, key ->
            if (key == SettingsKey.KILL_SWITCH && !killSwitch) onOff()
        }.also { preferences.registerOnSharedPreferenceChangeListener(it) }

    /**
     * Calls [onChange] when a setting that decides what a widget tap does changes: the service
     * mode, the kill switch and its hold-to-stop. The returned listener must be kept: the
     * preferences hold it weakly.
     */
    fun watchWidgetTap(onChange: () -> Unit): SharedPreferences.OnSharedPreferenceChangeListener =
        SharedPreferences.OnSharedPreferenceChangeListener { _, key ->
            if (key == SettingsKey.SERVICE_MODE || key == SettingsKey.KILL_SWITCH || key == SettingsKey.KILL_SWITCH_HOLD) onChange()
        }.also { preferences.registerOnSharedPreferenceChangeListener(it) }

    /** Calls [onChange] when the service mode changes. Keep the listener: it is held weakly. */
    fun watchServiceMode(onChange: () -> Unit): SharedPreferences.OnSharedPreferenceChangeListener =
        SharedPreferences.OnSharedPreferenceChangeListener { _, key ->
            if (key == SettingsKey.SERVICE_MODE) onChange()
        }.also { preferences.registerOnSharedPreferenceChangeListener(it) }

    fun unwatch(listener: SharedPreferences.OnSharedPreferenceChangeListener) =
        preferences.unregisterOnSharedPreferenceChangeListener(listener)

    var configOptions: String
        get() = preferences.getString(SettingsKey.CONFIG_OPTIONS, "")!!
        set(value) = preferences.edit().putString(SettingsKey.CONFIG_OPTIONS, value).apply()

    var debugMode: Boolean
        get() = preferences.getBoolean(SettingsKey.DEBUG_MODE, false)
        set(value) = preferences.edit().putBoolean(SettingsKey.DEBUG_MODE, value).apply()

    var disableMemoryLimit: Boolean
        get() = preferences.getBoolean(SettingsKey.DISABLE_MEMORY_LIMIT, false)
        set(value) =
            preferences.edit().putBoolean(SettingsKey.DISABLE_MEMORY_LIMIT, value).apply()

    var dynamicNotification: Boolean
        get() = preferences.getBoolean(SettingsKey.DYNAMIC_NOTIFICATION, true)
        set(value) =
            preferences.edit().putBoolean(SettingsKey.DYNAMIC_NOTIFICATION, value).apply()

    var systemProxyEnabled: Boolean
        get() = preferences.getBoolean(SettingsKey.SYSTEM_PROXY_ENABLED, true)
        set(value) =
            preferences.edit().putBoolean(SettingsKey.SYSTEM_PROXY_ENABLED, value).apply()

    /**
     * The user wants the connection. Android's restart of the sticky service and the start after a
     * reboot go by it (StartCommand.isUnwantedRestart, BootReceiver), so a stop is written at once:
     * `apply` writes 100 ms later, and a phone's memory cleaner can end the process in the middle of
     * a stop (hiddify-app#3160). The VPN would then come back though the user stopped it.
     */
    var startedByUser: Boolean
        get() = preferences.getBoolean(SettingsKey.STARTED_BY_USER, false)
        set(value) = saveStartedByUser(preferences, value)

    internal fun saveStartedByUser(preferences: SharedPreferences, value: Boolean) {
        val edit = preferences.edit().putBoolean(SettingsKey.STARTED_BY_USER, value)
        // a start reaches the disk later: it is set on the main thread too, which must not wait for it
        if (value) edit.apply() else edit.commit()
    }

    /**
     * The kill switch blocks all traffic in place of a core that went down. Kept across the
     * process, so Android's restart of the sticky service puts the block up again. Written at
     * once: the process may end right after. Only a change is written: it is set on the main
     * thread at every start and stop, where a write to the disk each time would hold it up.
     */
    var killSwitchBlocked: Boolean
        get() = preferences.getBoolean(SettingsKey.KILL_SWITCH_BLOCKED, false)
        set(value) {
            if (preferences.getBoolean(SettingsKey.KILL_SWITCH_BLOCKED, false) == value) return
            preferences.edit().putBoolean(SettingsKey.KILL_SWITCH_BLOCKED, value).commit()
        }

    fun serviceClass(): Class<*> {
        return when (serviceMode) {
            ServiceMode.VPN -> VPNService::class.java
            else -> ProxyService::class.java
        }
    }

    private var currentServiceMode : String? = null

    suspend fun rebuildServiceMode(): Boolean {
        var newMode = ServiceMode.NORMAL
        try {
            if (serviceMode == ServiceMode.VPN) {
                newMode = ServiceMode.VPN
            }
        } catch (_: Exception) {
        }
        if (currentServiceMode == newMode) {
            return false
        }
        currentServiceMode = newMode
        return true
    }

    private suspend fun needVPNService(): Boolean {
        val filePath = activeConfigPath
        if (filePath.isBlank()) return false
        val content = JSONObject(File(filePath).readText())
        val inbounds = content.getJSONArray("inbounds")
        for (index in 0 until inbounds.length()) {
            val inbound = inbounds.getJSONObject(index)
            if (inbound.getString("type") == "tun") {
                return true
            }
        }
        return false
    }

    var workingDir: String
        get() = preferences.getString(SettingsKey.WORKING_DIR, "./")!!
        set(value) = preferences.edit().putString(SettingsKey.WORKING_DIR, value).apply()
    var tempDir: String
        get() = preferences.getString(SettingsKey.TMP_DIR, "./")!!
        set(value) = preferences.edit().putString(SettingsKey.TMP_DIR, value).apply()

    var baseDir: String
        get() = preferences.getString(SettingsKey.BASE_DIR, "./")!!
        set(value) = preferences.edit().putString(SettingsKey.BASE_DIR, value).apply()



    // the VPN core's port the app chose last (17079, or a free one: lib/hiddifycore/core_interface/core_ports.dart),
    // or the service, for a start without the app (bg/CorePorts.kt);
    // before any start, the usual one: 17078 is the app's own core, in this same process
    var grpcServiceModePort: Int
        get() = preferences.getInt(SettingsKey.GRPC_PORT, CorePorts.DEFAULT_BACK)
        set(value) = preferences.edit().putInt(SettingsKey.GRPC_PORT, value).apply()



}

