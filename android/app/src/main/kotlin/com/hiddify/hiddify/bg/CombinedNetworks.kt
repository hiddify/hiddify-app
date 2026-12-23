package com.hiddify.hiddify.bg

import android.net.ConnectivityManager
import android.net.LinkProperties
import android.net.Network
import android.net.NetworkCapabilities
import android.net.NetworkRequest
import android.util.Log
import com.hiddify.hiddify.Application
import com.hiddify.hiddify.Settings

/**
 * Keeps every network of the device up while combining the internet connections (ConfigOptions.combineNetworks) is on:
 * Android turns mobile data off while Wi-Fi is connected, unless an app asks for it. The core spreads
 * its connections over the networks PlatformInterfaceWrapper.getInterfaces lists, so it is told
 * when one comes or goes.
 */
object CombinedNetworks {
    private const val TAG = "CombinedNetworks"

    private val transports = intArrayOf(
        NetworkCapabilities.TRANSPORT_CELLULAR,
        NetworkCapabilities.TRANSPORT_WIFI,
        NetworkCapabilities.TRANSPORT_ETHERNET,
    )

    private val callbacks = mutableListOf<ConnectivityManager.NetworkCallback>()

    @Synchronized
    fun start() {
        stop()
        if (!Settings.combineNetworks) return
        for (transport in transports) {
            val request = NetworkRequest.Builder()
                .addCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET)
                .addTransportType(transport)
                .build()
            val callback = Callback()
            // a device without this transport, or with too many requests, still uses the others
            runCatching { Application.connectivity.requestNetwork(request, callback) }
                .onSuccess { callbacks += callback }
                .onFailure { Log.w(TAG, "requesting transport $transport", it) }
        }
    }

    @Synchronized
    fun stop() {
        callbacks.forEach { runCatching { Application.connectivity.unregisterNetworkCallback(it) } }
        callbacks.clear()
    }

    private class Callback : ConnectivityManager.NetworkCallback() {
        override fun onAvailable(network: Network) = DefaultNetworkListener.refresh()

        // its addresses, which decide what it can reach, may come later
        override fun onLinkPropertiesChanged(network: Network, linkProperties: LinkProperties) =
            DefaultNetworkListener.refresh()

        override fun onLost(network: Network) = DefaultNetworkListener.refresh()
    }
}
