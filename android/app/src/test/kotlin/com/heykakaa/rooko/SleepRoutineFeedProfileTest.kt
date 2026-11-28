package com.heykakaa.rooko

import org.junit.Assert.assertFalse
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class SleepRoutineFeedProfileTest {
    @Test
    fun requiresEveryRequiredMarkerAndRejectsExcludedMarkers() {
        val profile = profile()

        assertTrue(profile.isRecognizedFeed(setOf(IG_ROOT, IG_PAGER)))
        assertFalse(profile.isRecognizedFeed(setOf(IG_ROOT)))
        assertFalse(profile.isRecognizedFeed(setOf(IG_ROOT, IG_PAGER, IG_COMMENTS)))
    }

    @Test
    fun requiresFullPackageQualifiedResourceIds() {
        assertFalse(profile().isRecognizedFeed(setOf("root_clips_layout", "clips_viewer_view_pager")))
    }

    @Test
    fun sleepScannerResourceIdsRetainTheirPackageAndRejectForeignIds() {
        assertEquals(
            IG_ROOT,
            sleepRoutineResourceIdForViewId("$IG_ROOT", INSTAGRAM),
        )
        assertNull(
            sleepRoutineResourceIdForViewId(
                "com.google.android.youtube:id/reel_player_page_container",
                INSTAGRAM,
            ),
        )
        assertNull(sleepRoutineResourceIdForViewId("root_clips_layout", INSTAGRAM))
    }

    @Test
    fun validationRequiresFeedAndNonFeedCoverageAcrossDevicesWithNoFalsePauses() {
        assertTrue(validation().passesGate())
        assertFalse(validation(feedCases = 199).passesGate())
        assertFalse(validation(nonFeedCases = 99).passesGate())
        assertFalse(validation(deviceFamilies = 2).passesGate())
        assertFalse(validation(precisionPercent = 97.9).passesGate())
        assertFalse(validation(recallPercent = 89.9).passesGate())
        assertFalse(validation(falsePauses = 1).passesGate())
    }

    private fun profile() = SleepRoutineFeedProfile(
        profileId = "instagram.reels.feed.457",
        packageName = INSTAGRAM,
        versionName = "457.0.0.55.73",
        requiredFeedMarkerViewIds = setOf(IG_ROOT, IG_PAGER),
        excludedFeedMarkerViewIds = setOf(IG_COMMENTS),
        validation = validation(),
    )

    private fun validation(
        feedCases: Long = 200,
        nonFeedCases: Long = 100,
        deviceFamilies: Long = 3,
        precisionPercent: Double = 98.0,
        recallPercent: Double = 90.0,
        falsePauses: Long = 0,
    ) = SleepRoutineFeedValidation(
        reportId = "instagram-457-sleep-feed-validation",
        feedCases = feedCases,
        nonFeedCases = nonFeedCases,
        deviceFamilies = deviceFamilies,
        precisionPercent = precisionPercent,
        recallPercent = recallPercent,
        falsePauses = falsePauses,
    )

    private companion object {
        const val INSTAGRAM = "com.instagram.android"
        const val IG_ROOT = "$INSTAGRAM:id/root_clips_layout"
        const val IG_PAGER = "$INSTAGRAM:id/clips_viewer_view_pager"
        const val IG_COMMENTS = "$INSTAGRAM:id/comments_sheet"
    }
}
