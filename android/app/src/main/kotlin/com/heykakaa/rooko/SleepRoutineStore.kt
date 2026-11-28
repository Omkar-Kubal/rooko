package com.heykakaa.rooko

import android.content.Context
import org.json.JSONArray
import org.json.JSONObject
import java.time.DayOfWeek
import java.time.LocalDate
import java.time.ZoneId
import java.time.ZonedDateTime

internal data class SleepRoutineState(
    val schedule: SleepRoutineSchedule,
    val disclosureAccepted: Boolean,
    val cancelledOccurrenceStartDates: Set<LocalDate>,
)

/** Local-only Sleep Routine preferences. It is intentionally separate from tracking preferences. */
internal class SleepRoutineStore(context: Context) {
    private val preferences = context.getSharedPreferences(PREFERENCES_NAME, Context.MODE_PRIVATE)

    @Synchronized
    fun load(now: ZonedDateTime = ZonedDateTime.now()): SleepRoutineState {
        val schedule = decodeSchedule(preferences.getString(SCHEDULE_KEY, null))
        val disclosureAccepted = preferences.getBoolean(DISCLOSURE_ACCEPTED_KEY, false)
        val storedDates = decodeDates(preferences.getStringSet(CANCELLED_OCCURRENCES_KEY, emptySet()))
        val retainedDates = storedDates.filterTo(mutableSetOf()) { startDate ->
            val window = SleepRoutineScheduleEvaluator.windowForStartDate(
                schedule,
                startDate,
                now.zone,
            )
            window != null && window.endsAt.isAfter(now)
        }
        if (storedDates != retainedDates) {
            preferences.edit()
                .putStringSet(CANCELLED_OCCURRENCES_KEY, retainedDates.mapTo(mutableSetOf()) { it.toString() })
                .commit()
        }
        return SleepRoutineState(schedule, disclosureAccepted, retainedDates)
    }

    @Synchronized
    fun saveSchedule(schedule: SleepRoutineSchedule) {
        val previous = load()
        val editor = preferences.edit().putString(SCHEDULE_KEY, encodeSchedule(schedule))
        if (schedule.enabled && !previous.schedule.enabled) clearCancellations(editor)
        check(editor.commit()) {
            "Sleep Routine schedule could not be saved"
        }
    }

    @Synchronized
    fun setDisclosureConsent(accepted: Boolean) {
        val editor = preferences.edit().putBoolean(DISCLOSURE_ACCEPTED_KEY, accepted)
        if (!accepted) {
            val schedule = load().schedule.copy(enabled = false)
            editor.putString(SCHEDULE_KEY, encodeSchedule(schedule))
        }
        check(editor.commit()) { "Sleep Routine consent could not be saved" }
    }

    @Synchronized
    fun setEnabled(enabled: Boolean) {
        val state = load()
        require(!enabled || state.disclosureAccepted) {
            "Sleep Routine disclosure must be accepted before enabling"
        }
        val updated = state.schedule.copy(enabled = enabled)
        val editor = preferences.edit().putString(SCHEDULE_KEY, encodeSchedule(updated))
        if (enabled && !state.schedule.enabled) clearCancellations(editor)
        check(editor.commit()) {
            "Sleep Routine state could not be saved"
        }
    }

    /**
     * Turning the routine back on is an explicit request to enforce it, so it clears any
     * canceled night. Edits to an already-enabled schedule keep still-valid cancellations.
     */
    private fun clearCancellations(editor: android.content.SharedPreferences.Editor) {
        editor.remove(CANCELLED_OCCURRENCES_KEY)
    }

    /** Cancels only the active occurrence, identified by its local schedule start date. */
    @Synchronized
    fun cancelCurrentOccurrence(now: ZonedDateTime = ZonedDateTime.now()): LocalDate? {
        val state = load(now)
        val active = SleepRoutineScheduleEvaluator.currentWindow(state.schedule, now) ?: return null
        if (!state.schedule.enabled || active.startDate in state.cancelledOccurrenceStartDates) return null
        val updatedDates = state.cancelledOccurrenceStartDates + active.startDate
        val saved = preferences.edit()
            .putStringSet(CANCELLED_OCCURRENCES_KEY, updatedDates.mapTo(mutableSetOf()) { it.toString() })
            .commit()
        return active.startDate.takeIf { saved }
    }

