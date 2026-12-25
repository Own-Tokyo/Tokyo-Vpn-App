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
import android.view.Display
import com.google.gson.Gson
import com.google.gson.annotations.SerializedName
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
            IsFoldable("is_foldable"),
            SupportedAbis("supported_abis"),
            OsVersion("os_version"),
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

            else -> result.notImplemented()
        }
    }
}
