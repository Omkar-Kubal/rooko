package com.heykakaa.rooko

import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class SleepRoutineEstimatedProfileTest {
    private val instagram = "com.instagram.android"
    private val youtube = "com.google.android.youtube"

    private fun ig(id: String) = "$instagram:id/$id"

    @Test
    fun resolveFallsBackToEstimatedMarkersWithoutAValidatedProfile() {
        val profile = SleepRoutineFeedProfiles.resolve(instagram, "457.0.0.55.73", registry = null)
        requireNotNull(profile)
        assertTrue(profile.estimated)
        assertFalse(profile.validation.passesGate())
        assertEquals(
            setOf(ig("root_clips_layout"), ig("clips_viewer_view_pager"), ig("clips_video_container")),
            profile.requiredFeedMarkerViewIds,
        )
        assertEquals(setOf(ig("comments_sheet"), ig("comment_tray")), profile.excludedFeedMarkerViewIds)
    }

    @Test
    fun strictResolverStillRequiresAValidatedProfile() {
        assertNull(SleepRoutineFeedProfiles.forVersion(instagram, "457.0.0.55.73", registry = null))
    }

    @Test
    fun estimatedProfileRecognizesOnlyTheFullFeedWithoutComments() {
        val profile = requireNotNull(SleepRoutineFeedProfiles.estimatedFor(instagram, "457.0.0.55.73"))
        val feed = setOf(ig("root_clips_layout"), ig("clips_viewer_view_pager"), ig("clips_video_container"))
        assertTrue(profile.isRecognizedFeed(feed))
        assertFalse(profile.isRecognizedFeed(feed - ig("root_clips_layout")))
        assertFalse(profile.isRecognizedFeed(feed + ig("comments_sheet")))
        assertFalse(profile.isRecognizedFeed(setOf(ig("main_feed_action_bar"), ig("reels_tray_container"))))
    }

    @Test
    fun youtubeEstimateUsesShortsMarkers() {
        val profile = requireNotNull(SleepRoutineFeedProfiles.estimatedFor(youtube, "21.47.483"))
        assertEquals(
            setOf("$youtube:id/reel_recycler", "$youtube:id/reel_player_page_container"),
            profile.requiredFeedMarkerViewIds,
        )
    }

    @Test
    fun unsupportedPackagesAndBlankVersionsHaveNoEstimate() {
        assertNull(SleepRoutineFeedProfiles.estimatedFor("com.example.other", "1.0"))
        assertNull(SleepRoutineFeedProfiles.estimatedFor(instagram, ""))
    }

    @Test
    fun eventSubscriptionIncludesInstalledEstimatedTargets() {
        val packages = SleepRoutineFeedProfiles.packageNamesForSelection(
            selectedAppIds = setOf("instagram", "youtube"),
            installedVersion = { if (it == instagram) "457.0.0.55.73" else null },
            registry = null,
        )
        assertArrayEquals(arrayOf(instagram), packages)
    }
}
