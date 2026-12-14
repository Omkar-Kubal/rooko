package com.heykakaa.rooko

import android.content.Context
import android.content.SharedPreferences
import androidx.test.core.app.ApplicationProvider
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [35])
class PaymentPauseStoreTest {
    private lateinit var preferences: SharedPreferences
    private lateinit var store: PaymentPauseStore

    @Before
    fun setUp() {
        preferences = ApplicationProvider.getApplicationContext<Context>().getSharedPreferences(
            SelectedAppAccessibilityService.TRACKING_PREFERENCES,
            Context.MODE_PRIVATE,
        )
        preferences.edit().clear().commit()
        store = PaymentPauseStore(preferences)
    }

    @Test
    fun markPausedSetsFlagAndTime() {
        store.markPaused(1_000L)
        assertTrue(store.isPaused)
        assertEquals(1_000L, store.startedAtMillis)
    }

    @Test
    fun connectClearsStaleFlag() {
        store.markPaused(1_000L)
        store.clear()
        assertFalse(store.isPaused)
        assertNull(store.startedAtMillis)
    }

    @Test
    fun externalDisableShowsNoPausedState() {
        assertFalse(store.isPaused)
        assertNull(store.startedAtMillis)
    }

    @Test
    fun corruptValueReadsNotPaused() {
        preferences.edit()
            .putString(PaymentPauseStore.PAYMENT_PAUSE_ACTIVE_KEY, "yes")
            .putString(PaymentPauseStore.PAYMENT_PAUSE_STARTED_AT_KEY, "x")
            .commit()
        assertFalse(store.isPaused)
        assertNull(store.startedAtMillis)
    }
}
