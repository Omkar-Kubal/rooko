package com.heykakaa.rooko

import android.content.BroadcastReceiver
import android.content.Intent
import android.net.Uri
import org.junit.After
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [35])
class SupportedPackageChangeTest {
    private val controller = Robolectric.buildService(SelectedAppAccessibilityService::class.java)
    private val service = controller.create().get()

    @After
    fun tearDown() {
        setInstance(null)
    }

    @Test
    fun updatedSupportedAppDropsCachedFeedRecognition() {
        setInstance(service)
        recognized().add("instagram")

        receive(Intent.ACTION_PACKAGE_REPLACED, INSTAGRAM)

        assertFalse("instagram" in recognized())
    }

    @Test
    fun replacingRemovalAndUnrelatedPackagesKeepRecognition() {
        setInstance(service)
        recognized().add("instagram")

        receive(Intent.ACTION_PACKAGE_REMOVED, INSTAGRAM, replacing = true)
        receive(Intent.ACTION_PACKAGE_REPLACED, "com.example.other")

        assertTrue("instagram" in recognized())
    }

    @Test
    fun uninstallDropsRecognition() {
        setInstance(service)
        recognized().add("youtube")

        receive(Intent.ACTION_PACKAGE_REMOVED, YOUTUBE)

        assertFalse("youtube" in recognized())
    }

    private fun receive(action: String, packageName: String, replacing: Boolean = false) {
        val receiver = service.javaClass.getDeclaredField("packageChangeReceiver").run {
            isAccessible = true
            get(service) as BroadcastReceiver
        }
        val intent = Intent(action, Uri.fromParts("package", packageName, null))
            .putExtra(Intent.EXTRA_REPLACING, replacing)
        receiver.onReceive(service, intent)
    }

    @Suppress("UNCHECKED_CAST")
    private fun recognized(): MutableSet<String> =
        service.javaClass.getDeclaredField("recognizedFeedAppIds").run {
            isAccessible = true
            get(service) as MutableSet<String>
        }

    private fun setInstance(value: SelectedAppAccessibilityService?) {
        SelectedAppAccessibilityService::class.java.getDeclaredField("instance").apply {
            isAccessible = true
            set(null, value)
        }
    }

    private companion object {
        const val INSTAGRAM = "com.instagram.android"
        const val YOUTUBE = "com.google.android.youtube"
    }
}
