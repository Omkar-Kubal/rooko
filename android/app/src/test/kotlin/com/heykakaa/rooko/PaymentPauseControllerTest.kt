package com.heykakaa.rooko

import android.content.Context
import androidx.test.core.app.ApplicationProvider
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [35])
class PaymentPauseControllerTest {
    private val calls = mutableListOf<String>()
    private lateinit var store: PaymentPauseStore

    private inner class FakeReminder(private val posts: Boolean) : PaymentPauseReminder {
        override fun post(): Boolean { calls += "post"; return posts }
        override fun cancel() { calls += "cancel" }
    }

    @Before
    fun setUp() {
        val preferences = ApplicationProvider.getApplicationContext<Context>().getSharedPreferences(
            SelectedAppAccessibilityService.TRACKING_PREFERENCES,
            Context.MODE_PRIVATE,
        )
        preferences.edit().clear().commit()
        store = PaymentPauseStore(preferences)
    }

    private fun controller(posts: Boolean = true) = PaymentPauseController(
        store = store,
        reminder = FakeReminder(posts),
        clock = { 42L },
        teardown = { calls += if (store.isPaused) "teardown(paused)" else "teardown" },
        disable = { calls += "disable" },
    )

    @Test
    fun pauseOrder() {
        assertTrue(controller().pause())
        assertEquals(listOf("teardown(paused)", "post", "disable"), calls)
        assertEquals(42L, store.startedAtMillis)
    }

    @Test
    fun pauseWritesFlagEvenIfReminderFails() {
        controller(posts = false).pause()
        assertTrue(store.isPaused)
        assertTrue("disable" in calls)
    }

    @Test
    fun secondPauseWithoutServiceIsNoOp() {
        assertFalse(SelectedAppAccessibilityService.requestPaymentPause())
        assertFalse(store.isPaused)
    }

    @Test
    fun connectClearsFlagAndCancelsReminder() {
        store.markPaused(1L)
        controller().onServiceConnected()
        assertFalse(store.isPaused)
        assertEquals(listOf("cancel"), calls)
    }
}
