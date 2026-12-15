package com.heykakaa.rooko

import android.app.Notification
import android.app.NotificationManager
import android.content.Context
import androidx.test.core.app.ApplicationProvider
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [35])
class PaymentPauseNotifierTest {
    private val context = ApplicationProvider.getApplicationContext<Context>()
    private val manager = context.getSystemService(NotificationManager::class.java)

    @Test
    fun postReturnsFalseWhenNotificationsDisabled() {
        shadowOf(manager).setNotificationsEnabled(false)
        assertFalse(PaymentPauseNotifier(context).post())
        assertEquals(0, shadowOf(manager).allNotifications.size)
    }

    @Test
    fun postShowsOneLowImportanceNotificationAndCancelClears() {
        shadowOf(manager).setNotificationsEnabled(true)
        val notifier = PaymentPauseNotifier(context)
        assertTrue(notifier.post())
        assertTrue(notifier.post())
        assertEquals(1, shadowOf(manager).allNotifications.size)
        assertEquals(
            NotificationManager.IMPORTANCE_LOW,
            manager.getNotificationChannel(PaymentPauseNotifier.CHANNEL_ID).importance,
        )
        notifier.cancel()
        assertEquals(0, shadowOf(manager).allNotifications.size)
    }

    @Test
    fun notificationCopyMatchesSpec() {
        val notification = PaymentPauseNotifier(context).build()
        val extras = notification.extras
        assertEquals("Rooko is paused", extras.getString(Notification.EXTRA_TITLE))
        assertEquals("Turn it back on after your payment", extras.getString(Notification.EXTRA_TEXT))
        assertEquals("Turn back on", notification.actions.single().title)
    }
}
