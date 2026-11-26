package com.heykakaa.rooko

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test
import java.net.URLEncoder
import java.nio.charset.StandardCharsets

class YoutubeDestinationUrlValidatorTest {
    @Test
    fun acceptsExactHttpsHostsAndSupportedRoutes() {
        assertEquals(
            "https://www.youtube.com/watch?v=Abcdef_1234",
            YoutubeDestinationUrlValidator.canonicalize(
                "https://m.youtube.com/watch?v=Abcdef_1234&feature=share",
            ),
        )
        assertEquals(
            "https://www.youtube.com/playlist?list=PL_abc-123",
            YoutubeDestinationUrlValidator.canonicalize(
                "https://youtube.com/playlist?list=PL_abc-123",
            ),
        )
        assertEquals(
            "https://www.youtube.com/@my.channel",
            YoutubeDestinationUrlValidator.canonicalize(
                "https://www.youtube.com/@my.channel",
            ),
        )
        assertEquals(
            "https://www.youtube.com/channel/UCabc_123",
            YoutubeDestinationUrlValidator.canonicalize(
                "https://m.youtube.com/channel/UCabc_123",
            ),
        )
    }

    @Test
    fun acceptsYoutuBeButRejectsShortsRoutes() {
        assertEquals(
            "https://www.youtube.com/watch?v=Abcdef_1234",
            YoutubeDestinationUrlValidator.canonicalize(
                "https://youtu.be/Abcdef_1234?si=share",
            ),
        )
        assertNull(
            YoutubeDestinationUrlValidator.canonicalize(
                "https://youtube.com/shorts/Abcdef_1234",
            ),
        )
    }

    @Test
    fun acceptsUnicodeAndPercentEncodedChannelHandlesButRejectsSeparatorsAndControls() {
        val handle = "@हिंदी_किताबें"
        val expected = "https://www.youtube.com/$handle"
        assertEquals(
            expected,
            YoutubeDestinationUrlValidator.canonicalize(
                "https://youtube.com/$handle",
            ),
        )
        val encodedHandle = URLEncoder.encode(handle, StandardCharsets.UTF_8.name())
            .replace("+", "%20")
        assertEquals(
            expected,
            YoutubeDestinationUrlValidator.canonicalize(
                "https://youtube.com/$encodedHandle",
            ),
        )
        listOf("%2Fother", "%5Cother", "%00").forEach { suffix ->
            assertNull(
                suffix,
                YoutubeDestinationUrlValidator.canonicalize(
                    "https://youtube.com/@handle$suffix",
                ),
            )
        }
    }

    @Test
    fun rejectsUnsafeOrMalformedUrls() {
        listOf(
            "http://youtube.com/watch?v=Abcdef_1234",
            "https://youtube.com.evil.test/watch?v=Abcdef_1234",
            "https://youtube.com@evil.test/watch?v=Abcdef_1234",
            "https://user:pass@youtube.com/watch?v=Abcdef_1234",
            "https://youtube.com:8443/watch?v=Abcdef_1234",
            "https://youtube.com/watch?v=Abcdef_1234#details",
            "https://youtube.com/watch?v=short",
            "https://youtube.com/watch?v=Abcdef_1234&v=OtherID_1234",
            "https://youtube.com/playlist?list=",
            "https://youtube.com/unknown/route",
            "https://youtube.com/%2fwatch?v=Abcdef_1234",
        ).forEach { url ->
            assertNull(url, YoutubeDestinationUrlValidator.canonicalize(url))
        }
    }
}
