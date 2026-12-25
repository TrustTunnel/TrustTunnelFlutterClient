// plugins/vpn_plugin/android/src/main/kotlin/com/adguard/trusttunnel/vpn_plugin/VpnPlugin.kt
package com.adguard.trusttunnel.vpn_plugin

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.net.VpnService as AndroidVpnService
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.PluginRegistry
import io.flutter.plugin.common.EventChannel.EventSink

class VpnPlugin :
    FlutterPlugin,
    ActivityAware,
    PluginRegistry.ActivityResultListener,
    IVpnManager {

    companion object {
        private const val REQ_VPN_PREPARE = 1001
        private const val STATE_CHANNEL_NAME = "vpn_plugin_event_channel"
        private const val QUERY_LOG_CHANNEL_NAME = "vpn_plugin_event_channel_query_log"
    }

    private lateinit var appContext: Context
    private var activity: Activity? = null

    private var stateChannel: EventChannel? = null
    private var queryLogChannel: EventChannel? = null
    
    // A headless engine fetching a subscription never installs the VPN service notifier.
    private val vpnImpl by lazy { NativeVpnImpl(appContext) }

    private lateinit var deepLinkImpl: DeepLinkImpl

    private lateinit var subscriptionImpl: SubscriptionImpl

    private var pendingConfig: String? = null
    private var pendingFallIntoRecovery: Boolean = false

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        appContext = binding.applicationContext
        val messenger: BinaryMessenger = binding.binaryMessenger

        IVpnManager.setUp(messenger, this)

        deepLinkImpl = DeepLinkImpl()

        IDeepLink.setUp(messenger, deepLinkImpl)

        subscriptionImpl = SubscriptionImpl()

        ISubscription.setUp(messenger, subscriptionImpl)

        stateChannel = EventChannel(messenger, STATE_CHANNEL_NAME).apply {
            setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventSink?) = vpnImpl.onListen(arguments, events)
                override fun onCancel(arguments: Any?) = vpnImpl.onCancel(arguments)
            })
        }

        queryLogChannel = EventChannel(messenger, QUERY_LOG_CHANNEL_NAME).apply {
            setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventSink?) =
                    vpnImpl.queryLogHandler.onListen(arguments, events)
                override fun onCancel(arguments: Any?) = vpnImpl.queryLogHandler.onCancel(arguments)
            })
        }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        stateChannel?.setStreamHandler(null)
        queryLogChannel?.setStreamHandler(null)
        stateChannel = null
        queryLogChannel = null
        if (::subscriptionImpl.isInitialized) {
            subscriptionImpl.dispose()
        }
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        activity = binding.activity
        binding.addActivityResultListener(this)
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) {
        activity = binding.activity
        binding.addActivityResultListener(this)
    }

    override fun onDetachedFromActivityForConfigChanges() {
        activity = null
    }

    override fun onDetachedFromActivity() {
        activity = null
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        if (requestCode == REQ_VPN_PREPARE) {
            val cfg = pendingConfig
            val fallIntoRecovery = pendingFallIntoRecovery
            pendingConfig = null
            pendingFallIntoRecovery = false
            if (cfg != null && resultCode == Activity.RESULT_OK) {
                val ctx = activity ?: appContext
                vpnImpl.startPrepared(ctx, cfg, fallIntoRecovery)
            }
            return true
        }
        return false
    }

    override fun start(config: String, fallIntoRecovery: Boolean) {
        val act = activity
        if (act != null) {
            val prepare = AndroidVpnService.prepare(act)
            if (prepare == null) {
                vpnImpl.startPrepared(act, config, fallIntoRecovery)
            } else {
                pendingConfig = config
                pendingFallIntoRecovery = fallIntoRecovery
                act.startActivityForResult(prepare, REQ_VPN_PREPARE)
            }
        } else {
            val prepare = AndroidVpnService.prepare(appContext)
            if (prepare == null) {
                vpnImpl.startPrepared(appContext, config, fallIntoRecovery)
            }
        }
    }

    override fun stop() {
        vpnImpl.stop()
    }

    override fun hasVpnProfile(callback: (Result<Boolean>) -> Unit) {
        callback(Result.failure(FlutterError("unsupported_platform", "VPN profile queries require iOS or macOS")))
    }

    override fun updateConfiguration(config: String?) {
        // Do nothing, this is iOS/macOS specific
    }

    override fun getCurrentState(): VpnManagerState {
        return vpnImpl.getCurrentState()
    }

    override fun exportLogs(): List<String> {
        return vpnImpl.exportLogs()
    }

    override fun clearLogs() {
        vpnImpl.clearLogs()
    }
}
