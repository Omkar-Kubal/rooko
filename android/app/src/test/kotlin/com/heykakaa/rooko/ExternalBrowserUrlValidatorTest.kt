package com.heykakaa.rooko

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class ExternalBrowserUrlValidatorTest {
    @Test
    fun acceptsInstagramAndYoutubeHttpsLinks() {
        assertEquals(
            "https://www.instagram.com/explore/tags/fitness/",
            ExternalBrowserUrlValidator.canonicalize(
                "https://www.instagram.com/explore/tags/fitness/",
            ),
        )
        assertEquals(
            "https://www.youtube.com/results?search_query=fitness",
            ExternalBrowserUrlValidator.canonicalize(
                "https://www.youtube.com/results?search_query=fitness",
            ),
        )
    }

    @Test
    fun rejectsNonHttpsDeceptiveAndCredentialUrls() {
        listOf(
            "http://www.youtube.com/results?search_query=fitness",
            "https://youtube.com.evil.test/path",
            "https://youtube.com@evil.test/path",
            "https://user@youtube.com/path",
            "https://youtube.com:8443/path",
            "https://youtube.com/path#fragment",
        ).forEach { url ->
            assertNull(url, ExternalBrowserUrlValidator.canonicalize(url))
        }
    }
}
