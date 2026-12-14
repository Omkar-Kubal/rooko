package com.heykakaa.rooko

import android.content.SharedPreferences

/** Only the paused flag and its start time are kept (SRS FR-081). */
internal class PaymentPauseStore(private val preferences: SharedPreferences) {
    val isPaused: Boolean
        get() = runCatching { preferences.getBoolean(PAYMENT_PAUSE_ACTIVE_KEY, false) }
            .getOrDefault(false)

    val startedAtMillis: Long?
        get() = runCatching {
            if (preferences.contains(PAYMENT_PAUSE_STARTED_AT_KEY)) {
                preferences.getLong(PAYMENT_PAUSE_STARTED_AT_KEY, 0L)
            } else {
                null
            }
        }.getOrNull()

    /** Synchronous: disableSelf() follows immediately and may end the process. */
    fun markPaused(nowMillis: Long) {
        preferences.edit()
            .putBoolean(PAYMENT_PAUSE_ACTIVE_KEY, true)
            .putLong(PAYMENT_PAUSE_STARTED_AT_KEY, nowMillis)
            .commit()
    }

    fun clear() {
        if (!preferences.contains(PAYMENT_PAUSE_ACTIVE_KEY) &&
            !preferences.contains(PAYMENT_PAUSE_STARTED_AT_KEY)
        ) return
        preferences.edit()
            .remove(PAYMENT_PAUSE_ACTIVE_KEY)
            .remove(PAYMENT_PAUSE_STARTED_AT_KEY)
            .commit()
    }

    companion object {
        const val PAYMENT_PAUSE_ACTIVE_KEY = "payment_pause_active"
        const val PAYMENT_PAUSE_STARTED_AT_KEY = "payment_pause_started_at_millis"
    }
}
