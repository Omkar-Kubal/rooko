package com.heykakaa.rooko

internal interface PaymentPauseReminder {
    /** Returns false when the reminder could not be shown; the pause still proceeds. */
    fun post(): Boolean
    fun cancel()
}

internal class PaymentPauseController(
    private val store: PaymentPauseStore,
    private val reminder: PaymentPauseReminder,
    private val clock: () -> Long,
    private val teardown: () -> Unit,
    private val disable: () -> Unit,
) {
    fun pause(): Boolean {
        store.markPaused(clock())
        teardown()
        runCatching { reminder.post() }
        disable()
        return true
    }

    fun onServiceConnected() {
        store.clear()
        runCatching { reminder.cancel() }
    }
}
