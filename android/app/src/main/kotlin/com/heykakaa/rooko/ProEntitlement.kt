package com.heykakaa.rooko

import android.content.Context

/**
 * Mirror of the Rooko Pro entitlement that Flutter reconciles with Google Play
 * (SRS FR-079). Kotlin reads it only to decide whether the Sleep routine and
 * Daily count limit pauses may run. Stores one flag and the time it was set;
 * excluded from cloud backup and device transfer. No token or order ID is kept.
 */
internal class ProEntitlementStore(context: Context) {
    private val preferences = context.getSharedPreferences(PREFERENCES_NAME, Context.MODE_PRIVATE)

    fun isActive(): Boolean = preferences.getBoolean(ACTIVE_KEY, false)

    /** Returns true when the stored entitlement changed. */
    fun setActive(active: Boolean, atMillis: Long = System.currentTimeMillis()): Boolean {
        val changed = isActive() != active
        preferences.edit()
            .putBoolean(ACTIVE_KEY, active)
            .putLong(UPDATED_AT_KEY, atMillis)
            .apply()
        return changed
    }

    companion object {
        const val PREFERENCES_NAME = "rooko_pro"
        private const val ACTIVE_KEY = "active"
        private const val UPDATED_AT_KEY = "updated_at_millis"
    }
}

/** Pauses stay configured but inactive while Pro is not active (SRS FR-079). */
internal object ProFocusGate {
    fun sleepRoutine(state: SleepRoutineState, proActive: Boolean): SleepRoutineState =
        if (proActive || !state.schedule.enabled) state
        else state.copy(schedule = state.schedule.copy(enabled = false))

    fun dailyCountLimit(state: DailyCountLimitState, proActive: Boolean): DailyCountLimitState =
        if (proActive || !state.config.enabled) state
        else state.copy(config = state.config.copy(enabled = false))
}
