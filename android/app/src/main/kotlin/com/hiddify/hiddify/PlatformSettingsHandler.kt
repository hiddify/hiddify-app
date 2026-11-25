package com.hiddify.hiddify

import android.Manifest
import android.annotation.SuppressLint
import android.app.Activity
import android.app.UiModeManager
import android.content.Context
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.content.pm.PackageManager
import android.content.res.Configuration
import android.graphics.Bitmap
import android.graphics.Canvas
import android.net.Uri
import android.os.Build
import android.telephony.TelephonyManager
import android.util.Base64
import com.google.gson.Gson
import com.google.gson.annotations.SerializedName
import com.hiddify.hiddify.Application.Companion.packageManager
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.sentry.HubAdapter
import io.sentry.Sentry
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.PluginRegistry
import io.flutter.plugin.common.StandardMethodCodec
import com.hiddify.hiddify.utils.answer
import com.hiddify.hiddify.utils.answerNow
import kotlinx.coroutines.GlobalScope
import kotlinx.coroutines.launch
import java.io.ByteArrayOutputStream
import java.util.TimeZone


class PlatformSettingsHandler : FlutterPlugin, MethodChannel.MethodCallHandler, ActivityAware,
    PluginRegistry.ActivityResultListener {
    private var channel: MethodChannel? = null
    private var activity: Activity? = null
    // the call that opened the battery optimization dialog, answered by onActivityResult
    private var ignoreRequestResult: MethodChannel.Result? = null

    companion object {
        const val channelName = "com.hiddify.app/platform"

        const val REQUEST_IGNORE_BATTERY_OPTIMIZATIONS = 44
        val gson = Gson()

        enum class Trigger(val method: String) {
            IsIgnoringBatteryOptimizations("is_ignoring_battery_optimizations"),
            RequestIgnoreBatteryOptimizations("request_ignore_battery_optimizations"),
            GetInstalledPackages("get_installed_packages"),
            GetPackagesIcon("get_package_icon"),
            IsTelevision("is_television"),
            SupportedAbis("supported_abis"),
            OsVersion("os_version"),
            InstallApk("install_apk"),
            CanInstallApks("can_install_apks"),
            CloseNativeSentry("close_native_sentry"),
            RegionHints("region_hints"),
            OpenVpnSettings("open_vpn_settings"),
        }
    }

    override fun onAttachedToEngine(flutterPluginBinding: FlutterPlugin.FlutterPluginBinding) {
        val taskQueue = flutterPluginBinding.binaryMessenger.makeBackgroundTaskQueue()
        channel = MethodChannel(
            flutterPluginBinding.binaryMessenger,
            channelName,
            StandardMethodCodec.INSTANCE,
            taskQueue
        )
        channel!!.setMethodCallHandler(this)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel?.setMethodCallHandler(null)
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        activity = binding.activity
        binding.addActivityResultListener(this)
    }

    override fun onDetachedFromActivityForConfigChanges() {
        activity = null
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) {
        activity = binding.activity
        binding.addActivityResultListener(this)
    }

    override fun onDetachedFromActivity() {
        activity = null
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        if (requestCode == REQUEST_IGNORE_BATTERY_OPTIMIZATIONS) {
            ignoreRequestResult?.success(resultCode == Activity.RESULT_OK)
            ignoreRequestResult = null
            return true
        }
        return false
    }

    data class AppItem(
        @SerializedName("package-name") val packageName: String,
        @SerializedName("name") val name: String,
        @SerializedName("is-system-app") val isSystemApp: Boolean
    )

    @SuppressLint("BatteryLife")
    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            Trigger.IsIgnoringBatteryOptimizations.method -> {
                result.answerNow(call.method) {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                        Application.powerManager.isIgnoringBatteryOptimizations(Application.application.packageName)
                    } else {
                        true
                    }
                }
            }

            Trigger.RequestIgnoreBatteryOptimizations.method -> {
                if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) {
                    return result.success(true)
                }
                val intent = Intent(
                    android.provider.Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS,
                    Uri.parse("package:${Application.application.packageName}")
                )
                val activity = activity
                    ?: return result.error(call.method, "no activity to show the dialog", null)
                // a request still open (its dialog never answered) is answered now, not dropped
                ignoreRequestResult?.success(false)
                ignoreRequestResult = result
                try {
                    activity.startActivityForResult(intent, REQUEST_IGNORE_BATTERY_OPTIMIZATIONS)
                } catch (e: Exception) { // no activity on this ROM handles the request
                    ignoreRequestResult = null
                    result.error(call.method, e.message ?: e.toString(), null)
                }
            }

            Trigger.GetInstalledPackages.method -> {
                GlobalScope.launch {
                    result.answer(call.method) {
                        val flag = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                            PackageManager.GET_PERMISSIONS or PackageManager.MATCH_UNINSTALLED_PACKAGES
                        } else {
                            @Suppress("DEPRECATION")
                            PackageManager.GET_PERMISSIONS or PackageManager.GET_UNINSTALLED_PACKAGES
                        }
                        val installedPackages =
                            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                                packageManager.getInstalledPackages(
                                    PackageManager.PackageInfoFlags.of(
                                        flag.toLong()
                                    )
                                )
                            } else {
                                @Suppress("DEPRECATION")
                                packageManager.getInstalledPackages(flag)
                            }
                        val list = mutableListOf<AppItem>()
                        installedPackages.forEach {
                            if (it.packageName != Application.application.packageName &&
                                (it.requestedPermissions?.contains(Manifest.permission.INTERNET) == true
                                        || it.packageName == "android")
                            ) {
                                list.add(
                                    AppItem(
                                        it.packageName,
                                        it.applicationInfo?.loadLabel(packageManager).toString(),
                                        (it.applicationInfo?.flags?.and(ApplicationInfo.FLAG_SYSTEM) == 1)
                                    )
                                )
                            }
                        }
                        list.sortBy { it.name }
                        gson.toJson(list)
                    }
                }
            }

            Trigger.GetPackagesIcon.method -> {
                result.answerNow(call.method) {
                    val args = call.arguments as Map<*, *>
                    val packageName =
                        args["packageName"] as String
                    val drawable = packageManager.getApplicationIcon(packageName)
                    val bitmap = Bitmap.createBitmap(
                        drawable.intrinsicWidth,
                        drawable.intrinsicHeight,
                        Bitmap.Config.ARGB_8888
                    )
                    val canvas = Canvas(bitmap)
                    drawable.setBounds(0, 0, canvas.width, canvas.height)
                    drawable.draw(canvas)
                    val byteArrayOutputStream = ByteArrayOutputStream()
                    bitmap.compress(Bitmap.CompressFormat.PNG, 100, byteArrayOutputStream)
                    Base64.encodeToString(byteArrayOutputStream.toByteArray(), Base64.NO_WRAP)
                }
            }

            Trigger.IsTelevision.method -> {
                result.answerNow(call.method) {
                    val uiMode = Application.application.getSystemService(Context.UI_MODE_SERVICE) as? UiModeManager
                    packageManager.hasSystemFeature(PackageManager.FEATURE_LEANBACK) ||
                        uiMode?.currentModeType == Configuration.UI_MODE_TYPE_TELEVISION
                }
            }

            Trigger.SupportedAbis.method -> {
                result.answerNow(call.method) { Build.SUPPORTED_ABIS.toList() }
            }

            // Turning analytics off closes the native Sentry SDK here, on this channel's background
            // queue. sentry_flutter closes it on the main thread, and sentry-java's close waits for
            // its executor (2 s) and for the transport to flush (15 s): on a network that blocks
            // Sentry the send in flight holds the main thread until then, and Android shows "not
            // responding" (#2645). After the user opts out nothing more is sent, so nothing is
            // flushed: an envelope in flight goes to the disk cache, which only a new init sends.
            // Sentry.close leaves a no-op hub, so sentry_flutter's own close after this one returns
            // at once.
            Trigger.CloseNativeSentry.method -> {
                result.answerNow(call.method) {
                    val options = HubAdapter.getInstance().options
                    options.flushTimeoutMillis = 0
                    options.shutdownTimeoutMillis = 0
                    Sentry.close()
                    null
                }
            }

            // Hints at the user's country for the leak test, which never leave the device: the
            // mobile network's and the SIM's country (no permission needed; empty without one, as
            // on a TV) and the time zone's IANA name, which Dart does not give.
            // Android's own VPN settings, for Always-on VPN and Block connections without VPN,
            // which no app can turn on: the kill switch points the user there
            Trigger.OpenVpnSettings.method -> {
                result.answerNow(call.method) {
                    val context = activity ?: Application.application
                    context.startActivity(
                        Intent(android.provider.Settings.ACTION_VPN_SETTINGS).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    )
                    true
                }
            }

            Trigger.RegionHints.method -> {
                result.answerNow(call.method) {
                    val telephony = Application.application.getSystemService(Context.TELEPHONY_SERVICE) as? TelephonyManager
                    mapOf(
                        "network_country" to (telephony?.networkCountryIso ?: ""),
                        "sim_country" to (telephony?.simCountryIso ?: ""),
                        "time_zone" to TimeZone.getDefault().id,
                    )
                }
            }

            // the release a person knows ("14"): Dart's operatingSystemVersion is the build id
            Trigger.OsVersion.method -> {
                result.answerNow(call.method) { Build.VERSION.RELEASE }
            }

            // Whether this app may start the system installer, without opening its settings page.
            Trigger.CanInstallApks.method -> {
                result.answerNow(call.method) {
                    val context = activity ?: Application.application
                    Build.VERSION.SDK_INT < Build.VERSION_CODES.O ||
                        context.packageManager.canRequestPackageInstalls()
                }
            }

            // An update the app downloaded: the system installer asks the user to confirm it. Until
            // the user allows this app to install apps, its settings page opens instead, and the
            // answer is "permission" so the app can say why and offer to try again.
            Trigger.InstallApk.method -> {
                result.runCatching {
                    val context = activity ?: Application.application
                    // a copy Google Play installed is updated by Google Play only
                    if (installedFromPlay(context)) {
                        success("store")
                        return@runCatching
                    }
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
                        !context.packageManager.canRequestPackageInstalls()
                    ) {
                        context.startActivity(
                            Intent(
                                android.provider.Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                                Uri.parse("package:${context.packageName}")
                            ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        )
                        success("permission")
                        return@runCatching
                    }
                    val file = java.io.File(call.arguments as String)
                    val uri = androidx.core.content.FileProvider.getUriForFile(
                        context,
                        "${context.packageName}.updates",
                        file
                    )
                    context.startActivity(
                        Intent(Intent.ACTION_VIEW)
                            .setDataAndType(uri, "application/vnd.android.package-archive")
                            .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_ACTIVITY_NEW_TASK)
                    )
                    success("started")
                    // a failure is answered too: unanswered, the update stayed on "Starting the
                    // installer..." for good (no installer on the ROM, a file it could not share)
                }.onFailure { result.error("install_apk", it.message ?: it.toString(), null) }
            }

            else -> result.notImplemented()
        }
    }

    private fun installedFromPlay(context: Context): Boolean = runCatching {
        val installer = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            context.packageManager.getInstallSourceInfo(context.packageName).installingPackageName
        } else {
            @Suppress("DEPRECATION")
            context.packageManager.getInstallerPackageName(context.packageName)
        }
        installer == "com.android.vending"
    }.getOrDefault(false)
}