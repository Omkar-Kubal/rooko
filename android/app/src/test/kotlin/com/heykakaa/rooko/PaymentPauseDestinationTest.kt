package com.heykakaa.rooko

import android.content.Context
import android.provider.Settings
import androidx.test.core.app.ApplicationProvider
import org.junit.Assert.assertEquals
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [35])
class PaymentPauseDestinationTest {
    private val context = ApplicationProvider.getApplicationContext<Context>()

    @Test
    fun opensAccessibilityListHighlightingRooko() {
        val intent = PaymentPauseDestination.intent(context)
        assertEquals(Settings.ACTION_ACCESSIBILITY_SETTINGS, intent.action)
        assertEquals(
            "${context.packageName}/com.heykakaa.rooko.SelectedAppAccessibilityService",
            intent.getStringExtra(":settings:fragment_args_key"),
        )
    }
}
