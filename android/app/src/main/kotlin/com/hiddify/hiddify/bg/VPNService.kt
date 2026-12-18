package com.hiddify.hiddify.bg
import android.util.Log

import com.hiddify.hiddify.Application
import com.hiddify.hiddify.Settings
import android.content.Intent
import android.content.pm.PackageManager.NameNotFoundException
import android.net.ProxyInfo
import android.net.VpnService
import android.os.Build
import android.os.IBinder
import android.os.ParcelFileDescriptor
import com.hiddify.core.DNSModeDisabled
import com.hiddify.core.Notification
import com.hiddify.hiddify.constant.PerAppProxyMode
import com.hiddify.hiddify.ktx.toIpPrefix
import com.hiddify.core.TunOptions
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.runBlocking
import kotlinx.coroutines.withContext

class VPNService : VpnService(), PlatformInterfaceWrapper {

    companion object {
        private const val TAG = "A/VPNService"
    }

    private val service = BoxService(this, this)

    override fun onCreate() {
        Application.initialize(this)
        super.onCreate()
        service.onCreate()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        // Always-on VPN: Android starts the service by itself (at boot, or after the process was
        // killed), with no app to start the core over gRPC; its intent has no EXTRA_START_CORE,
        // which is a start of the core (see BoxService.EXTRA_START_CORE).
        if (intent?.action == VpnService.SERVICE_INTERFACE) {
            Log.i(TAG, "started by always-on VPN")
        }
        return service.onStartCommand(intent)
    }

    override fun onBind(intent: Intent): IBinder {
        val binder = super.onBind(intent)
        if (binder != null) {
            return binder
        }
        return service.onBind(intent)
    }

    override fun onDestroy() {
        service.onDestroy()
    }

    override fun onRevoke() {
        runBlocking {
            withContext(Dispatchers.Main) {
                service.onRevoke()
            }
        }
    }

    override fun autoDetectInterfaceControl(fd: Int) {
        protect(fd)
    }

    /** The kill switch's blocking TUN, while it is up (KillSwitch.block). */
    @Volatile
    private var blockFd: ParcelFileDescriptor? = null

    /** Puts the blocking TUN up, in place of any other; false when Android refuses it. */
    fun blockAll(): Boolean {
        if (prepare(this) != null) return false
        val pfd = try {
            KillSwitch.block(this, Settings.killSwitchAllowLan)
        } catch (e: Exception) {
            Log.e(TAG, "kill switch: cannot block", e)
            null
        } ?: return false
        val old = blockFd
        blockFd = pfd
        old?.close()
        Log.i(TAG, "kill switch: traffic blocked")
        return true
    }

    /** Takes the blocking TUN down; the TUN that replaced it, if any, stays. */
    fun releaseBlock() {
        blockFd?.let {
            blockFd = null
            it.close()
            Log.i(TAG, "kill switch: block released")
        }
    }

    val blocking: Boolean get() = blockFd != null

    var systemProxyAvailable = false
    var systemProxyEnabled = false
    fun addIncludePackage(builder: Builder, packageName: String) {
        if (packageName == this.packageName) { 
            Log.d("VpnService","Cannot include myself: $packageName")
            return
        }
        try {     
            Log.d("VpnService","Including $packageName")
            builder.addAllowedApplication(packageName)
        } catch (e: NameNotFoundException) {
        }
    }

    fun addExcludePackage(builder: Builder, packageName: String) {
        try {     
            Log.d("VpnService","Excluding $packageName")
            builder.addDisallowedApplication(packageName)
        } catch (e: NameNotFoundException) {
        }
    }

    override fun openTun(options: TunOptions): Int {
        var hasPermission = false
        for (i in 0 until 20) {
            if (prepare(this) != null) {
                Log.w("VPN", "android: missing vpn permission")
            } else {
                hasPermission = true
                break
            }
            Thread.sleep(50)
        }

        if (!hasPermission) {
             error("android: missing vpn permission")
    }
//        service.fileDescriptor?.close()

        val builder = Builder()
            .setSession("hiddify")
            .setMtu(options.mtu)

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            builder.setMetered(false)
        }

        for (address in options.inet4Address) {
            builder.addAddress(address.address, address.prefix)
        }
        for (address in options.inet6Address) {
            builder.addAddress(address.address, address.prefix)
        }

        if (options.autoRoute) {
            if (options.dnsMode != DNSModeDisabled) {
                options.dnsServerAddress.forEach { builder.addDnsServer(it) }
            }

            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                if (options.inet4RouteAddress.isNotEmpty()) {
                    options.inet4RouteAddress.forEach { builder.addRoute(it.toIpPrefix()) }
                } else {
                    builder.addRoute("0.0.0.0", 0)
                }

                if (options.inet6RouteAddress.isNotEmpty()) {
                    options.inet6RouteAddress.forEach { builder.addRoute(it.toIpPrefix()) }
                } else {
                    builder.addRoute("::", 0)
                }

                options.inet4RouteExcludeAddress.forEach { builder.excludeRoute(it.toIpPrefix()) }
                options.inet6RouteExcludeAddress.forEach { builder.excludeRoute(it.toIpPrefix()) }
            } else {
                options.inet4RouteRange.forEach { builder.addRoute(it.address, it.prefix) }
                options.inet6RouteRange.forEach { builder.addRoute(it.address, it.prefix) }
            }

            if (Settings.perAppProxyEnabled) {
                val appList = Settings.perAppProxyList
                if (Settings.perAppProxyMode == PerAppProxyMode.INCLUDE) {
                    appList.forEach {
                        addIncludePackage(builder,it)
                    }
//                    addIncludePackage(builder,packageName)
                } else {
                    appList.forEach {
                        addExcludePackage(builder,it)
                    }
                    addExcludePackage(builder,packageName)
                }
            } else {
                if (options.includePackage.isNotEmpty()) {
                    options.includePackage.forEach { addIncludePackage(builder, it) }
                } else {
                    options.excludePackage.forEach { addExcludePackage(builder, it) }
                    addExcludePackage(builder, packageName)
                }
            }
        }

        if (options.httpProxyEnabled && Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            systemProxyAvailable = true
            systemProxyEnabled = Settings.systemProxyEnabled
            if (systemProxyEnabled) builder.setHttpProxy(
                ProxyInfo.buildDirectProxy(
                    options.httpProxyServer, options.httpProxyServerPort
                )
            )
        } else {
            systemProxyAvailable = false
            systemProxyEnabled = false
        }

        val pfd = builder.establish() ?: error("android: the application is not prepared or is revoked")
        // the core's TUN has replaced the kill switch's: nothing was let out in between
        releaseBlock()
        service.fileDescriptor = pfd
        return pfd.fd
    }

//    override fun writeLog(message: String) = service.writeLog(message)

    override fun sendNotification(notification: Notification) {
//        service.sendNotification(notification)
    }

    override fun cancelNotification(identifier: String, typeID: Int) = service.cancelNotification(identifier, typeID)
}