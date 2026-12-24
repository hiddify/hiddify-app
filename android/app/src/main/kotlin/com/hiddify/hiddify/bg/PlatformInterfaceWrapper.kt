package com.hiddify.hiddify.bg

import android.net.NetworkCapabilities
import android.os.Build
import android.os.Process
import android.system.OsConstants
import android.util.Log
import com.hiddify.core.AutoRedirectHandlerRef
import com.hiddify.core.AutoRedirectSession
import com.hiddify.core.BridgeOptions
import com.hiddify.core.BridgeSession
import com.hiddify.core.ConnectionOwner
import com.hiddify.core.InterfaceTypeCellular
import com.hiddify.core.InterfaceTypeEthernet
import com.hiddify.core.InterfaceTypeOther
import com.hiddify.core.InterfaceTypeWIFI
import com.hiddify.core.InterfaceUpdateListenerRef
import com.hiddify.core.LocalDNSTransport
import com.hiddify.core.NeighborUpdateListenerRef
import com.hiddify.core.PlatformInterface
import com.hiddify.core.PlatformUser
import com.hiddify.core.ShellSession
import com.hiddify.core.TunOptions
import com.hiddify.core.WIFIState
import com.hiddify.core.findConnectionOwnerUid
import com.hiddify.hiddify.Application
import java.net.Inet6Address
import java.net.InetSocketAddress
import java.net.InterfaceAddress
import java.net.NetworkInterface
import java.security.KeyStore
import kotlin.io.encoding.Base64
import kotlin.io.encoding.ExperimentalEncodingApi
import com.hiddify.core.NetworkInterface as CoreNetworkInterface

interface PlatformInterfaceWrapper : PlatformInterface {
    override fun usePlatformAutoDetectInterfaceControl(): Boolean = true

    override fun autoDetectInterfaceControl(fd: Int) {
    }

    override fun openTun(options: TunOptions): Int {
        error("invalid argument")
    }

