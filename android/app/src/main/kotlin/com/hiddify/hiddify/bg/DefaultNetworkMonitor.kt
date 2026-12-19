package com.hiddify.hiddify.bg

import android.net.Network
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
        DefaultNetworkListener.start(this) {
            defaultNetwork = it
            checkDefaultInterfaceUpdate(it)
        }
        defaultNetwork = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            Application.connectivity.activeNetwork
        } else {
            DefaultNetworkListener.get()
        }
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
            val interfaceName =
                (Application.connectivity.getLinkProperties(newNetwork) ?: return).interfaceName
                    ?: return
            pushDefaultInterface(
                interfaceName,
                indexOf = { NetworkInterface.getByName(it)?.index },
                sleep = { Thread.sleep(it) },
                update = { name, index -> listener.updateDefaultInterface(name, index, false, false) },
            )
        } else {
            listener.updateDefaultInterface("", -1, false, false)
        }
    }

    /**
     * Tells the core the default interface once its index is known. A new network's interface
     * may not be up yet, so its index is looked up again, up to [attempts] times [retryMillis]
     * apart. The core is told once: each update makes it read every interface again and may reset
     * its connections, and the loop used to repeat it [attempts] times for every network change.
     */
    internal fun pushDefaultInterface(
        interfaceName: String,
        indexOf: (String) -> Int?,
        sleep: (Long) -> Unit,
        update: (String, Int) -> Unit,
        attempts: Int = 10,
        retryMillis: Long = 100,
    ): Boolean {
        repeat(attempts) {
            val index = try {
                indexOf(interfaceName)
            } catch (e: Exception) {
                null
            }
            if (index != null) {
                update(interfaceName, index)
                return true
            }
            sleep(retryMillis)
        }
        return false
    }
}
