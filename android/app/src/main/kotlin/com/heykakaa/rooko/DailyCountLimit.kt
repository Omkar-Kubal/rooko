package com.heykakaa.rooko

import java.time.LocalDate

internal data class DailyCountLimitConfig(
    val enabled: Boolean = false,
    val limit: Int = DEFAULT_LIMIT,
) {
    init {
        require(limit in MIN_LIMIT..MAX_LIMIT && limit % STEP == 0) {
            "Daily count limit must be 10–500 in steps of 10"
        }
    }

    companion object {
        const val MIN_LIMIT = 10
        const val MAX_LIMIT = 500
        const val STEP = 10
        const val DEFAULT_LIMIT = 100
    }
}

internal data class DailyCountLimitState(
    val config: DailyCountLimitConfig = DailyCountLimitConfig(),
    val disclosureAccepted: Boolean = false,
    val unblockedDate: LocalDate? = null,
)

internal sealed interface DailyCountLimitDecision {
    data object Off : DailyCountLimitDecision
    data object Unavailable : DailyCountLimitDecision
    data class Below(val remaining: Int) : DailyCountLimitDecision
    data object Reached : DailyCountLimitDecision
    data object Unblocked : DailyCountLimitDecision
}

internal object DailyCountLimitEvaluator {
    fun evaluate(
        state: DailyCountLimitState,
        total: Int?,
        today: LocalDate,
    ): DailyCountLimitDecision = when {
        !state.config.enabled -> DailyCountLimitDecision.Off
        !state.disclosureAccepted || total == null || total < 0 -> DailyCountLimitDecision.Unavailable
        state.unblockedDate == today -> DailyCountLimitDecision.Unblocked
        total >= state.config.limit -> DailyCountLimitDecision.Reached
        else -> DailyCountLimitDecision.Below(state.config.limit - total)
    }
}

/** Authorizes limit-purpose feed checks without borrowing Sleep Routine consent or schedule. */
internal object DailyCountLimitActivationPolicy {
    fun shouldInspect(
        state: DailyCountLimitState,
        trackingConsent: Boolean,
        selectedAppIds: Set<String>,
        foregroundAppId: String?,
        total: Int?,
        today: LocalDate,
    ): Boolean = trackingConsent && foregroundAppId in selectedAppIds &&
        DailyCountLimitEvaluator.evaluate(state, total, today) == DailyCountLimitDecision.Reached
}
