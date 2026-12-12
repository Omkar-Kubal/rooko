package com.heykakaa.rooko

import java.time.DayOfWeek

/** One recurring local-time pause window shared by the selected target apps. */
internal data class SleepRoutineSchedule(
    val enabled: Boolean,
    val targetAppIds: Set<String>,
    val weekdays: Set<DayOfWeek>,
    val startMinuteOfDay: Int,
    val endMinuteOfDay: Int,
    val schemaVersion: Int = CURRENT_SCHEMA_VERSION,
) {
    init {
        require(schemaVersion == CURRENT_SCHEMA_VERSION) { "Unsupported sleep routine schema" }
        require(targetAppIds.all { SupportedAppsNative.byId(it) != null }) {
            "Sleep routine targets must be supported app IDs"
        }
        require(startMinuteOfDay in 0 until MINUTES_PER_DAY) {
            "Start time must be within the local day"
        }
        require(endMinuteOfDay in 0 until MINUTES_PER_DAY) {
            "End time must be within the local day"
        }
        require(startMinuteOfDay != endMinuteOfDay) {
            "Start and end times must be different"
        }
        if (enabled) {
            require(targetAppIds.isNotEmpty()) { "An enabled routine needs at least one target" }
            require(weekdays.isNotEmpty()) { "An enabled routine needs at least one weekday" }
        }
    }

    companion object {
        const val CURRENT_SCHEMA_VERSION = 2
        const val MINUTES_PER_DAY = 24 * 60
        const val DEFAULT_START_MINUTE = 22 * 60
        const val DEFAULT_END_MINUTE = 6 * 60

        fun disabled(): SleepRoutineSchedule = SleepRoutineSchedule(
            enabled = false,
            targetAppIds = emptySet(),
            weekdays = emptySet(),
            startMinuteOfDay = DEFAULT_START_MINUTE,
            endMinuteOfDay = DEFAULT_END_MINUTE,
        )
    }
}
