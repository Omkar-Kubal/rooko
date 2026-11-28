package com.heykakaa.rooko

/** Normalizes transient search text without retaining or logging it. */
internal object YoutubeSearchQueryValidator {
    fun normalize(query: String?): String? {
        query ?: return null
        val codePointCount = query.codePointCount(0, query.length)
        if (codePointCount > MAX_QUERY_CODE_POINTS) return null

        var index = 0
        while (index < query.length) {
            val codePoint = query.codePointAt(index)
            if (Character.isISOControl(codePoint)) return null
            index += Character.charCount(codePoint)
        }
        val normalized = query.trim().takeIf(String::isNotEmpty) ?: return null
        return normalized
    }

    private const val MAX_QUERY_CODE_POINTS = 200
}
