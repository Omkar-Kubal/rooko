package com.heykakaa.rooko

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class SleepRoutineResourceScannerTest {
    @Test
    fun incompleteBoundedScanCannotMatchWhenExcludedMarkerIsBeyondTheLimit() {
        val root = node(
            id = "$INSTAGRAM:id/root_clips_layout",
            children = listOf(
                node("$INSTAGRAM:id/clips_viewer_view_pager"),
                node("$INSTAGRAM:id/two"),
                node("$INSTAGRAM:id/three"),
                node("$INSTAGRAM:id/comments_sheet"),
            ),
        )
        val profile = profile()

        val result = scan(root, maxNodes = 3, maxChildFetches = 10)

        assertFalse(result.complete)
        assertTrue(profile.isRecognizedFeed(result.resourceIds))
        assertEquals(SleepRoutineFeedScanDecision.UNAVAILABLE, result.decision(profile))
        assertFalse(result.matches(profile))
        assertTrue(root.children.take(2).all { it.recycled })
        assertTrue(root.children.drop(2).all { it.childFetches == 0 })
    }

    @Test
    fun childFetchAttemptsHaveAnIndependentBoundAndMarkScanIncomplete() {
        val root = Node(id = "$INSTAGRAM:id/root_clips_layout", reportedChildCount = 100)

        val result = scan(root, maxNodes = 20, maxChildFetches = 3)

        assertFalse(result.complete)
        assertEquals(3, root.childFetches)
    }

    @Test
    fun missingChildHandleMarksTheScanIncomplete() {
        val root = Node(id = "$INSTAGRAM:id/root_clips_layout", reportedChildCount = 1)

        val result = scan(root, maxNodes = 10, maxChildFetches = 10)

        assertFalse(result.complete)
        assertEquals(SleepRoutineFeedScanDecision.UNAVAILABLE, result.decision(profile()))
        assertFalse(result.matches(profile()))
    }

    @Test
    fun completeScanMatchesOnlyACompleteRecognizedFeedTree() {
        val root = node(
            id = "$INSTAGRAM:id/root_clips_layout",
            children = listOf(node("$INSTAGRAM:id/clips_viewer_view_pager")),
        )

        val result = scan(root, maxNodes = 10, maxChildFetches = 10)

        assertTrue(result.complete)
        assertEquals(SleepRoutineFeedScanDecision.RECOGNIZED, result.decision(profile()))
        assertTrue(result.matches(profile()))
    }

    @Test
    fun completeScanWithoutRequiredMarkersIsAValidNonFeedResult() {
        val result = scan(node("$INSTAGRAM:id/home_feed"), maxNodes = 10, maxChildFetches = 10)

        assertTrue(result.complete)
        assertEquals(SleepRoutineFeedScanDecision.NOT_RECOGNIZED, result.decision(profile()))
    }

    private fun scan(root: Node, maxNodes: Int, maxChildFetches: Int) =
        SleepRoutineResourceScanner.scan(
            root = root,
            expectedPackage = INSTAGRAM,
            maxNodes = maxNodes,
            maxChildFetches = maxChildFetches,
            packageName = Node::packageName,
            visible = Node::visible,
            resourceId = Node::id,
            childCount = Node::reportedChildCount,
            childAt = Node::childAt,
            recycle = Node::recycle,
        )

    private fun node(id: String?, children: List<Node> = emptyList()) =
        Node(id = id, children = children, reportedChildCount = children.size)

    private fun profile() = SleepRoutineFeedProfile(
        profileId = "instagram.reels.feed.test",
        packageName = INSTAGRAM,
        versionName = "457.0.0.55.73",
        requiredFeedMarkerViewIds = setOf(
            "$INSTAGRAM:id/root_clips_layout",
            "$INSTAGRAM:id/clips_viewer_view_pager",
        ),
        excludedFeedMarkerViewIds = setOf("$INSTAGRAM:id/comments_sheet"),
        validation = SleepRoutineFeedValidation(
            reportId = "test-report",
            feedCases = 200,
            nonFeedCases = 100,
            deviceFamilies = 3,
            precisionPercent = 98.0,
            recallPercent = 90.0,
            falsePauses = 0,
        ),
    )

    private class Node(
        val id: String?,
        val packageName: String? = INSTAGRAM,
        val visible: Boolean = true,
        val children: List<Node> = emptyList(),
        val reportedChildCount: Int = children.size,
    ) {
        var childFetches = 0
            private set
        var recycled = false
            private set

        fun childAt(index: Int): Node? {
            childFetches++
            return children.getOrNull(index)
        }

        fun recycle() {
            recycled = true
        }
    }

    private companion object {
        const val INSTAGRAM = "com.instagram.android"
    }
}
