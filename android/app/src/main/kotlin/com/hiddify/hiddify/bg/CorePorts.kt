package com.hiddify.hiddify.bg

import android.util.Log
import org.json.JSONObject
import java.io.File
import java.io.IOException
import java.net.InetAddress
import java.net.InetSocketAddress
import java.net.ServerSocket

/**
 * The port of the VPN core for a start without the app (the tile, the widget, a shortcut,
 * always-on). Loopback ports are shared by every user and profile of the phone, so another copy of
 * Hiddify, in the work profile, can hold the port this one used last (hiddify-app#3025). A start
 * from the app chooses the port in Dart: lib/hiddifycore/core_interface/core_ports.dart.
 */
internal object CorePorts {
    private const val TAG = "A/CorePorts"
    const val DEFAULT_BACK = 17079

    /** Shared with Dart's MobileCorePorts: the app and the widget's engine find the core with it. */
    const val FILE = "grpc_ports.json"
    private val loopback = InetAddress.getByAddress(byteArrayOf(127, 0, 0, 1))

    /** [saved] while it is free, else [usual], else a free port the system chooses. */
    fun pick(saved: Int, usual: Int = DEFAULT_BACK): Int = when {
        isFree(saved) -> saved
        isFree(usual) -> usual
        else -> ServerSocket().use {
            it.bind(InetSocketAddress(loopback, 0))
            it.localPort
        }
    }

    /** Whether a server can listen on [port]: tried as the core does, by listening. */
    fun isFree(port: Int): Boolean = try {
        ServerSocket().use {
            it.reuseAddress = true // as Go: a connection closed a moment ago does not hold the port
            it.bind(InetSocketAddress(loopback, port))
        }
        true
    } catch (_: IOException) {
        false
    }

    /** Writes the VPN core's port into [FILE], keeping what the app wrote of its own core. */
    fun save(baseDir: File, back: Int) {
        val file = File(baseDir, FILE)
        // a broken file: written again, as Dart does
        val ports = runCatching { JSONObject(file.readText()) }.getOrElse { JSONObject() }
        try {
            val tmp = File(baseDir, "$FILE.service.tmp")
            tmp.writeText(ports.put("back", back).toString())
            if (!tmp.renameTo(file)) throw IOException("rename failed")
        } catch (e: IOException) {
            Log.w(TAG, "$FILE not written", e)
        }
    }
}
