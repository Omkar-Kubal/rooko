package com.heykakaa.rooko

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context

/** Rooko's only notification: a quiet reminder while paused for a payment. */
class PaymentPauseNotifier(context: Context) : PaymentPauseReminder {
    private val context = context.applicationContext
    private val manager = this.context.getSystemService(NotificationManager::class.java)

    override fun post(): Boolean {
        val manager = manager ?: return false
        if (!manager.areNotificationsEnabled()) return false
        ensureChannel(manager)
        if (manager.getNotificationChannel(CHANNEL_ID)?.importance == NotificationManager.IMPORTANCE_NONE) {
            return false
        }
        return runCatching {
            manager.notify(NOTIFICATION_ID, build())
            true
        }.getOrDefault(false)
    }

    override fun cancel() {
        manager?.cancel(NOTIFICATION_ID)
    }

    internal fun build(): Notification {
        val pendingIntent = PendingIntent.getActivity(
            context,
            NOTIFICATION_ID,
            PaymentPauseDestination.intent(context),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
        return Notification.Builder(context, CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_stat_rooko)
            .setContentTitle(TITLE)
            .setContentText(TEXT)
            .setContentIntent(pendingIntent)
            .addAction(Notification.Action.Builder(null, ACTION_LABEL, pendingIntent).build())
            .setOnlyAlertOnce(true)
            .setAutoCancel(false)
            .setShowWhen(false)
            .setCategory(Notification.CATEGORY_REMINDER)
            .build()
    }

    private fun ensureChannel(manager: NotificationManager) {
        if (manager.getNotificationChannel(CHANNEL_ID) != null) return
        manager.createNotificationChannel(
            NotificationChannel(CHANNEL_ID, CHANNEL_NAME, NotificationManager.IMPORTANCE_LOW),
        )
    }

    companion object {
        const val CHANNEL_ID = "payment_pause"
        const val CHANNEL_NAME = "Payment pause"
        const val NOTIFICATION_ID = 4101
        const val TITLE = "Rooko is paused"
        const val TEXT = "Turn it back on after your payment"
        const val ACTION_LABEL = "Turn back on"
    }
}
