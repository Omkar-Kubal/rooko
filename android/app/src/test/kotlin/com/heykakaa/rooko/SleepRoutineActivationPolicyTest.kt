package com.heykakaa.rooko

import java.time.DayOfWeek
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class SleepRoutineActivationPolicyTest {
    @Test
    fun `sleep only consent monitors targets without enabling counts or observed time`() {
        val result = SleepRoutineActivationPolicy.resolve(
            selectedCountAppIds = setOf("youtube"),
            trackingConsent = false,
            schedule = schedule(targets = setOf("instagram")),
            sleepDisclosureAccepted = true,
        )

        assertEquals(setOf("instagram"), result.monitoredAppIds)
        assertTrue(result.countAppIds.isEmpty())
        assertFalse(result.observedTimeEnabled)
    }

    @Test
    fun `declined sleep disclosure does not add sleep targets to monitored apps`() {
        val result = SleepRoutineActivationPolicy.resolve(
            selectedCountAppIds = emptySet(),
            trackingConsent = false,
            schedule = schedule(targets = setOf("instagram")),
            sleepDisclosureAccepted = false,
        )

        assertTrue(result.monitoredAppIds.isEmpty())
        assertTrue(result.countAppIds.isEmpty())
        assertFalse(result.observedTimeEnabled)
    }

    @Test
    fun `count targets stay independent from additional sleep targets`() {
        val result = SleepRoutineActivationPolicy.resolve(
            selectedCountAppIds = setOf("youtube"),
            trackingConsent = true,
            schedule = schedule(targets = setOf("instagram")),
            sleepDisclosureAccepted = true,
        )

        assertEquals(setOf("instagram", "youtube"), result.monitoredAppIds)
        assertEquals(setOf("youtube"), result.countAppIds)
        assertTrue(result.observedTimeEnabled)
    }

    private fun schedule(targets: Set<String>) = SleepRoutineSchedule(
        enabled = true,
        targetAppIds = targets,
        weekdays = setOf(DayOfWeek.MONDAY),
        startMinuteOfDay = 22 * 60,
        endMinuteOfDay = 6 * 60,
    )
}
