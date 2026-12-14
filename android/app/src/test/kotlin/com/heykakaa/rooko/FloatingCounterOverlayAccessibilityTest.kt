package com.heykakaa.rooko

import android.content.Context
import android.view.View
import android.view.WindowManager
import android.widget.FrameLayout
import android.widget.ImageView
import android.widget.TextView
import androidx.test.core.app.ApplicationProvider
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.shadows.ShadowSettings
import kotlin.math.roundToInt

@RunWith(RobolectricTestRunner::class)
class FloatingCounterOverlayAccessibilityTest {
    @Test
    fun dismissControlHasAnAccessible48DpTouchTarget() {
        val context = ApplicationProvider.getApplicationContext<Context>()
        ShadowSettings.setCanDrawOverlays(true)

        val overlay = FloatingCounterOverlay(context) {}
        assertTrue(overlay.show(0))

        val dismissField = FloatingCounterOverlay::class.java
            .getDeclaredField("closeButton")
            .apply { isAccessible = true }
        val dismiss = dismissField.get(overlay) as? View
        assertNotNull(dismiss)
        dismiss as TextView

        val expectedSizePx = (48 * context.resources.displayMetrics.density).roundToInt()
        val params = dismiss.layoutParams
        assertEquals(expectedSizePx, params.width)
        assertEquals(expectedSizePx, params.height)
        assertTrue(dismiss.isClickable)
        assertTrue(dismiss.isFocusable)

        overlay.hide()
    }

    @Test
    fun wideEyesKeepBadgeAndDismissCircleCloseToPaintedArt() {
        val context = ApplicationProvider.getApplicationContext<Context>()
        ShadowSettings.setCanDrawOverlays(true)
        val overlay = FloatingCounterOverlay(context) {}
        assertTrue(overlay.show(12))

        fun field(name: String): View = FloatingCounterOverlay::class.java
            .getDeclaredField(name)
            .apply { isAccessible = true }
            .get(overlay) as View
        val bubble = field("bubble")
        val eyes = field("rookImage") as ImageView
        val badge = field("countValue") as TextView
        val close = field("closeButton")
        val density = context.resources.displayMetrics.density
        fun dp(value: Int) = (value * density).roundToInt()

        val bubbleWindow = bubble.layoutParams as WindowManager.LayoutParams
        val closeWindow = close.layoutParams as WindowManager.LayoutParams
        val badgeLayout = badge.layoutParams as FrameLayout.LayoutParams
        assertEquals(dp(60), eyes.layoutParams.width)
        assertEquals(dp(31), eyes.layoutParams.height)
        assertEquals(eyes.layoutParams.width, bubbleWindow.width)
        assertEquals(dp(24), badgeLayout.width)
        assertEquals(dp(27), badgeLayout.topMargin)
        assertEquals(dp(51), bubbleWindow.height)
        // The visible 20 dp X circle begins where the exported eyes stop painting.
        assertEquals(bubbleWindow.x + dp(59), closeWindow.x + dp(14))
        // Its centre lines up with the centre of the eyes.
        assertEquals(bubbleWindow.y + dp(15), closeWindow.y + dp(24))

        overlay.hide()
    }
}
