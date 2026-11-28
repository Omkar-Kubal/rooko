package com.heykakaa.rooko

internal data class SleepRoutineResourceScanResult(
    val resourceIds: Set<String>,
    val complete: Boolean,
) {
    fun decision(profile: SleepRoutineFeedProfile): SleepRoutineFeedScanDecision = when {
        !complete -> SleepRoutineFeedScanDecision.UNAVAILABLE
        profile.isRecognizedFeed(resourceIds) -> SleepRoutineFeedScanDecision.RECOGNIZED
        else -> SleepRoutineFeedScanDecision.NOT_RECOGNIZED
    }

    fun matches(profile: SleepRoutineFeedProfile): Boolean =
        decision(profile) == SleepRoutineFeedScanDecision.RECOGNIZED
}

internal enum class SleepRoutineFeedScanDecision {
    RECOGNIZED,
    NOT_RECOGNIZED,
    UNAVAILABLE,
}

/** Bounded breadth-first scan; any omitted node or failed traversal makes the result incomplete. */
internal object SleepRoutineResourceScanner {
    fun <Node : Any> scan(
        root: Node,
        expectedPackage: String,
        maxNodes: Int,
        maxChildFetches: Int,
        packageName: (Node) -> String?,
        visible: (Node) -> Boolean,
        resourceId: (Node) -> String?,
        childCount: (Node) -> Int,
        childAt: (Node, Int) -> Node?,
        recycle: (Node) -> Unit,
    ): SleepRoutineResourceScanResult {
        require(maxNodes > 0)
        require(maxChildFetches > 0)

        val resourceIds = linkedSetOf<String>()
        val pending = ArrayDeque<Node>()
        pending.addLast(root)
        var inspected = 0
        var attemptedChildFetches = 0
        var complete = true

        while (pending.isNotEmpty()) {
            if (inspected >= maxNodes) {
                complete = false
                break
            }
            val node = pending.removeFirst()
            inspected++
            try {
                if (packageName(node) != expectedPackage) continue
                if (visible(node)) {
                    sleepRoutineResourceIdForViewId(resourceId(node), expectedPackage)
                        ?.let(resourceIds::add)
                }
                val count = childCount(node).coerceAtLeast(0)
                for (index in 0 until count) {
                    if (inspected + pending.size >= maxNodes ||
                        attemptedChildFetches >= maxChildFetches
                    ) {
                        complete = false
                        break
                    }
                    attemptedChildFetches++
                    val child = childAt(node, index)
                    if (child == null) {
                        complete = false
                    } else {
                        pending.addLast(child)
                    }
                }
            } finally {
                recycle(node)
            }
        }

        if (pending.isNotEmpty()) complete = false
        pending.forEach(recycle)
        return SleepRoutineResourceScanResult(resourceIds, complete)
    }
}
