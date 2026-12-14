package com.heykakaa.rooko

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File

class RookCountPoseTest {
    @Test
    fun `combined count selects the five fixed counter bands`() {
        listOf(
            0 to RookCountPose.READY,
            49 to RookCountPose.READY,
            50 to RookCountPose.STRAINED,
            99 to RookCountPose.STRAINED,
            100 to RookCountPose.INJURED,
            149 to RookCountPose.INJURED,
            150 to RookCountPose.QUEASY,
            199 to RookCountPose.QUEASY,
            200 to RookCountPose.VOMITING,
            1000 to RookCountPose.VOMITING,
        ).forEach { (count, expected) ->
            assertEquals("count $count", expected, RookCountPose.fromCount(count))
        }
    }

    @Test(expected = IllegalArgumentException::class)
    fun `negative count is rejected`() {
        RookCountPose.fromCount(-1)
    }

    @Test
    fun `each band uses bundled Paper eye assets`() {
        val names = mapOf(
            RookCountPose.READY to "bright",
            RookCountPose.STRAINED to "locked-in",
            RookCountPose.INJURED to "glazed",
            RookCountPose.QUEASY to "drifting",
            RookCountPose.VOMITING to "spiral",
        )
        val repository = generateSequence(File(requireNotNull(System.getProperty("user.dir"))).canonicalFile) {
            it.parentFile
        }.first { File(it, "pubspec.yaml").isFile }
        val pubspec = File(repository, "pubspec.yaml").readText()

        names.forEach { (pose, name) ->
            assertEquals("rook-eyes-$name.svg", pose.svgAsset)
            assertEquals("rook-eyes-$name-512.png", pose.pngAsset)
            listOf(pose.svgPath, pose.pngPath).forEach { bundledPath ->
                val sourcePath = bundledPath.removePrefix("flutter_assets/")
                assertTrue(sourcePath, File(repository, sourcePath).isFile)
                assertTrue("$sourcePath missing from pubspec", pubspec.contains("- $sourcePath"))
            }
        }
    }
}
