package com.heykakaa.rooko

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class YoutubeSearchQueryValidatorTest {
    @Test
    fun acceptsTrimmedUnicodeSearchText() {
        assertEquals("हिंदी & fitness", YoutubeSearchQueryValidator.normalize("  हिंदी & fitness  "))
    }

    @Test
    fun rejectsBlankControlAndOverlongSearchText() {
        assertNull(YoutubeSearchQueryValidator.normalize("   "))
        assertNull(YoutubeSearchQueryValidator.normalize("one\ntwo"))
        assertNull(YoutubeSearchQueryValidator.normalize("query\t"))
        assertNull(YoutubeSearchQueryValidator.normalize("\nquery"))
        assertNull(YoutubeSearchQueryValidator.normalize("query\u0085"))
        assertNull(YoutubeSearchQueryValidator.normalize("x".repeat(201)))
        assertNull(YoutubeSearchQueryValidator.normalize(" ".repeat(201) + "x"))
        assertEquals("😀".repeat(200), YoutubeSearchQueryValidator.normalize("😀".repeat(200)))
    }
}
