package com.heykakaa.rooko

import javax.crypto.Mac
import javax.crypto.spec.SecretKeySpec
import java.util.UUID

/**
 * Coarse, content-free categories for one transient visible label. Only the category may leave
 * the worker; the raw label is classified in process memory and discarded.
 */
internal enum class LabelShape {
    /** A bare number or abbreviated count such as `1.2K` or `3,401`. */
    COUNT,
    /** A phrase that contains digits, such as `1,204 likes` or `Like this video along with 5K`. */
    PHRASE_WITH_DIGITS,
    /** A relative age such as `2d`, `5 min`, or `3 weeks ago`. */
    RELATIVE_TIME,
    /** A known control/action word such as Like, Share, Subscribe, or More. */
    GENERIC_CONTROL,
    /** One token without spaces, typically a handle or a single word. */
    SINGLE_TOKEN,
    /** Free text up to 32 characters. */
    SHORT_TEXT,
    /** Free text longer than 32 characters. */
    LONG_TEXT,
}

internal object LabelShapeClassifier {
    private val count = Regex("""^[\d][\d.,\s]*[KMBkmb]?$""")
    private val relativeTime = Regex(
        """^\d+\s*(s|sec|secs|second|seconds|m|min|mins|minute|minutes|h|hr|hrs|hour|hours|d|day|days|w|wk|wks|week|weeks|mo|month|months|y|yr|yrs|year|years)(\s+ago)?$""",
        RegexOption.IGNORE_CASE,
    )
    private val digit = Regex("""\d""")
    private val whitespace = Regex("""\s+""")

    /**
     * English control words seen on Reels/Shorts surfaces. Locale coverage is limited; the
     * label-shape probe measures how much of each surface this list actually removes.
     */
    private val genericControls = setOf(
        "like", "liked", "unlike", "dislike", "comment", "comments", "share", "send", "save",
        "saved", "remix", "subscribe", "subscribed", "follow", "following", "more",
        "more options", "more actions", "options", "menu", "search", "camera", "create",
        "audio", "original audio", "sound", "mute", "unmute", "pause", "play", "back",
        "navigate up", "close", "home", "shorts", "reels", "you", "profile", "explore",
        "see translation", "see more", "less", "view insights", "reply", "join", "visit",
        "go to channel", "sponsored", "paid promotion", "ad", "learn more", "shop now",
        "watch more", "install", "download", "action menu", "tagged people",
    )

    fun classify(raw: String): LabelShape {
        val label = raw.trim().replace(whitespace, " ")
        val lower = label.lowercase()
        return when {
            count.matches(label) -> LabelShape.COUNT
            relativeTime.matches(label) -> LabelShape.RELATIVE_TIME
            lower in genericControls -> LabelShape.GENERIC_CONTROL
            digit.containsMatchIn(label) && label.length <= 48 &&
                genericControls.any { lower.startsWith("$it ") } -> LabelShape.PHRASE_WITH_DIGITS
            digit.containsMatchIn(label) && ' ' in label && lower.split(' ').size <= 4 &&
                label.count(Char::isDigit) * 3 >= label.count { !it.isWhitespace() } ->
                LabelShape.PHRASE_WITH_DIGITS
            ' ' !in label -> LabelShape.SINGLE_TOKEN
            label.length <= 32 -> LabelShape.SHORT_TEXT
            else -> LabelShape.LONG_TEXT
        }
    }

    /** Counts, ages, and controls change on the same item or repeat on every item. */
    fun isStableForIdentity(shape: LabelShape): Boolean = when (shape) {
        LabelShape.COUNT,
        LabelShape.PHRASE_WITH_DIGITS,
        LabelShape.RELATIVE_TIME,
        LabelShape.GENERIC_CONTROL -> false
        LabelShape.SINGLE_TOKEN,
        LabelShape.SHORT_TEXT,
        LabelShape.LONG_TEXT -> true
    }
}

/** Chooses transient labels that should stay constant for one item and differ across items. */
internal object EstimatedIdentityLabels {
    const val MAX_IDENTITY_LABELS = 4
    private const val MAX_LABEL_CHARS = 32
    private val whitespace = Regex("""\s+""")
    private val digitRun = Regex("""\d[\d.,]*(?:\s?[KMBkmb]\b)?""")
    private val expansionSuffix = Regex(
        """\s*(…|\.\.\.)\s*(more|see more)?\s*$""",
        RegexOption.IGNORE_CASE,
    )

