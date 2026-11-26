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
        assertNull(YoutubeSearchQueryValidator.normalize("x".repeat(201)))
        assertEquals("😀".repeat(200), YoutubeSearchQueryValidator.normalize("😀".repeat(200)))
    }
}
