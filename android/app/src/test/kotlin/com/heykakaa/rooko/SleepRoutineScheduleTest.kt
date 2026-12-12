package com.heykakaa.rooko

import java.time.DayOfWeek
import java.time.LocalDate
import java.time.LocalDateTime
import java.time.ZoneId
import java.time.ZonedDateTime
import org.junit.Assert.assertEquals
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Test

class SleepRoutineScheduleTest {
    private val zone = ZoneId.of("America/New_York")

    @Test
    fun `same-day window includes its start and excludes its end`() {
        val schedule = schedule(
            weekdays = setOf(DayOfWeek.MONDAY),
            start = minute(22),
            end = minute(23),
        )

        assertTrue(
            SleepRoutineScheduleEvaluator.evaluate(
                schedule,
                at("2026-11-23T22:00:00-05:00"),
                "instagram",
            ) is SleepRoutineDecision.Active,
        )
        assertTrue(
            SleepRoutineScheduleEvaluator.evaluate(
                schedule,
                at("2026-11-23T23:00:00-05:00"),
                "instagram",
            ) is SleepRoutineDecision.OutsideWindow,
        )
    }

    @Test
    fun `unselected weekday is outside its window`() {
        val schedule = schedule(
            weekdays = setOf(DayOfWeek.MONDAY),
            start = minute(22),
            end = minute(23),
        )

        assertTrue(
            SleepRoutineScheduleEvaluator.evaluate(
                schedule,
                at("2026-11-24T22:30:00-05:00"),
                "instagram",
            ) is SleepRoutineDecision.OutsideWindow,
        )
    }

    @Test
    fun `overnight interval belongs to the weekday on which it starts`() {
        val schedule = schedule(
            weekdays = setOf(DayOfWeek.MONDAY),
            start = minute(22),
            end = minute(6),
        )

        assertTrue(
            SleepRoutineScheduleEvaluator.evaluate(
                schedule,
                at("2026-11-24T02:00:00-05:00"),
                "instagram",
            ) is SleepRoutineDecision.Active,
        )
        assertTrue(
            SleepRoutineScheduleEvaluator.evaluate(
                schedule,
                at("2026-11-24T06:00:00-05:00"),
                "instagram",
            ) is SleepRoutineDecision.OutsideWindow,
        )
        assertTrue(
            SleepRoutineScheduleEvaluator.evaluate(
                schedule,
                at("2026-11-24T02:00:00-05:00"),
                "youtube",
            ) is SleepRoutineDecision.Inactive,
        )
    }

    @Test
    fun `equal start and end times are rejected`() {
        assertThrows(IllegalArgumentException::class.java) {
            schedule(
                weekdays = setOf(DayOfWeek.MONDAY),
                start = minute(22),
                end = minute(22),
            )
        }
    }

    @Test
    fun `only supported target app ids are accepted`() {
        assertThrows(IllegalArgumentException::class.java) {
            SleepRoutineSchedule(
                enabled = true,
                targetAppIds = setOf("com.example.app"),
                weekdays = setOf(DayOfWeek.MONDAY),
                startMinuteOfDay = minute(22),
                endMinuteOfDay = minute(6),
            )
        }
    }

    @Test
    fun `canceling the current occurrence skips only that occurrence`() {
        val now = at("2026-11-23T22:30:00-05:00")
        val schedule = schedule(
            weekdays = setOf(DayOfWeek.MONDAY),
            start = minute(22),
            end = minute(23),
        )

        assertEquals(
            SleepRoutineDecision.Cancelled(LocalDate.parse("2026-11-23")),
            SleepRoutineScheduleEvaluator.evaluate(
                schedule,
                now,
                "instagram",
                cancelledOccurrenceStartDates = setOf(LocalDate.parse("2026-11-23")),
            ),
        )
        assertEquals(
            SleepRoutineDecision.Active(
                until = at("2026-11-23T23:00:00-05:00"),
                occurrenceStartDate = LocalDate.parse("2026-11-23"),
            ),
            SleepRoutineScheduleEvaluator.evaluate(schedule, now, "instagram"),
        )
    }

    @Test
    fun `spring forward gap starts at the first valid local time`() {
        val schedule = schedule(
            weekdays = setOf(DayOfWeek.SUNDAY),
            start = minute(2, 30),
            end = minute(4),
        )

        assertTrue(
            SleepRoutineScheduleEvaluator.evaluate(
                schedule,
                at("2026-03-08T01:59:00-05:00"),
                "instagram",
            ) is SleepRoutineDecision.OutsideWindow,
        )
        assertEquals(
            SleepRoutineDecision.Active(
                until = at("2026-03-08T04:00:00-04:00"),
                occurrenceStartDate = LocalDate.parse("2026-03-08"),
            ),
            SleepRoutineScheduleEvaluator.evaluate(
                schedule,
                at("2026-03-08T03:00:00-04:00"),
                "instagram",
            ),
        )
    }

    @Test
    fun `fall back overlap uses earlier start and later end offsets`() {
        val schedule = schedule(
            weekdays = setOf(DayOfWeek.SUNDAY),
            start = minute(1, 30),
            end = minute(1, 45),
        )
        val firstPass = ZonedDateTime.ofLocal(
            LocalDateTime.parse("2026-11-01T01:40:00"),
            zone,
            zone.rules.getValidOffsets(LocalDateTime.parse("2026-11-01T01:40:00")).first(),
        )
        val secondPassEnd = ZonedDateTime.ofLocal(
            LocalDateTime.parse("2026-11-01T01:45:00"),
            zone,
            zone.rules.getValidOffsets(LocalDateTime.parse("2026-11-01T01:45:00")).last(),
        )

        assertEquals(
            SleepRoutineDecision.Active(
                until = secondPassEnd,
                occurrenceStartDate = LocalDate.parse("2026-11-01"),
            ),
            SleepRoutineScheduleEvaluator.evaluate(schedule, firstPass, "instagram"),
        )
        assertEquals(
            SleepRoutineDecision.OutsideWindow,
            SleepRoutineScheduleEvaluator.evaluate(schedule, secondPassEnd, "instagram"),
        )
    }

    @Test
    fun `next window preview advances to the next selected weekday`() {
        val schedule = schedule(
            weekdays = setOf(DayOfWeek.MONDAY),
            start = minute(22),
            end = minute(6),
        )

        assertEquals(
            SleepRoutineWindow(
                startsAt = at("2026-11-30T22:00:00-05:00"),
                endsAt = at("2026-12-01T06:00:00-05:00"),
            ),
            SleepRoutineScheduleEvaluator.nextWindow(
                schedule,
                at("2026-11-24T09:00:00-05:00"),
            ),
        )
    }

    @Test
    fun `disabled schedule never activates`() {
        val schedule = SleepRoutineSchedule.disabled()

        assertEquals(
            SleepRoutineDecision.Inactive,
            SleepRoutineScheduleEvaluator.evaluate(
                schedule,
                at("2026-11-23T22:30:00-05:00"),
                "instagram",
            ),
        )
    }

    private fun schedule(
        weekdays: Set<DayOfWeek>,
        start: Int,
        end: Int,
    ) = SleepRoutineSchedule(
        enabled = true,
        targetAppIds = setOf("instagram"),
        weekdays = weekdays,
        startMinuteOfDay = start,
        endMinuteOfDay = end,
    )

    private fun at(value: String) = ZonedDateTime.parse(value).withZoneSameInstant(zone)

    private fun minute(hour: Int, minute: Int = 0) = hour * 60 + minute
}
