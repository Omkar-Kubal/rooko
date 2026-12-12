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
}
