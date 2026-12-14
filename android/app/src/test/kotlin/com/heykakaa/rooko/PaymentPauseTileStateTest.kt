package com.heykakaa.rooko

import org.junit.Assert.assertEquals
import org.junit.Test

class PaymentPauseTileStateTest {
    @Test
    fun tileModes() {
        assertEquals(PaymentPauseTileMode.READY, tileMode(serviceConnected = true, paused = false))
        assertEquals(PaymentPauseTileMode.PAUSED, tileMode(serviceConnected = false, paused = true))
        assertEquals(PaymentPauseTileMode.OFF, tileMode(serviceConnected = false, paused = false))
        assertEquals(PaymentPauseTileMode.READY, tileMode(serviceConnected = true, paused = true))
    }
}
