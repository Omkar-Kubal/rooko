package com.heykakaa.rooko

import java.time.DayOfWeek
import java.time.LocalDate
import java.time.LocalDateTime
import java.time.LocalTime
import java.time.ZoneId
import java.time.ZonedDateTime

internal sealed interface SleepRoutineDecision {
    data object Inactive : SleepRoutineDecision
    data object OutsideWindow : SleepRoutineDecision
    data class Cancelled(val occurrenceStartDate: LocalDate) : SleepRoutineDecision
    data class Active(
        val until: ZonedDateTime,
        val occurrenceStartDate: LocalDate,
    ) : SleepRoutineDecision
}

internal data class SleepRoutineWindow(
    val startsAt: ZonedDateTime,
    val endsAt: ZonedDateTime,
) {
    val startDate: LocalDate get() = startsAt.toLocalDate()
}

/** Pure schedule evaluation; callers provide the current local zone and time explicitly. */
internal object SleepRoutineScheduleEvaluator {
    fun evaluate(
        schedule: SleepRoutineSchedule,
        now: ZonedDateTime,
        appId: String,
        cancelledOccurrenceStartDates: Set<LocalDate> = emptySet(),
    ): SleepRoutineDecision {
        if (!schedule.enabled || appId !in schedule.targetAppIds) {
            return SleepRoutineDecision.Inactive
        }

        val activeWindow = currentWindow(schedule, now)
            ?: return SleepRoutineDecision.OutsideWindow
        if (activeWindow.startDate in cancelledOccurrenceStartDates) {
            return SleepRoutineDecision.Cancelled(activeWindow.startDate)
        }
        return SleepRoutineDecision.Active(
            until = activeWindow.endsAt,
            occurrenceStartDate = activeWindow.startDate,
        )
    }

    /** Returns the current window or the next non-cancelled scheduled window for preview. */
    fun nextWindow(
        schedule: SleepRoutineSchedule,
        now: ZonedDateTime,
        cancelledOccurrenceStartDates: Set<LocalDate> = emptySet(),
    ): SleepRoutineWindow? {
        if (schedule.weekdays.isEmpty()) return null
        val today = now.toLocalDate()
        return (-1L..14L)
            .asSequence()
            .mapNotNull { offset -> windowFor(schedule, today.plusDays(offset), now.zone) }
            .firstOrNull { window ->
                window.endsAt.isAfter(now) &&
                    window.startDate !in cancelledOccurrenceStartDates
            }
    }

    /** The next start or end boundary, including the end of a canceled active window. */
    fun nextBoundary(schedule: SleepRoutineSchedule, now: ZonedDateTime): ZonedDateTime? {
        if (!schedule.enabled || schedule.weekdays.isEmpty()) return null
        val current = currentWindow(schedule, now)
        if (current != null) return current.endsAt

        val today = now.toLocalDate()
        return (0L..8L)
            .asSequence()
            .mapNotNull { offset -> windowFor(schedule, today.plusDays(offset), now.zone) }
            .map { it.startsAt }
            .filter { it.isAfter(now) }
            .minOrNull()
    }

    fun currentWindow(schedule: SleepRoutineSchedule, now: ZonedDateTime): SleepRoutineWindow? {
        val today = now.toLocalDate()
        return sequenceOf(today.minusDays(1), today)
            .mapNotNull { startDate -> windowFor(schedule, startDate, now.zone) }
            .firstOrNull { window ->
                !now.isBefore(window.startsAt) && now.isBefore(window.endsAt)
            }
    }

    fun windowForStartDate(
        schedule: SleepRoutineSchedule,
        startDate: LocalDate,
        zone: ZoneId,
    ): SleepRoutineWindow? = windowFor(schedule, startDate, zone)

    private fun windowFor(
        schedule: SleepRoutineSchedule,
        startDate: LocalDate,
        zone: ZoneId,
    ): SleepRoutineWindow? {
        if (startDate.dayOfWeek !in schedule.weekdays) return null
        val startLocal = startDate.atTime(schedule.startMinuteOfDay.toLocalTime())
        val endsNextDay = schedule.endMinuteOfDay < schedule.startMinuteOfDay
        val endDate = if (endsNextDay) startDate.plusDays(1) else startDate
        val endLocal = endDate.atTime(schedule.endMinuteOfDay.toLocalTime())
        return SleepRoutineWindow(
            startsAt = resolveBoundary(startLocal, zone, isStart = true),
            endsAt = resolveBoundary(endLocal, zone, isStart = false),
        )
    }

    private fun resolveBoundary(
        localDateTime: LocalDateTime,
        zone: ZoneId,
        isStart: Boolean,
    ): ZonedDateTime {
        val rules = zone.rules
        val offsets = rules.getValidOffsets(localDateTime)
        return when (offsets.size) {
            0 -> {
                val transition = requireNotNull(rules.getTransition(localDateTime))
                transition.dateTimeAfter.atZone(zone)
            }
            1 -> ZonedDateTime.ofLocal(localDateTime, zone, offsets.first())
            else -> ZonedDateTime.ofLocal(
                localDateTime,
                zone,
                if (isStart) offsets.first() else offsets.last(),
            )
        }
    }

    private fun Int.toLocalTime(): LocalTime = LocalTime.of(this / 60, this % 60)
}