    /**
     * Drops volatile labels, removes caption-expansion suffixes, masks digit runs so counts inside
     * longer text cannot split one item, and keeps a bounded prefix so a truncated caption and
     * its expanded form share one identity. Callers pass anchor labels first.
     */
    fun select(rawLabels: List<String>): List<String> = rawLabels.asSequence()
        .map { it.trim().replace(whitespace, " ") }
        .filter(String::isNotBlank)
        .filter { LabelShapeClassifier.isStableForIdentity(LabelShapeClassifier.classify(it)) }
        .map {
            it.replace(expansionSuffix, "").replace(digitRun, "#")
                .take(MAX_LABEL_CHARS).trimEnd()
        }
        .filter(String::isNotBlank)
        .distinct()
        .take(MAX_IDENTITY_LABELS)
        .toList()
}

/**
 * Picks the item node that dominates the viewport. A peeking neighbor is ignored, while two
 * similarly sized nodes mean the pager is mid-transition and no identity is read.
 */
internal object DominantItemNodeSelector {
    const val DOMINANCE_RATIO = 2L

    fun select(visibleAreas: List<Long>): Int? {
        if (visibleAreas.isEmpty()) return null
        if (visibleAreas.size == 1) return 0.takeIf { visibleAreas[0] > 0L }
        val ranked = visibleAreas.withIndex().sortedByDescending { it.value }
        val largest = ranked[0]
        val runnerUp = ranked[1]
        if (largest.value <= 0L) return null
        return largest.index.takeIf { largest.value >= runnerUp.value * DOMINANCE_RATIO }
    }
}

internal enum class LabelScope { IN_ITEM, OUT_ITEM }
internal enum class LabelSource { TEXT, DESC }
internal enum class LabelStability { NEW, SAME, CHANGED }

/**
 * Tracks whether a label slot changed between scans using an in-memory HMAC only. Slots are
 * keyed by static resource name, scope, source, and ordinal; no digest leaves this object.
 */
internal class LabelStabilityTracker(secret: String = UUID.randomUUID().toString()) {
    private val key = SecretKeySpec(secret.toByteArray(Charsets.UTF_8), "HmacSHA256")
    private val lastDigestBySlot = mutableMapOf<String, String>()

    fun observe(slot: String, rawLabel: String): LabelStability {
        val mac = Mac.getInstance("HmacSHA256")
        mac.init(key)
        val digest = mac.doFinal(rawLabel.trim().toByteArray(Charsets.UTF_8))
            .joinToString("") { "%02x".format(it) }
        val previous = lastDigestBySlot.put(slot, digest)
        return when (previous) {
            null -> LabelStability.NEW
            digest -> LabelStability.SAME
            else -> LabelStability.CHANGED
        }
    }

    fun clear() = lastDigestBySlot.clear()
}

/** Formats aggregate label-shape rows; returns null for anything outside the allowlist. */
internal object LabelShapeProbeFormatter {
    private val resourceName = Regex("[A-Za-z_][A-Za-z0-9_]{0,79}")
    private val version = Regex("[A-Za-z0-9._-]{1,80}")
    private const val NO_RESOURCE = "-"

    fun labelRow(
        appId: String,
        versionName: String,
        resourceName: String?,
        scope: LabelScope,
        source: LabelSource,
        shape: LabelShape,
        stability: LabelStability,
    ): String? {
        if (!allowed(appId, versionName)) return null
        val safeResource = resourceName?.takeIf(this.resourceName::matches) ?: NO_RESOURCE
        return listOf(
            appId, versionName, "LABEL", safeResource, scope.name, source.name, shape.name,
            stability.name,
        ).joinToString("\t")
    }

    fun slotRow(appId: String, versionName: String, slot: Int, shape: LabelShape): String? {
        if (!allowed(appId, versionName) || slot !in 0 until 16) return null
        return listOf(appId, versionName, "LEGACY_SLOT", slot.toString(), shape.name)
            .joinToString("\t")
    }

    private fun allowed(appId: String, versionName: String): Boolean =
        appId in setOf("instagram", "youtube") && version.matches(versionName)
}
