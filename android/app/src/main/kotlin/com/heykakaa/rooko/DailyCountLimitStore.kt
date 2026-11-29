package com.heykakaa.rooko

import android.content.Context
import java.time.LocalDate

/** Private, purpose-specific state. No legacy limit preferences are read. */
internal class DailyCountLimitStore(context: Context) {
    private val preferences = context.getSharedPreferences(PREFERENCES_NAME, Context.MODE_PRIVATE)

    /**
     * Reads each field on its own so one corrupt value cannot erase the others. An invalid
     * limit fails closed: the limit is off and reset to the default, while consent and the
     * unblocked date are kept.
     */
    @Synchronized
    fun load(): DailyCountLimitState {
        val consent = runCatching { preferences.getBoolean(DISCLOSURE_KEY, false) }
            .getOrDefault(false)
        val enabled = runCatching { preferences.getBoolean(ENABLED_KEY, false) }
            .getOrDefault(false)
        val validLimit = runCatching {
            preferences.getInt(LIMIT_KEY, DailyCountLimitConfig.DEFAULT_LIMIT)
        }.getOrNull()?.takeIf(::isValidLimit)
        val date = runCatching {
            preferences.getString(UNBLOCKED_DATE_KEY, null)?.let(LocalDate::parse)
        }.getOrNull()
        return DailyCountLimitState(
            config = DailyCountLimitConfig(
                enabled = enabled && consent && validLimit != null,
                limit = validLimit ?: DailyCountLimitConfig.DEFAULT_LIMIT,
            ),
            disclosureAccepted = consent,
            unblockedDate = date,
        )
    }

    private fun isValidLimit(limit: Int): Boolean =
        limit in DailyCountLimitConfig.MIN_LIMIT..DailyCountLimitConfig.MAX_LIMIT &&
            limit % DailyCountLimitConfig.STEP == 0

    @Synchronized
    fun saveConfig(config: DailyCountLimitConfig) {
        require(!config.enabled || load().disclosureAccepted) {
            "Daily count limit disclosure must be accepted before enabling"
        }
        check(preferences.edit().putBoolean(ENABLED_KEY, config.enabled)
            .putInt(LIMIT_KEY, config.limit).commit()) {
            "Daily count limit could not be saved"
        }
    }

    @Synchronized
    fun setEnabled(enabled: Boolean) {
        saveConfig(load().config.copy(enabled = enabled))
    }

    @Synchronized
    fun setDisclosureConsent(accepted: Boolean) {
        val edit = preferences.edit().putBoolean(DISCLOSURE_KEY, accepted)
        if (!accepted) edit.putBoolean(ENABLED_KEY, false)
        check(edit.commit()) { "Daily count limit consent could not be saved" }
    }

    @Synchronized
    fun unblockForToday(today: LocalDate) {
        require(load().config.enabled) { "Daily count limit is not enabled" }
        check(preferences.edit().putString(UNBLOCKED_DATE_KEY, today.toString()).commit()) {
            "Daily count limit could not be unblocked"
        }
    }

    companion object {
        const val PREFERENCES_NAME = "rooko_daily_count_limit"
        private const val ENABLED_KEY = "enabled"
        private const val LIMIT_KEY = "limit"
        private const val DISCLOSURE_KEY = "disclosure_accepted"
        private const val UNBLOCKED_DATE_KEY = "unblocked_date"
    }
}
