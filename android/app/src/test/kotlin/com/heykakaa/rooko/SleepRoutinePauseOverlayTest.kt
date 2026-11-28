package com.heykakaa.rooko

import android.content.Context
import android.view.WindowManager
import androidx.test.core.app.ApplicationProvider
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.shadow.api.Shadow
import org.robolectric.shadows.ShadowWindowManagerImpl
import java.time.LocalDate
import java.time.ZoneId
import java.time.ZonedDateTime

@RunWith(RobolectricTestRunner::class)
class SleepRoutinePauseOverlayTest {
    private val context = ApplicationProvider.getApplicationContext<Context>()
    private val windowManager = context.getSystemService(Context.WINDOW_SERVICE) as WindowManager
    private val until = ZonedDateTime.of(2026, 11, 28, 17, 30, 0, 0, ZoneId.of("Asia/Kolkata"))
    private val startDate = LocalDate.of(2026, 11, 28)

    private fun addedViews() = Shadow.extract<ShadowWindowManagerImpl>(windowManager).views.size

    @Test
    fun repeatedShowBeforeAttachAddsOnlyOneWindow() {
        val overlay = SleepRoutinePauseOverlay(context, onCancelTonight = { true }, onWindowDetached = {})
        val before = addedViews()

        assertTrue(overlay.show(until, startDate, "instagram"))
        assertTrue(overlay.show(until, startDate, "instagram"))
        assertTrue(overlay.show(until, startDate, "instagram"))

        assertEquals(before + 1, addedViews())
        assertTrue(overlay.isShowing)
    }

    @Test
    fun hideRemovesTheWindowEvenBeforeItAttaches() {
        val overlay = SleepRoutinePauseOverlay(context, onCancelTonight = { true }, onWindowDetached = {})
        val before = addedViews()

        overlay.show(until, startDate, "instagram")
        overlay.hide()

        assertEquals(before, addedViews())
        assertFalse(overlay.isShowing)
    }

    @Test
    fun switchingAppsReplacesTheWindowInsteadOfStacking() {
        val overlay = SleepRoutinePauseOverlay(context, onCancelTonight = { true }, onWindowDetached = {})
        val before = addedViews()

        overlay.show(until, startDate, "instagram")
        overlay.show(until, startDate, "youtube")

        assertEquals(before + 1, addedViews())
        overlay.hide()
        assertEquals(before, addedViews())
    }
}
