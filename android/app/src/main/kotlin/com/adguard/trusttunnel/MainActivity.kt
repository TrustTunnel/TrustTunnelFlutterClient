package com.adguard.trusttunnel

import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var tileChannel: MethodChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        tileChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "trusttunnel/quick_settings")
        tileChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "takeRequest" -> result.success(VpnTileService.takeRequest())
                "setActive" -> {
                    VpnTileService.connectionActive = call.arguments as Boolean
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        if (VpnTileService.requestedConnection != null) tileChannel?.invokeMethod("requestAvailable", null)
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        tileChannel?.setMethodCallHandler(null)
        tileChannel = null
        VpnTileService.connectionActive = null
        super.cleanUpFlutterEngine(flutterEngine)
    }
}
