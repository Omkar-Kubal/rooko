package com.heykakaa.rooko

import java.net.URI
import java.net.URLDecoder
import java.nio.charset.StandardCharsets
import java.util.Locale

/** Canonicalizes only supported, exact-host YouTube destinations. */
internal object YoutubeDestinationUrlValidator {
    private val videoId = Regex("^[A-Za-z0-9_-]{11}$")
    private val playlistId = Regex("^[A-Za-z0-9_-]{1,128}$")
    private val hosts = setOf("youtube.com", "www.youtube.com", "m.youtube.com", "youtu.be")

    fun canonicalize(value: String?): String? {
        if (value.isNullOrBlank()) return null
        val uri = runCatching { URI(value.trim()) }.getOrNull() ?: return null
        // http links are upgraded to https on the same exact hosts; fragments such as
        // `#t=30` are dropped rather than rejected.
        val scheme = uri.scheme?.lowercase(Locale.ROOT)
        val allowedPorts = when (scheme) {
            "https" -> setOf(-1, 443)
            "http" -> setOf(-1, 80)
            else -> return null
        }
        if (!uri.isAbsolute ||
            !uri.rawUserInfo.isNullOrEmpty() ||
            uri.port !in allowedPorts
        ) return null

        val host = uri.host?.lowercase(Locale.ROOT) ?: return null
        if (host !in hosts) return null

        val rawPath = uri.rawPath ?: return null
        if (!rawPath.startsWith('/')) return null
        val segments = rawPath.split('/').drop(1).toMutableList()
        if (segments.lastOrNull().orEmpty().isEmpty()) segments.removeAt(segments.lastIndex)
        if (segments.isEmpty() || segments.any(String::isEmpty)) return null

        return if (host == "youtu.be") {
            if (segments.size != 1 || !videoId.matches(segments.single())) return null
            "https://www.youtube.com/watch?v=${segments.single()}"
        } else when {
            segments.size == 1 && segments.single() == "watch" -> {
                val ids = queryValues(uri.rawQuery, "v")
                val id = ids.singleOrNull()?.takeIf(videoId::matches) ?: return null
                val lists = queryValues(uri.rawQuery, "list")
                when {
                    lists.isEmpty() -> "https://www.youtube.com/watch?v=$id"
                    else -> {
                        val list = lists.singleOrNull()?.takeIf(playlistId::matches)
                            ?: return null
                        "https://www.youtube.com/watch?v=$id&list=$list"
                    }
                }
            }

            segments.size == 2 && segments.first() in setOf("live", "embed") -> {
                val id = segments.last().takeIf(videoId::matches) ?: return null
                "https://www.youtube.com/watch?v=$id"
            }

            segments.size == 1 && segments.single() == "playlist" -> {
                val ids = queryValues(uri.rawQuery, "list")
                val id = ids.singleOrNull()?.takeIf(playlistId::matches) ?: return null
                "https://www.youtube.com/playlist?list=$id"
            }

            segments.size == 1 && decodePathSegment(segments.single())?.startsWith('@') == true -> {
                val handle = decodePathSegment(segments.single())!!.drop(1)
                if (!isValidChannelPart(handle)) return null
                "https://www.youtube.com/@$handle"
            }

            segments.size == 2 && segments.first() in setOf("channel", "c", "user") &&
                isValidChannelPart(segments.last()) ->
                "https://www.youtube.com/${segments.joinToString("/")}"

            else -> null
        }
    }

    private fun queryValues(rawQuery: String?, key: String): List<String> {
        if (rawQuery == null) return emptyList()
        return rawQuery.split('&').mapNotNull { component ->
            val pair = component.split('=', limit = 2)
            val name = runCatching {
                URLDecoder.decode(pair.first(), StandardCharsets.UTF_8.name())
            }.getOrNull() ?: return@mapNotNull null
            if (name != key) return@mapNotNull null
            runCatching {
                URLDecoder.decode(pair.getOrElse(1) { "" }, StandardCharsets.UTF_8.name())
            }.getOrNull()
        }
    }

    private fun decodePathSegment(segment: String): String? = runCatching {
        URLDecoder.decode(segment.replace("+", "%2B"), StandardCharsets.UTF_8.name())
    }.getOrNull()

    private fun isValidChannelPart(value: String): Boolean {
        val codePointCount = value.codePointCount(0, value.length)
        if (codePointCount !in 1..100) return false
        var index = 0
        while (index < value.length) {
            val codePoint = value.codePointAt(index)
            val type = Character.getType(codePoint)
            val isNumber = type == Character.DECIMAL_DIGIT_NUMBER.toInt() ||
                type == Character.LETTER_NUMBER.toInt() ||
                type == Character.OTHER_NUMBER.toInt()
            val isMark = type == Character.NON_SPACING_MARK.toInt() ||
                type == Character.COMBINING_SPACING_MARK.toInt() ||
                type == Character.ENCLOSING_MARK.toInt()
            if (!Character.isLetter(codePoint) && !isNumber && !isMark &&
                codePoint !in setOf('.'.code, '_'.code, '-'.code)
            ) return false
            index += Character.charCount(codePoint)
        }
        return true
    }
}
