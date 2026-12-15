package com.heykakaa.rooko

import android.content.Context
import android.view.WindowManager
import android.view.View
import android.view.ViewGroup
import android.widget.ImageView
import android.widget.TextView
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

    private fun visibleText(): List<String> {
        val roots = Shadow.extract<ShadowWindowManagerImpl>(windowManager).views
        fun walk(view: View): List<String> = when (view) {
            is TextView -> listOf(view.text.toString())
            is ViewGroup -> (0 until view.childCount).flatMap { walk(view.getChildAt(it)) }
            else -> emptyList()
        }
        return roots.flatMap(::walk)
    }

    private fun artwork(): List<ImageView> {
        val roots = Shadow.extract<ShadowWindowManagerImpl>(windowManager).views
        fun walk(view: View): List<ImageView> = when (view) {
            is ImageView -> listOf(view)
            is ViewGroup -> (0 until view.childCount).flatMap { walk(view.getChildAt(it)) }
            else -> emptyList()
        }
        return roots.flatMap(::walk)
    }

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

    @Test
    fun limitOnlyHasNoSleepCountdownOrCancelAction() {
        val overlay = SleepRoutinePauseOverlay(context, onCancelTonight = { true }, onWindowDetached = {})
        overlay.showCountLimit(count = 100, appId = "instagram")

        val text = visibleText()
        assertTrue(text.any { it.contains("limit is reached") })
        assertTrue(text.contains("Return to Rooko"))
        assertFalse(text.contains("Cancel tonight"))
        assertFalse(text.contains("UNTIL YOUR SCHEDULE ENDS"))
        assertEquals(listOf("Rook's eyes paused"), artwork().map { it.contentDescription })
        overlay.hide()
    }

    @Test
    fun switchingFromSleepToBothReasonsKeepsOneWindowAndCancelAction() {
        val overlay = SleepRoutinePauseOverlay(context, onCancelTonight = { true }, onWindowDetached = {})
        val before = addedViews()
        overlay.show(until, startDate, "youtube")
        overlay.showBoth(until, startDate, "youtube", count = 100)

        val text = visibleText()
        assertEquals(before + 1, addedViews())
        assertTrue(text.any { it.contains("limit is reached") })
        assertTrue(text.contains("UNTIL YOUR SCHEDULE ENDS"))
        assertTrue(text.contains("Cancel tonight"))
        assertEquals(listOf("Rook resting"), artwork().map { it.contentDescription })
        overlay.hide()
    }
}
