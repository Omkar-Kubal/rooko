package com.heykakaa.rooko

import java.net.URI
import java.util.Locale

/** Accepts only HTTPS links used by Rooko's saved Instagram and YouTube fallbacks. */
internal object ExternalBrowserUrlValidator {
    private val hosts = setOf(
        "instagram.com",
        "www.instagram.com",
        "youtube.com",
        "www.youtube.com",
    )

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
        return uri.toASCIIString()
    }
}
