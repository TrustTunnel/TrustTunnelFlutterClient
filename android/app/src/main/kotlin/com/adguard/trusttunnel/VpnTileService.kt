package com.adguard.trusttunnel

import android.app.ActivityManager
import android.app.PendingIntent
import android.content.Intent
import android.os.Build
import android.service.quicksettings.Tile
import android.service.quicksettings.TileService

class VpnTileService : TileService() {
    companion object {
        // Only System UI can bind this service. Never accept VPN commands from launcher intents.
        var requestedConnection: Boolean? = null
            private set
        var connectionActive: Boolean? = null
            set(value) {
                field = value
                listening?.refresh()
            }
        private var listening: VpnTileService? = null

        fun takeRequest(): Boolean? = requestedConnection.also { requestedConnection = null }
    }

    override fun onStartListening() {
        super.onStartListening()
        listening = this
        refresh()
    }

    override fun onStopListening() {
        listening = null
        super.onStopListening()
    }

    @Suppress("DEPRECATION")
    private fun isActive(): Boolean {
        // On cold start Flutter has not reported its state yet. Android exposes
        // our own running services even on versions that restrict this API.
        connectionActive?.let { return it }
        val manager = getSystemService(ActivityManager::class.java) ?: return false
        return manager.getRunningServices(Int.MAX_VALUE).any {
            it.service.className == "com.adguard.trusttunnel.VpnService"
        }
    }

    private fun refresh() {
        val tile = qsTile ?: return
        tile.state = if (isActive()) Tile.STATE_ACTIVE else Tile.STATE_INACTIVE
        tile.updateTile()
    }

    @Suppress("DEPRECATION")
    override fun onClick() {
        super.onClick()
        unlockAndRun {
            requestedConnection = !isActive()
            val intent = Intent(this, MainActivity::class.java)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
                startActivityAndCollapse(PendingIntent.getActivity(this, 0, intent, PendingIntent.FLAG_IMMUTABLE))
            } else {
                startActivityAndCollapse(intent)
            }
        }
    }
}
