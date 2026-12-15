package com.heykakaa.rooko

import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Bundle
import android.provider.Settings

/**
 * The Accessibility list, asking Settings to highlight Rooko's row. Android's own
 * details page needs a signature permission, so third-party apps cannot open it.
 */
object PaymentPauseDestination {
    private const val FRAGMENT_ARGS_KEY = ":settings:fragment_args_key"
    private const val SHOW_FRAGMENT_ARGS = ":settings:show_fragment_args"

    fun intent(context: Context): Intent {
        val component = ComponentName(context, SelectedAppAccessibilityService::class.java)
            .flattenToString()
        return Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS)
            .putExtra(FRAGMENT_ARGS_KEY, component)
            .putExtra(SHOW_FRAGMENT_ARGS, Bundle().apply { putString(FRAGMENT_ARGS_KEY, component) })
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
    }

    fun start(context: Context): Boolean =
        runCatching { context.startActivity(intent(context)); true }.getOrDefault(false)
}
