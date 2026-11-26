package com.heykakaa.rooko

import java.net.URI
import java.net.URLDecoder
import java.nio.charset.StandardCharsets
import java.util.Locale

/** Canonicalizes only supported, exact-host YouTube destinations. */
internal object YoutubeDestinationUrlValidator {
    private val videoId = Regex("^[A-Za-z0-9_-]{11}$")
    private val playlistId = Regex("^[A-Za-z0-9_-]{1,128}$")
    private val channelPart = Regex("^[A-Za-z0-9._-]{1,100}$")
    private val hosts = setOf("youtube.com", "www.youtube.com", "m.youtube.com", "youtu.be")

    fun canonicalize(value: String?): String? {
        if (value.isNullOrBlank()) return null
        val uri = runCatching { URI(value.trim()) }.getOrNull() ?: return null
        if (!uri.isAbsolute ||
            !uri.scheme.equals("https", ignoreCase = true) ||
            !uri.rawUserInfo.isNullOrEmpty() ||
            uri.port !in setOf(-1, 443) ||
            uri.rawFragment != null
        ) return null

        val host = uri.host?.lowercase(Locale.ROOT) ?: return null
        if (host !in hosts) return null

        val rawPath = uri.rawPath ?: return null
        if (!rawPath.startsWith('/') || '%' in rawPath) return null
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
                "https://www.youtube.com/watch?v=$id"
            }

            segments.size == 1 && segments.single() == "playlist" -> {
                val ids = queryValues(uri.rawQuery, "list")
                val id = ids.singleOrNull()?.takeIf(playlistId::matches) ?: return null
                "https://www.youtube.com/playlist?list=$id"
            }

            segments.size == 1 && segments.single().startsWith('@') -> {
                val handle = segments.single().drop(1)
                if (!channelPart.matches(handle)) return null
                "https://www.youtube.com/@$handle"
            }

            segments.size == 2 && segments.first() in setOf("channel", "c", "user") &&
                channelPart.matches(segments.last()) ->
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
}
