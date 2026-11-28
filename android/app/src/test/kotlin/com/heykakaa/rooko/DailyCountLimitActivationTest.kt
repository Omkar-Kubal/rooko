package com.heykakaa.rooko

import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import java.time.LocalDate

class DailyCountLimitActivationTest {
    private val today = LocalDate.of(2026, 11, 28)
    private val state = DailyCountLimitState(DailyCountLimitConfig(true, 10), true, null)

    @Test
    fun `limit recognizes selected app with its own consent while sleep is off`() {
        assertTrue(DailyCountLimitActivationPolicy.shouldInspect(
            state, trackingConsent = true, selectedAppIds = setOf("instagram", "youtube"),
            foregroundAppId = "instagram", total = 10, today = today,
        ))
        assertTrue(DailyCountLimitActivationPolicy.shouldInspect(
            state, trackingConsent = true, selectedAppIds = setOf("instagram", "youtube"),
            foregroundAppId = "youtube", total = 10, today = today,
        ))
    }

    @Test
    fun `unloaded total and missing or revoked consent cannot inspect`() {
        assertFalse(DailyCountLimitActivationPolicy.shouldInspect(
            state, true, setOf("instagram"), "instagram", null, today,
        ))
        assertFalse(DailyCountLimitActivationPolicy.shouldInspect(
            state, false, setOf("instagram"), "instagram", 10, today,
        ))
        assertFalse(DailyCountLimitActivationPolicy.shouldInspect(
            state.copy(disclosureAccepted = false), true, setOf("instagram"), "instagram", 10, today,
        ))
    }

    @Test
    fun `unblock and app deselection stop recognition independently`() {
        assertFalse(DailyCountLimitActivationPolicy.shouldInspect(
            state.copy(unblockedDate = today), true, setOf("instagram"), "instagram", 10, today,
        ))
        assertFalse(DailyCountLimitActivationPolicy.shouldInspect(
            state, true, setOf("youtube"), "instagram", 10, today,
        ))
        assertFalse(DailyCountLimitActivationPolicy.shouldInspect(
            state, true, setOf("instagram"), "instagram", 9, today,
        ))
    }
}