    /** Used by the native bridge to accept a cancellation only for this active occurrence. */
    @Synchronized
    fun cancelOccurrence(startDate: LocalDate, now: ZonedDateTime = ZonedDateTime.now()): Boolean {
        val current = SleepRoutineScheduleEvaluator.currentWindow(load(now).schedule, now)
            ?: return false
        if (current.startDate != startDate) return false
        return cancelCurrentOccurrence(now) == startDate
    }

    private fun encodeSchedule(schedule: SleepRoutineSchedule): String = JSONObject()
        .put("schemaVersion", SleepRoutineSchedule.CURRENT_SCHEMA_VERSION)
        .put("enabled", schedule.enabled)
        .put("targetAppIds", JSONArray(schedule.targetAppIds.sorted()))
        .put("weekdays", JSONArray(schedule.weekdays.map { it.value }.sorted()))
        .put("startMinuteOfDay", schedule.startMinuteOfDay)
        .put("endMinuteOfDay", schedule.endMinuteOfDay)
        .toString()

    private fun decodeSchedule(serialized: String?): SleepRoutineSchedule {
        if (serialized == null) return SleepRoutineSchedule.disabled()
        return runCatching {
            val json = JSONObject(serialized)
            require(json.getInt("schemaVersion") == SleepRoutineSchedule.CURRENT_SCHEMA_VERSION)
            val targetIds = json.getJSONArray("targetAppIds").toStringSet()
            val weekdays = json.getJSONArray("weekdays").toDaySet()
            SleepRoutineSchedule(
                enabled = json.getBoolean("enabled"),
                targetAppIds = targetIds,
                weekdays = weekdays,
                startMinuteOfDay = json.getInt("startMinuteOfDay"),
                endMinuteOfDay = json.getInt("endMinuteOfDay"),
            )
        }.getOrElse { SleepRoutineSchedule.disabled() }
    }

    private fun decodeDates(rawDates: Set<String>?): Set<LocalDate> = rawDates.orEmpty()
        .mapNotNull { value -> runCatching { LocalDate.parse(value) }.getOrNull() }
        .toSet()

    private fun JSONArray.toStringSet(): Set<String> = buildSet {
        for (index in 0 until length()) {
            val value = optString(index, "")
            if (SupportedAppsNative.byId(value) != null) add(value)
        }
    }

    private fun JSONArray.toDaySet(): Set<DayOfWeek> = buildSet {
        for (index in 0 until length()) {
            runCatching { DayOfWeek.of(getInt(index)) }.getOrNull()?.let(::add)
        }
    }

    companion object {
        const val PREFERENCES_NAME = "rooko_sleep_routine"
        const val SCHEDULE_KEY = "schedule_v2"
        private const val DISCLOSURE_ACCEPTED_KEY = "disclosure_accepted_v2"
        private const val CANCELLED_OCCURRENCES_KEY = "cancelled_occurrence_start_dates_v1"
    }
}

internal data class SleepRoutineActivation(
    val monitoredAppIds: Set<String>,
    val countAppIds: Set<String>,
    val observedTimeEnabled: Boolean,
)

/** Keeps optional pause recognition separate from count and observed-time consent. */
internal object SleepRoutineActivationPolicy {
    fun resolve(
        selectedCountAppIds: Set<String>,
        trackingConsent: Boolean,
        schedule: SleepRoutineSchedule,
        sleepDisclosureAccepted: Boolean,
    ): SleepRoutineActivation {
        val countApps = selectedCountAppIds.takeIf { trackingConsent }.orEmpty()
        val sleepApps = schedule.targetAppIds.takeIf {
            schedule.enabled && sleepDisclosureAccepted
        }.orEmpty()
        return SleepRoutineActivation(
            monitoredAppIds = countApps + sleepApps,
            countAppIds = countApps,
            observedTimeEnabled = trackingConsent && countApps.isNotEmpty(),
        )
    }
}
