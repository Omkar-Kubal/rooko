package com.heykakaa.rooko

import androidx.test.core.app.ApplicationProvider
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner

@RunWith(RobolectricTestRunner::class)
class ProEntitlementTest {
    private val context = ApplicationProvider.getApplicationContext<android.content.Context>()

    @Test
    fun storeStartsLockedAndReportsChanges() {
        val store = ProEntitlementStore(context)
        assertFalse(store.isActive())
        assertTrue(store.setActive(true))
        assertFalse(store.setActive(true))
        assertTrue(store.isActive())
        assertTrue(store.setActive(false))
        assertFalse(store.isActive())
    }

    @Test
    fun gateDisablesPausesWithoutChangingSavedValues() {
        val limit = DailyCountLimitState(
            config = DailyCountLimitConfig(enabled = true, limit = 120),
            disclosureAccepted = true,
        )
        val gated = ProFocusGate.dailyCountLimit(limit, proActive = false)
        assertFalse(gated.config.enabled)
        assertEquals(120, gated.config.limit)
        assertEquals(limit, ProFocusGate.dailyCountLimit(limit, proActive = true))
    }
}
