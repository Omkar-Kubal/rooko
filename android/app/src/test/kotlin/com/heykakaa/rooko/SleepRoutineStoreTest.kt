package com.heykakaa.rooko

import android.content.Context
import androidx.test.core.app.ApplicationProvider
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config
import java.time.DayOfWeek
import java.time.ZonedDateTime

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [35])
class SleepRoutineStoreTest {
    private val context = ApplicationProvider.getApplicationContext<Context>()
    private lateinit var store: SleepRoutineStore

    @Before
    fun setUp() {
        context.getSharedPreferences(SleepRoutineStore.PREFERENCES_NAME, Context.MODE_PRIVATE)
            .edit().clear().commit()
        context.getSharedPreferences(
            SelectedAppAccessibilityService.TRACKING_PREFERENCES,
            Context.MODE_PRIVATE,
        ).edit().clear().commit()
        store = SleepRoutineStore(context)
    }

    @After
    fun tearDown() {
        context.getSharedPreferences(SleepRoutineStore.PREFERENCES_NAME, Context.MODE_PRIVATE)
            .edit().clear().commit()
    }

    @Test
    fun `new install starts disabled with consent separate from tracking`() {
        val state = store.load()

        assertEquals(SleepRoutineSchedule.disabled(), state.schedule)
        assertFalse(state.disclosureAccepted)
        assertFalse(
            context.getSharedPreferences(
                SelectedAppAccessibilityService.TRACKING_PREFERENCES,
                Context.MODE_PRIVATE,
            ).getBoolean(SelectedAppAccessibilityService.CONSENT_ACKNOWLEDGED_KEY, false),
        )
    }

    @Test
    fun `valid schedules persist locally and round trip`() {
        val schedule = SleepRoutineSchedule(
            enabled = false,
            targetAppIds = setOf("instagram", "youtube"),
            weekdays = setOf(DayOfWeek.MONDAY, DayOfWeek.FRIDAY),
            startMinuteOfDay = 22 * 60,
            endMinuteOfDay = 6 * 60,
        )

        store.saveSchedule(schedule)

        assertEquals(schedule, store.load().schedule)
        assertTrue(
            context.getSharedPreferences(SleepRoutineStore.PREFERENCES_NAME, Context.MODE_PRIVATE)
                .contains(SleepRoutineStore.SCHEDULE_KEY),
        )
        assertFalse(
            context.getSharedPreferences(
                SelectedAppAccessibilityService.TRACKING_PREFERENCES,
                Context.MODE_PRIVATE,
            ).contains(SleepRoutineStore.SCHEDULE_KEY),
        )
    }

    @Test
    fun `unsupported stored schema fails closed to disabled`() {
        context.getSharedPreferences(SleepRoutineStore.PREFERENCES_NAME, Context.MODE_PRIVATE)
            .edit()
            .putString(SleepRoutineStore.SCHEDULE_KEY, """{"schemaVersion":999,"enabled":true}""")
            .commit()

        assertEquals(SleepRoutineSchedule.disabled(), store.load().schedule)
    }

    @Test
    fun `declining separate disclosure disables a saved enabled schedule`() {
        store.setDisclosureConsent(true)
        store.saveSchedule(
            SleepRoutineSchedule(
                enabled = false,
                targetAppIds = setOf("instagram"),
                weekdays = setOf(DayOfWeek.MONDAY),
                startMinuteOfDay = 22 * 60,
                endMinuteOfDay = 6 * 60,
            ),
        )
        store.setEnabled(true)
        assertTrue(store.load().schedule.enabled)

        store.setDisclosureConsent(false)

        assertFalse(store.load().disclosureAccepted)
        assertFalse(store.load().schedule.enabled)
    }
    private fun scheduleAroundNow(enabled: Boolean): SleepRoutineSchedule {
        val now = ZonedDateTime.now()
        val minute = now.hour * 60 + now.minute
        return SleepRoutineSchedule(
            enabled = enabled,
            targetAppIds = setOf("instagram"),
            weekdays = DayOfWeek.values().toSet(),
            startMinuteOfDay = (minute - 30 + 1440) % 1440,
            endMinuteOfDay = (minute + 30) % 1440,
        )
    }

    private fun cancelNow() {
        store.setDisclosureConsent(true)
        store.saveSchedule(scheduleAroundNow(enabled = true))
        assertTrue(store.cancelCurrentOccurrence() != null)
        assertTrue(store.load().cancelledOccurrenceStartDates.isNotEmpty())
    }

    @Test
    fun `turning the routine off and on again clears a canceled night`() {
        cancelNow()

        store.setEnabled(false)
        assertTrue(store.load().cancelledOccurrenceStartDates.isNotEmpty())
        store.setEnabled(true)

        assertTrue(store.load().cancelledOccurrenceStartDates.isEmpty())
    }

    @Test
    fun `saving a disabled routine as enabled clears a canceled night`() {
        cancelNow()
        store.setEnabled(false)

        store.saveSchedule(scheduleAroundNow(enabled = true))

        assertTrue(store.load().cancelledOccurrenceStartDates.isEmpty())
    }

    @Test
    fun `editing an enabled routine keeps a still-valid canceled night`() {
        cancelNow()

        store.saveSchedule(scheduleAroundNow(enabled = true).copy(targetAppIds = setOf("instagram", "youtube")))
        store.setEnabled(true)

        assertTrue(store.load().cancelledOccurrenceStartDates.isNotEmpty())
    }
}
