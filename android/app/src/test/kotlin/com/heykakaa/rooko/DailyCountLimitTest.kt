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
import java.time.LocalDate
import java.time.Instant
import java.time.ZoneId

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [35])
class DailyCountLimitTest {
    private val context = ApplicationProvider.getApplicationContext<Context>()
    private val today = LocalDate.of(2026, 11, 28)

    @Before
    fun reset() {
        context.getSharedPreferences(DailyCountLimitStore.PREFERENCES_NAME, Context.MODE_PRIVATE)
            .edit().clear().commit()
    }

    @Test
    fun `threshold uses the exact combined count and an unloaded total is unavailable`() {
        val state = DailyCountLimitState(DailyCountLimitConfig(true, 100), true, null)
        assertEquals(DailyCountLimitDecision.Unavailable,
            DailyCountLimitEvaluator.evaluate(state, null, today))
        assertEquals(DailyCountLimitDecision.Below(1),
            DailyCountLimitEvaluator.evaluate(state, 99, today))
        assertEquals(DailyCountLimitDecision.Reached,
            DailyCountLimitEvaluator.evaluate(state, 100, today))
        assertEquals(DailyCountLimitDecision.Reached,
            DailyCountLimitEvaluator.evaluate(state, 101, today))
    }

    @Test
    fun `unblock applies only to its local date and editing changes the decision immediately`() {
        val reached = DailyCountLimitState(DailyCountLimitConfig(true, 100), true, today)
        assertEquals(DailyCountLimitDecision.Unblocked,
            DailyCountLimitEvaluator.evaluate(reached, 120, today))
        assertEquals(DailyCountLimitDecision.Reached,
            DailyCountLimitEvaluator.evaluate(reached, 120, today.plusDays(1)))
        assertEquals(DailyCountLimitDecision.Below(10),
            DailyCountLimitEvaluator.evaluate(reached.copy(config = DailyCountLimitConfig(true, 130)), 120, today.plusDays(1)))
        assertEquals(DailyCountLimitDecision.Off,
            DailyCountLimitEvaluator.evaluate(reached.copy(config = DailyCountLimitConfig(false, 100)), 120, today))
    }

    @Test
    fun `unblock follows the device local date when the timezone changes`() {
        val instant = Instant.parse("2026-11-28T20:00:00Z")
        val state = DailyCountLimitState(DailyCountLimitConfig(true, 10), true,
            LocalDate.of(2026, 11, 28))
        val losAngelesDate = instant.atZone(ZoneId.of("America/Los_Angeles")).toLocalDate()
        val kolkataDate = instant.atZone(ZoneId.of("Asia/Kolkata")).toLocalDate()
        assertEquals(DailyCountLimitDecision.Unblocked,
            DailyCountLimitEvaluator.evaluate(state, 10, losAngelesDate))
        assertEquals(DailyCountLimitDecision.Reached,
            DailyCountLimitEvaluator.evaluate(state, 10, kolkataDate))
    }

    @Test
    fun `unblock survives westward travel but not a clock moved far back`() {
        val state = DailyCountLimitState(DailyCountLimitConfig(true, 10), true, today)
        assertEquals(DailyCountLimitDecision.Unblocked,
            DailyCountLimitEvaluator.evaluate(state, 10, today.minusDays(1)))
        assertEquals(DailyCountLimitDecision.Reached,
            DailyCountLimitEvaluator.evaluate(state, 10, today.minusDays(2)))
        assertEquals(DailyCountLimitDecision.Reached,
            DailyCountLimitEvaluator.evaluate(state, 10, today.plusDays(1)))
    }

    @Test
    fun `corrupt limit keeps consent and unblocked date but turns the limit off`() {
        context.getSharedPreferences(DailyCountLimitStore.PREFERENCES_NAME, Context.MODE_PRIVATE)
            .edit().putBoolean("enabled", true).putInt("limit", 105)
            .putBoolean("disclosure_accepted", true)
            .putString("unblocked_date", today.toString()).commit()
        val state = DailyCountLimitStore(context).load()
        assertFalse(state.config.enabled)
        assertEquals(100, state.config.limit)
        assertTrue(state.disclosureAccepted)
        assertEquals(today, state.unblockedDate)
    }

    @Test
    fun `corrupt unblocked date and wrong value types drop only that field`() {
        context.getSharedPreferences(DailyCountLimitStore.PREFERENCES_NAME, Context.MODE_PRIVATE)
            .edit().putBoolean("enabled", true).putInt("limit", 50)
            .putBoolean("disclosure_accepted", true)
            .putString("unblocked_date", "not-a-date").commit()
        val state = DailyCountLimitStore(context).load()
        assertEquals(DailyCountLimitConfig(true, 50), state.config)
        assertEquals(null, state.unblockedDate)

        context.getSharedPreferences(DailyCountLimitStore.PREFERENCES_NAME, Context.MODE_PRIVATE)
            .edit().putString("limit", "50").commit()
        val typed = DailyCountLimitStore(context).load()
        assertFalse(typed.config.enabled)
        assertTrue(typed.disclosureAccepted)
    }

    @Test
    fun `store starts off and consent is separate from tracking and sleep`() {
        val store = DailyCountLimitStore(context)
        val state = store.load()
        assertFalse(state.config.enabled)
        assertEquals(100, state.config.limit)
        assertFalse(state.disclosureAccepted)
        assertFalse(context.getSharedPreferences(SleepRoutineStore.PREFERENCES_NAME,
            Context.MODE_PRIVATE).contains("daily_count_limit"))
    }

    @Test
    fun `store saves a valid limit and clears enabled when consent is revoked`() {
        val store = DailyCountLimitStore(context)
        store.setDisclosureConsent(true)
        store.saveConfig(DailyCountLimitConfig(true, 50))
        assertEquals(DailyCountLimitConfig(true, 50), store.load().config)
        store.unblockForToday(today)
        assertEquals(today, store.load().unblockedDate)
        store.setDisclosureConsent(false)
        assertFalse(store.load().config.enabled)
        assertFalse(store.load().disclosureAccepted)
    }

    @Test
    fun `invalid preferences fail closed and legacy limit values are ignored`() {
        val prefs = context.getSharedPreferences(DailyCountLimitStore.PREFERENCES_NAME,
            Context.MODE_PRIVATE)
        prefs.edit().putBoolean("enabled", true).putInt("limit", 7)
            .putBoolean("disclosure_accepted", true).commit()
        val tracking = context.getSharedPreferences(
            SelectedAppAccessibilityService.TRACKING_PREFERENCES, Context.MODE_PRIVATE)
        tracking.edit().putInt("daily_limit", 10).commit()
        assertFalse(DailyCountLimitStore(context).load().config.enabled)
        assertEquals(100, DailyCountLimitStore(context).load().config.limit)
        assertTrue(tracking.contains("daily_limit"))
    }
}
