package com.hiddify.hiddify.bg

import android.net.Network
import android.net.NetworkCapabilities
import android.os.Build
import com.hiddify.hiddify.Application
import com.hiddify.core.InterfaceUpdateListenerRef
import java.net.NetworkInterface

object DefaultNetworkMonitor {

    @Volatile
    var defaultNetwork: Network? = null

    @Volatile
    private var listener: InterfaceUpdateListenerRef? = null

    suspend fun start() {
        // Set before the listener starts: its callback brings the real network, and set after it, as
        // it was, the active network replaced that one. With another VPN connected the active network
        // is that VPN, so the core's connections and DNS went into it until the network changed.
        defaultNetwork = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            Application.connectivity.activeNetwork?.takeUnless(::isVPN)
        } else {
            null
        }
        DefaultNetworkListener.start(this) {
            defaultNetwork = it
            checkDefaultInterfaceUpdate(it)
        }
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) {
            defaultNetwork = DefaultNetworkListener.get()
        }
    }

    private fun isVPN(network: Network): Boolean {
        val capabilities = Application.connectivity.getNetworkCapabilities(network) ?: return true
        return capabilities.hasTransport(NetworkCapabilities.TRANSPORT_VPN)
    }

    suspend fun stop() {
        DefaultNetworkListener.stop(this)
    }

    suspend fun require(): Network {
        val network = defaultNetwork
        if (network != null) {
            return network
        }
        return DefaultNetworkListener.get()
    }

    // Each call from the core hands over a new Go handle; the replaced one is released here.
    fun setListener(listener: InterfaceUpdateListenerRef?) {
        val previous = this.listener
        this.listener = listener
        if (previous !== listener) previous?.close()
        checkDefaultInterfaceUpdate(defaultNetwork)
    }

    // Runs on DefaultNetworkListener's own thread (or the core's, from setListener), never on
    // the main thread: the core's update can take long.
    private fun checkDefaultInterfaceUpdate(newNetwork: Network?) {
        val listener = listener ?: return
        try {
            updateDefaultInterface(listener, newNetwork)
        } catch (e: IllegalStateException) {
            // The listener was closed (replaced or the monitor stopped) while this update ran.
        }
    }

    private fun updateDefaultInterface(listener: InterfaceUpdateListenerRef, newNetwork: Network?) {
        if (newNetwork != null) {
            pushDefaultInterface(
                nameOf = { Application.connectivity.getLinkProperties(newNetwork)?.interfaceName },
                indexOf = { NetworkInterface.getByName(it)?.index },
                sleep = { Thread.sleep(it) },
                update = { name, index -> listener.updateDefaultInterface(name, index, false, false) },
            )
        } else {
            listener.updateDefaultInterface("", -1, false, false)
        }
    }

    /**
     * Tells the core the default interface once its name and index are known. A new network may
     * have no link properties yet, or an interface that is not up, so both are looked up again, up
     * to [attempts] times [retryMillis] apart. The core is told once: each update makes it read every interface again and may reset
     * its connections, and the loop used to repeat it [attempts] times for every network change.
     */
    internal fun pushDefaultInterface(
        nameOf: () -> String?,
        indexOf: (String) -> Int?,
        sleep: (Long) -> Unit,
        update: (String, Int) -> Unit,
        attempts: Int = 10,
        retryMillis: Long = 100,
    ): Boolean {
        repeat(attempts) {
            val name = nameOf()
            val index = try {
                name?.let(indexOf)
            } catch (e: Exception) {
                null
            }
            if (name != null && index != null) {
                update(name, index)
                return true
            }
            sleep(retryMillis)
        }
        return false
    }
}
