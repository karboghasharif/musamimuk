package com.musamimuk.app

import android.content.Intent
import android.content.pm.PackageManager
import android.location.Address
import android.location.Geocoder
import android.os.Build
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.Locale

/// FlutterFragmentActivity is required for RevenueCat Paywalls / Customer Center.
class MainActivity : FlutterFragmentActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val handler = MethodChannel.MethodCallHandler { call, result ->
            handleMapsCall(call, result)
        }
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.musamimuk/google_maps",
        ).setMethodCallHandler(handler)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "musamimuk/maps",
        ).setMethodCallHandler(handler)
    }

    private fun handleMapsCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "getApiKey" -> result.success(readMapsApiKey())
            "isConfigured" -> result.success(readMapsApiKey().isNotEmpty())
            "reverseGeocode" -> reverseGeocode(call, result)
            else -> result.notImplemented()
        }
    }

    private fun reverseGeocode(call: MethodCall, result: MethodChannel.Result) {
        val lat = call.argument<Double>("lat")
        val lng = call.argument<Double>("lng")
        if (lat == null || lng == null || !Geocoder.isPresent()) {
            result.success(null)
            return
        }
        val geocoder = Geocoder(this, Locale.getDefault())
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            geocoder.getFromLocation(
                lat,
                lng,
                1,
                object : Geocoder.GeocodeListener {
                    override fun onGeocode(addresses: MutableList<Address>) {
                        result.success(formatAddress(addresses))
                    }

                    override fun onError(errorMessage: String?) {
                        result.success(null)
                    }
                },
            )
        } else {
            Thread {
                val line = try {
                    @Suppress("DEPRECATION")
                    formatAddress(geocoder.getFromLocation(lat, lng, 1))
                } catch (_: Exception) {
                    null
                }
                runOnUiThread { result.success(line) }
            }.start()
        }
    }

    private fun formatAddress(addresses: List<Address>?): String? {
        val line = addresses?.firstOrNull()?.getAddressLine(0)?.trim()
        return if (line.isNullOrEmpty()) null else line
    }

    /// Ensure warm deep links (singleTask) update the activity intent so
    /// `app_links` can deliver them to Flutter (S21 warm-link failures).
    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
    }

    private fun readMapsApiKey(): String {
        return try {
            val appInfo = packageManager.getApplicationInfo(
                packageName,
                PackageManager.GET_META_DATA,
            )
            appInfo.metaData
                ?.getString("com.google.android.geo.API_KEY")
                ?.trim()
                .orEmpty()
        } catch (_: Exception) {
            ""
        }
    }
}
