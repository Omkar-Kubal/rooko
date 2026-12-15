package com.heykakaa.rooko

import android.annotation.SuppressLint
import android.app.PendingIntent
import android.content.ComponentName
import android.content.Context
import android.os.Build
import android.service.quicksettings.Tile
import android.service.quicksettings.TileService

class PaymentPauseTileService : TileService() {
    override fun onStartListening() {
        super.onStartListening()
        render()
    }

    override fun onClick() {
        super.onClick()
        if (currentMode() == PaymentPauseTileMode.READY &&
            SelectedAppAccessibilityService.requestPaymentPause()
        ) {
            render()
            return
        }
        openDestination()
    }

    private fun currentMode(): PaymentPauseTileMode {
        val paused = SelectedAppAccessibilityService.isPaymentPaused(this)
        // A flag written while still connected means disableSelf() is in flight.
        return tileMode(SelectedAppAccessibilityService.isConnected() && !paused, paused)
    }

    private fun render() {
        val tile = qsTile ?: return
        when (currentMode()) {
            PaymentPauseTileMode.READY -> {
                tile.state = Tile.STATE_ACTIVE
                tile.label = LABEL_READY
                tile.subtitle = null
            }
            PaymentPauseTileMode.PAUSED -> {
                tile.state = Tile.STATE_INACTIVE
                tile.label = LABEL_PAUSED
                tile.subtitle = SUBTITLE_PAUSED
            }
            PaymentPauseTileMode.OFF -> {
                tile.state = Tile.STATE_INACTIVE
                tile.label = LABEL_OFF
                tile.subtitle = null
            }
        }
        tile.updateTile()
    }

    @SuppressLint("StartActivityAndCollapseDeprecated")
    private fun openDestination() {
        val intent = PaymentPauseDestination.intent(this)
        runCatching {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
                startActivityAndCollapse(
                    PendingIntent.getActivity(this, 0, intent, PendingIntent.FLAG_IMMUTABLE),
                )
            } else {
                @Suppress("DEPRECATION")
                startActivityAndCollapse(intent)
            }
        }
    }

    companion object {
        const val LABEL_READY = "Pause for payment"
        const val LABEL_PAUSED = "Rooko paused"
        const val SUBTITLE_PAUSED = "Tap to resume"
        const val LABEL_OFF = "Rooko off"

        fun requestRefresh(context: Context) {
            runCatching {
                requestListeningState(
                    context,
                    ComponentName(context, PaymentPauseTileService::class.java),
                )
            }
        }
    }
}
