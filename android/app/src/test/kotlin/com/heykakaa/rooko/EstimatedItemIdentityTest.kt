package com.heykakaa.rooko

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class EstimatedItemIdentityTest {
    @Test
    fun classifiesVolatileLabelShapes() {
        assertEquals(LabelShape.COUNT, LabelShapeClassifier.classify("1.2K"))
        assertEquals(LabelShape.COUNT, LabelShapeClassifier.classify("3,401"))
        assertEquals(LabelShape.COUNT, LabelShapeClassifier.classify("12"))
        assertEquals(LabelShape.RELATIVE_TIME, LabelShapeClassifier.classify("2d"))
        assertEquals(LabelShape.RELATIVE_TIME, LabelShapeClassifier.classify("3 weeks ago"))
        assertEquals(LabelShape.GENERIC_CONTROL, LabelShapeClassifier.classify("Like"))
        assertEquals(LabelShape.GENERIC_CONTROL, LabelShapeClassifier.classify(" More options "))
        assertEquals(LabelShape.GENERIC_CONTROL, LabelShapeClassifier.classify("Following"))
        assertEquals(LabelShape.PHRASE_WITH_DIGITS, LabelShapeClassifier.classify("1,204 likes"))
        assertEquals(
            LabelShape.PHRASE_WITH_DIGITS,
            LabelShapeClassifier.classify("like this video along with 5,120 other people"),
        )
    }

    @Test
    fun classifiesStableLabelShapes() {
        assertEquals(LabelShape.SINGLE_TOKEN, LabelShapeClassifier.classify("@creator_2024"))
        assertEquals(LabelShape.SINGLE_TOKEN, LabelShapeClassifier.classify("user_2024"))
        assertEquals(LabelShape.SHORT_TEXT, LabelShapeClassifier.classify("Top 10 tips"))
        assertEquals(
            LabelShape.LONG_TEXT,
            LabelShapeClassifier.classify("A longer caption that clearly exceeds the short limit"),
        )
        assertTrue(LabelShapeClassifier.isStableForIdentity(LabelShape.SINGLE_TOKEN))
        assertEquals(false, LabelShapeClassifier.isStableForIdentity(LabelShape.COUNT))
    }

    @Test
    fun identityIgnoresControlsAndCountsThatChangeOnOneItem() {
        val beforeLike = listOf("Like", "1.2K", "Comment", "creator_a", "Morning routine")
        val afterLike = listOf("Liked", "1,201", "Comment", "creator_a", "Morning routine")
        assertEquals(
            EstimatedIdentityLabels.select(beforeLike),
            EstimatedIdentityLabels.select(afterLike),
        )
        assertEquals(
            listOf("creator_a", "Morning routine"),
            EstimatedIdentityLabels.select(beforeLike),
        )
    }

    @Test
    fun identitySharedControlsNoLongerCollapseDifferentItems() {
        val controls = listOf("Search", "Camera", "More options", "Subscribe")
        val first = EstimatedIdentityLabels.select(controls + listOf("Channel one", "Title one"))
        val second = EstimatedIdentityLabels.select(controls + listOf("Channel two", "Title two"))
        assertEquals(false, first == second)
        assertTrue(EstimatedIdentityLabels.select(controls).isEmpty())
    }

    @Test
    fun captionExpansionKeepsTheSameIdentity() {
        val truncated = listOf(
            "creator_a",
            "This caption starts the same way and then… more",
        )
        val expanded = listOf(
            "creator_a",
            "This caption starts the same way and then keeps going for several lines",
        )
        assertEquals(
            EstimatedIdentityLabels.select(truncated),
            EstimatedIdentityLabels.select(expanded),
        )
    }

    @Test
    fun countsInsideLongerTextDoNotSplitOneItem() {
        val before = listOf("Morning routine video by creator_a, 1.2K views and 3,401 likes")
        val after = listOf("Morning routine video by creator_a, 1.3K views and 3,402 likes")
        assertEquals(
            EstimatedIdentityLabels.select(before),
            EstimatedIdentityLabels.select(after),
        )
        assertEquals(listOf("# Kids songs"), EstimatedIdentityLabels.select(listOf("2 Kids songs")))
    }

    @Test
    fun anchorLabelsLeadTheIdentityWhenCaptionIsOnlyAControl() {
        val firstReel = EstimatedIdentityLabels.select(
            listOf("creator_a", "Video by creator_a with original audio") + listOf("more"),
        )
        val secondReel = EstimatedIdentityLabels.select(
            listOf("creator_a", "Video by creator_a dancing outdoors") + listOf("more"),
        )
        assertEquals(false, firstReel == secondReel)
        assertEquals("creator_a", firstReel.first())
    }

    @Test
    fun identityKeepsAtMostFourDistinctLabels() {
        val labels = listOf("a b", "c d", "a b", "e f", "g h", "i j")
        assertEquals(listOf("a b", "c d", "e f", "g h"), EstimatedIdentityLabels.select(labels))
    }

    @Test
    fun dominantNodeSelectionIgnoresPeekButRejectsMidTransition() {
        assertEquals(0, DominantItemNodeSelector.select(listOf(100L)))
        assertNull(DominantItemNodeSelector.select(emptyList()))
        assertNull(DominantItemNodeSelector.select(listOf(0L)))
        assertEquals(1, DominantItemNodeSelector.select(listOf(20L, 900L)))
        assertEquals(0, DominantItemNodeSelector.select(listOf(500L, 250L)))
        assertNull(DominantItemNodeSelector.select(listOf(500L, 450L)))
        assertNull(DominantItemNodeSelector.select(listOf(0L, 0L)))
    }

    @Test
    fun stabilityTrackerReportsSlotChangesWithoutExposingLabels() {
        val tracker = LabelStabilityTracker("secret")
        assertEquals(LabelStability.NEW, tracker.observe("slot|0", "creator_a"))
        assertEquals(LabelStability.SAME, tracker.observe("slot|0", "creator_a"))
        assertEquals(LabelStability.CHANGED, tracker.observe("slot|0", "creator_b"))
        assertEquals(LabelStability.NEW, tracker.observe("slot|1", "creator_b"))
        tracker.clear()
        assertEquals(LabelStability.NEW, tracker.observe("slot|0", "creator_b"))
    }

    @Test
    fun probeRowsContainOnlyAllowlistedStaticValues() {
        assertEquals(
            "instagram\t456.1.0.56.78\tLABEL\tclips_author_username\tIN_ITEM\tTEXT\tSINGLE_TOKEN\tCHANGED",
            LabelShapeProbeFormatter.labelRow(
                "instagram", "456.1.0.56.78", "clips_author_username",
                LabelScope.IN_ITEM, LabelSource.TEXT, LabelShape.SINGLE_TOKEN,
                LabelStability.CHANGED,
            ),
        )
        assertEquals(
            "youtube\t21.45.82\tLABEL\t-\tOUT_ITEM\tDESC\tCOUNT\tSAME",
            LabelShapeProbeFormatter.labelRow(
                "youtube", "21.45.82", "not a resource name!",
                LabelScope.OUT_ITEM, LabelSource.DESC, LabelShape.COUNT, LabelStability.SAME,
            ),
        )
        assertNull(
            LabelShapeProbeFormatter.labelRow(
                "tiktok", "1.0", "id", LabelScope.IN_ITEM, LabelSource.TEXT,
                LabelShape.COUNT, LabelStability.NEW,
            ),
        )
        assertEquals(
            "youtube\t21.45.82\tLEGACY_SLOT\t2\tGENERIC_CONTROL",
            LabelShapeProbeFormatter.slotRow("youtube", "21.45.82", 2, LabelShape.GENERIC_CONTROL),
        )
        assertNull(LabelShapeProbeFormatter.slotRow("youtube", "bad version!", 0, LabelShape.COUNT))
    }
}
