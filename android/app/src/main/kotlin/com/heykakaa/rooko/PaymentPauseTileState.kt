package com.heykakaa.rooko

enum class PaymentPauseTileMode { READY, PAUSED, OFF }

/** A connected service wins: its connect clears any stale paused flag. */
fun tileMode(serviceConnected: Boolean, paused: Boolean): PaymentPauseTileMode = when {
    serviceConnected -> PaymentPauseTileMode.READY
    paused -> PaymentPauseTileMode.PAUSED
    else -> PaymentPauseTileMode.OFF
}