    override fun findConnectionOwner(
        ipProtocol: Int,
        sourceAddress: String,
        sourcePort: Int,
        destinationAddress: String,
        destinationPort: Int,
    ): ConnectionOwner {
        try {
            val uid =
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                    Application.connectivity.getConnectionOwnerUid(
                        ipProtocol,
                        InetSocketAddress(sourceAddress, sourcePort),
                        InetSocketAddress(destinationAddress, destinationPort),
                    )
                } else {
                    // Android has no call for it before 10; there the core reads /proc/net itself
                    findConnectionOwnerUid(
                        ipProtocol, sourceAddress, sourcePort, destinationAddress, destinationPort,
                    )
                }
            val packages =
                if (uid != Process.INVALID_UID) {
                    Application.packageManager.getPackagesForUid(uid)?.toList().orEmpty()
                } else {
                    emptyList()
                }
            return ConnectionOwner(
                userId = uid,
                userName = packages.firstOrNull() ?: "",
                processPath = "",
                processPaths = emptyList(),
                androidPackageNames = packages,
            )
        } catch (e: Exception) {
            Log.e("PlatformInterface", "findConnectionOwner", e)
            throw e
        }
    }

    override fun startDefaultInterfaceMonitor(listener: InterfaceUpdateListenerRef?) {
        DefaultNetworkMonitor.setListener(listener)
    }

    override fun closeDefaultInterfaceMonitor(listener: InterfaceUpdateListenerRef?) {
        DefaultNetworkMonitor.setListener(null)
        listener?.close()
    }

    override fun getInterfaces(): List<CoreNetworkInterface> {
        val networks = Application.connectivity.allNetworks
        val networkInterfaces = NetworkInterface.getNetworkInterfaces().toList()
        val interfaces = mutableListOf<CoreNetworkInterface>()
        for (network in networks) {
            val linkProperties = Application.connectivity.getLinkProperties(network) ?: continue
            val networkCapabilities =
                Application.connectivity.getNetworkCapabilities(network) ?: continue
            val name = linkProperties.interfaceName ?: continue
            val networkInterface = networkInterfaces.find { it.name == name } ?: continue
            val type =
                when {
                    // a VPN also has the transports it runs over; it is no network of its own
                    networkCapabilities.hasTransport(NetworkCapabilities.TRANSPORT_VPN) -> InterfaceTypeOther
                    networkCapabilities.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) -> InterfaceTypeWIFI
                    networkCapabilities.hasTransport(NetworkCapabilities.TRANSPORT_CELLULAR) -> InterfaceTypeCellular
                    networkCapabilities.hasTransport(NetworkCapabilities.TRANSPORT_ETHERNET) -> InterfaceTypeEthernet
                    else -> InterfaceTypeOther
                }
            val mtu =
                runCatching { networkInterface.mtu }.getOrElse {
                    Log.e("PlatformInterface", "failed to get mtu for interface $name", it)
                    0
                }
            var dumpFlags = 0
            if (networkCapabilities.hasCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET)) {
                dumpFlags = OsConstants.IFF_UP or OsConstants.IFF_RUNNING
            }
            if (networkInterface.isLoopback) {
                dumpFlags = dumpFlags or OsConstants.IFF_LOOPBACK
            }
            if (networkInterface.isPointToPoint) {
                dumpFlags = dumpFlags or OsConstants.IFF_POINTOPOINT
            }
            if (networkInterface.supportsMulticast()) {
                dumpFlags = dumpFlags or OsConstants.IFF_MULTICAST
            }
            interfaces.add(
                CoreNetworkInterface(
                    index = networkInterface.index,
                    mtu = mtu,
                    name = name,
                    addresses = networkInterface.interfaceAddresses.map { it.toPrefix() },
                    flags = dumpFlags,
                    type = type,
                    dnsServer = linkProperties.dnsServers.mapNotNull { it.hostAddress },
                    dnsSearchDomain = emptyList(),
                    gateway = emptyList(),
                    metered = !networkCapabilities.hasCapability(NetworkCapabilities.NET_CAPABILITY_NOT_METERED),
                ),
            )
        }
        return interfaces
    }

    override fun underNetworkExtension(): Boolean = false

    // sing-box refuses `loopback_address` in Apple App Store builds; never one on Android
    override fun underAppStore(): Boolean = false

    override fun includeAllNetworks(): Boolean = false

    override fun clearDNSCache() {
    }

    // WiFi state (SSID/BSSID for wifi_ssid rules) is not read: it needs ACCESS_WIFI_STATE and, on newer
    // Android, location permission; a SecurityException here would abort the process from the Go core.
    override fun readWIFIState(): WIFIState = WIFIState("", "")

    override fun localDNSTransport(): LocalDNSTransport? = LocalResolver

    @OptIn(ExperimentalEncodingApi::class)
    override fun systemCertificates(): List<String> {
        val certificates = mutableListOf<String>()
        // Called from the Go core without an error return: must not throw.
        try {
            val keyStore = KeyStore.getInstance("AndroidCAStore")
            if (keyStore != null) {
                keyStore.load(null, null)
                val aliases = keyStore.aliases()
                while (aliases.hasMoreElements()) {
                    val cert = keyStore.getCertificate(aliases.nextElement()) ?: continue
                    certificates.add(
                        "-----BEGIN CERTIFICATE-----\n" + Base64.encode(cert.encoded) + "\n-----END CERTIFICATE-----",
                    )
                }
            }
        } catch (e: Exception) {
            Log.w("PlatformInterface", "systemCertificates", e)
        }
        return certificates
    }

    // Neighbor monitor, platform shell, bridge and auto-redirect need root helpers
    // (RootClient in sing-box-for-android) which Hiddify does not ship; keep them disabled.
    override fun startNeighborMonitor(listener: NeighborUpdateListenerRef?) {
        listener?.close()
    }

    override fun closeNeighborMonitor(listener: NeighborUpdateListenerRef?) {
        listener?.close()
    }

    override fun registerMyInterface(name: String) {
    }

    override fun usePlatformShell(): Boolean = false

    override fun checkPlatformShell() {
        error("platform shell not supported")
    }

    override fun openShellSession(
        user: PlatformUser,
        command: String,
        environ: List<String>,
        term: String,
        rows: Int,
        cols: Int,
    ): ShellSession? {
        error("platform shell not supported")
    }

    override fun lookupUser(username: String): PlatformUser {
        error("platform shell not supported")
    }

    override fun lookupSFTPServer(): String {
        error("not supported")
    }

    override fun readSystemSSHHostKey(): String {
        error("not supported")
    }

    override fun tailscaleHostname(): String = android.provider.Settings.Global.getString(
        Application.application.contentResolver,
        android.provider.Settings.Global.DEVICE_NAME,
    )?.takeIf { it.isNotBlank() }
        ?: "${Build.MANUFACTURER} ${Build.MODEL}"

    override fun usePlatformBridge(): Boolean = false

    override fun createBridge(options: BridgeOptions): BridgeSession? {
        error("platform bridge not supported")
    }

    override fun usePlatformAutoRedirect(): Boolean = false

    override fun createAutoRedirect(options: ByteArray, handler: AutoRedirectHandlerRef?): AutoRedirectSession? {
        handler?.close()
        error("platform auto redirect not supported")
    }

    private fun InterfaceAddress.toPrefix(): String = if (address is Inet6Address) {
        "${Inet6Address.getByAddress(address.address).hostAddress}/$networkPrefixLength"
    } else {
        "${address.hostAddress}/$networkPrefixLength"
    }
}
