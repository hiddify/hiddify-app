package com.hiddify.hiddify

import android.annotation.SuppressLint
import android.app.Activity
import android.app.UiModeManager
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.content.res.Configuration
import android.graphics.Bitmap
import android.graphics.Canvas
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.telephony.TelephonyManager
import android.util.Base64
import android.view.Display
import android.webkit.CookieManager
import androidx.webkit.ProxyConfig
import androidx.webkit.ProxyController
import androidx.webkit.WebViewFeature
import com.hiddify.hiddify.Application.Companion.packageManager
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.PluginRegistry
import io.flutter.plugin.common.StandardMethodCodec
import com.hiddify.hiddify.utils.answer
import com.hiddify.hiddify.utils.answerNow
import kotlinx.coroutines.Dispatchers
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

        enum class Trigger(val method: String) {
            IsIgnoringBatteryOptimizations("is_ignoring_battery_optimizations"),
            RequestIgnoreBatteryOptimizations("request_ignore_battery_optimizations"),
            InstalledPackageNames("installed_package_names"),
            GetPackagesIcon("get_package_icon"),
            IsTelevision("is_television"),
            IsFoldable("is_foldable"),
            SupportedAbis("supported_abis"),
            OsVersion("os_version"),
            InstallApk("install_apk"),
            CanInstallApks("can_install_apks"),
            RegionHints("region_hints"),
            OpenVpnSettings("open_vpn_settings"),
            OpenDateSettings("open_date_settings"),
            OpenFile("open_file"),
            AppCrashesRecorded("app_crashes_recorded"),
            OpenAppSettings("open_app_settings"),
            SignInProxy("sign_in_proxy"),
            SignInCookies("sign_in_cookies"),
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

            // the names alone: an app's label is read from its package, and Android keeps every
            // package it opened for that mapped, hundreds of megabytes with many apps
            Trigger.InstalledPackageNames.method -> {
                GlobalScope.launch(Dispatchers.IO) {
                    result.answer(call.method) {
                        val packages = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                            packageManager.getInstalledPackages(PackageManager.PackageInfoFlags.of(0))
                        } else {
                            packageManager.getInstalledPackages(0)
                        }
                        packages.map { it.packageName }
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

            // the crash dialog lists the crash files once the exit reasons of earlier runs are in
            // them (AppCrashRecorder.install writes them on a thread of its own)
            Trigger.AppCrashesRecorded.method -> {
                GlobalScope.launch(Dispatchers.IO) {
                    result.answer(call.method) { AppCrashRecorder.awaitExitReasons(10_000) }
                }
            }

            Trigger.IsTelevision.method -> {
                result.answerNow(call.method) {
                    val uiMode = Application.application.getSystemService(Context.UI_MODE_SERVICE) as? UiModeManager
                    packageManager.hasSystemFeature(PackageManager.FEATURE_LEANBACK) ||
                        uiMode?.currentModeType == Configuration.UI_MODE_TYPE_TELEVISION
                }
            }

            // A phone that opens into a tablet: the hinge is what tells it from one. On a
            // display of its own (DeX, an external monitor) the window is a desktop one
            // whatever its width, so the rail stays.
            Trigger.IsFoldable.method -> {
                result.answerNow(call.method) {
                    // Hinge sensors and Activity.getDisplay() both came with Android 11 (API 30).
                    if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) return@answerNow false
                    // without an activity the display is unknown: the width decides, as on a tablet
                    val displayId = activity?.display?.displayId ?: return@answerNow false
                    displayId == Display.DEFAULT_DISPLAY && (
                        packageManager.hasSystemFeature(PackageManager.FEATURE_SENSOR_HINGE_ANGLE) ||
                            packageManager.hasSystemFeature("android.hardware.sensor.hinge")
                        )
                }
            }

            Trigger.SupportedAbis.method -> {
                result.answerNow(call.method) { Build.SUPPORTED_ABIS.toList() }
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

            // Android's date and time settings: only the system may change the time zone, so the leak test
            // points the user there. Some TVs have no such page, and their settings open instead
            Trigger.OpenDateSettings.method -> {
                result.answerNow(call.method) {
                    val context = activity ?: Application.application
                    fun open(action: String) =
                        context.startActivity(Intent(action).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
                    try {
                        open(android.provider.Settings.ACTION_DATE_SETTINGS)
                    } catch (e: android.content.ActivityNotFoundException) {
                        open(android.provider.Settings.ACTION_SETTINGS)
                    }
                    true
                }
            }

            // Android's own page for Hiddify: its battery limits, and on some phones its autostart. The
            // maker's autostart page has another address on every brand, so it is not opened directly
            Trigger.OpenAppSettings.method -> {
                result.answerNow(call.method) {
                    val context = activity ?: Application.application
                    context.startActivity(
                        Intent(
                            android.provider.Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                            Uri.parse("package:${Application.application.packageName}")
                        ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    )
                    true
                }
            }

            // a file of the app (a FilterNet report) in the app that views its type, a browser for
            // HTML: through the FileProvider, since a file:// path is refused on Android 7+. False
            // when no app takes it, and Dart shares it instead.
            Trigger.OpenFile.method -> {
                result.answerNow(call.method) {
                    val context = activity ?: Application.application
                    val path = call.argument<String>("path") ?: error("no path")
                    val mimeType = call.argument<String>("mimeType") ?: "*/*"
                    val uri = androidx.core.content.FileProvider.getUriForFile(
                        context,
                        "${context.packageName}.updates",
                        java.io.File(path)
                    )
                    val intent = Intent(Intent.ACTION_VIEW)
                        .setDataAndType(uri, mimeType)
                        .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_ACTIVITY_NEW_TASK)
                    try {
                        context.startActivity(intent)
                        true
                    } catch (e: android.content.ActivityNotFoundException) {
                        false
                    }
                }
            }

            // Sends the pages of this app's WebViews (a VPN server's sign-in page) through the HTTP proxy
            // on this port of 127.0.0.1; no port: directly again. False on a WebView too old for it.
            Trigger.SignInProxy.method -> {
                val port = call.argument<Int>("port")
                val controls = WebViewFeature.isFeatureSupported(WebViewFeature.PROXY_OVERRIDE)
                Handler(Looper.getMainLooper()).post {
                    result.runCatching {
                        if (!controls) {
                            success(false)
                        } else if (port == null) {
                            ProxyController.getInstance().clearProxyOverride({ it.run() }) { success(true) }
                        } else {
                            val config = ProxyConfig.Builder().addProxyRule("127.0.0.1:$port").build()
                            ProxyController.getInstance().setProxyOverride(config, { it.run() }) { success(true) }
                        }
                    }.onFailure { result.error(call.method, it.message ?: it.toString(), null) }
                }
            }

            // The Cookie header for a URL as it is: the webview plugin cuts a value at its last "=".
            Trigger.SignInCookies.method -> {
                result.answerNow(call.method) {
                    CookieManager.getInstance().getCookie(call.argument<String>("url") ?: error("no url")) ?: ""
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