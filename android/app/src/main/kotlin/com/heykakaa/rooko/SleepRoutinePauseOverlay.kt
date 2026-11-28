package com.heykakaa.rooko

import android.animation.ValueAnimator
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.graphics.PixelFormat
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.view.Gravity
import android.view.View
import android.view.WindowManager
import android.view.animation.AccelerateDecelerateInterpolator
import android.widget.FrameLayout
import android.widget.ImageView
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView
import java.time.LocalDate
import java.time.ZonedDateTime
import java.util.Locale
import kotlin.math.max

/** Touchable, service-owned pause surface shown only over a recognized active short-form feed. */
internal class SleepRoutinePauseOverlay(
    private val context: Context,
    private val onCancelTonight: (LocalDate) -> Boolean,
    private val onWindowDetached: () -> Unit,
) {
    private val windowManager = context.getSystemService(Context.WINDOW_SERVICE) as WindowManager
    private val handler = android.os.Handler(android.os.Looper.getMainLooper())
    private var window: View? = null
    private var countdownView: TextView? = null
    private var bubbleOverlayView: ImageView? = null
    private var bubblePulseAnimator: ValueAnimator? = null
    private var activeEndMillis = 0L
    private var activeStartDate: LocalDate? = null
    private var activeAppId: String? = null
    private var activeCount: Int? = null

    init {
        // Decode the bundled fonts off the main thread so the first pause draws promptly.
        Thread({ RookoTypefaces.preload(context) }, "rooko-typefaces").start()
    }

    /**
     * True from a successful `addView` until removal. Attachment happens on a later frame, so
     * checking `isAttachedToWindow` here let repeated feed events add duplicate windows that
     * `hide()` could never remove.
     */
    val isShowing: Boolean
        get() = window != null

    fun show(
        until: ZonedDateTime,
        occurrenceStartDate: LocalDate,
        appId: String,
    ): Boolean = showSurface(until, occurrenceStartDate, appId, null)

    fun showCountLimit(count: Int, appId: String): Boolean =
        showSurface(null, null, appId, count)

    fun showBoth(
        until: ZonedDateTime,
        occurrenceStartDate: LocalDate,
        appId: String,
        count: Int,
    ): Boolean = showSurface(until, occurrenceStartDate, appId, count)

    private fun showSurface(
        until: ZonedDateTime?,
        occurrenceStartDate: LocalDate?,
        appId: String,
        count: Int?,
    ): Boolean {
        val endMillis = until?.toInstant()?.toEpochMilli() ?: 0L
        if (isShowing && activeEndMillis == endMillis &&
            activeStartDate == occurrenceStartDate && activeAppId == appId && activeCount == count
        ) {
            return true
        }
        hide()

        val screenHeight = context.resources.displayMetrics.heightPixels
        val surfaceHeight = (screenHeight * PAUSE_SURFACE_HEIGHT_RATIO).toInt()
        val countdown = textView("00:00:00", 56f, Color.WHITE, bold = true).apply {
            fontFeatureSettings = "tnum"
            letterSpacing = -0.01f
            gravity = Gravity.CENTER
            contentDescription = "Time remaining until the schedule ends"
            if (until != null) countdownView = this
        }
        val center = LinearLayout(context).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER_HORIZONTAL
            importantForAccessibility = View.IMPORTANT_FOR_ACCESSIBILITY_YES
            addView(textView(if (until != null) "Tonight’s pause" else "Daily count limit", 22f, Color.WHITE, bold = true).apply {
                gravity = Gravity.CENTER
            })
            addView(spacer(4))
            addView(textView(
                if (count != null) "Today's Reels and Shorts limit is reached" else pausedFeedLabel(appId),
                14f,
                Color.rgb(189, 189, 189),
            ).apply {
                gravity = Gravity.CENTER
            })
            if (until != null && count != null) {
                addView(spacer(4))
                addView(textView("Sleep Routine is active too", 14f, Color.rgb(189, 189, 189)))
            }
            addView(spacer(12))
            addView(FrameLayout(context).apply {
                val artworkSize = 212.dp()
                addView(ImageView(context).apply {
                    setImageResource(if (until != null) R.drawable.rooko_sleep_routine else countPoseResource(count ?: 0))
                    scaleType = ImageView.ScaleType.FIT_CENTER
                    contentDescription = if (until != null) "Rook resting" else "Rook at today's count"
                    importantForAccessibility = View.IMPORTANT_FOR_ACCESSIBILITY_YES
                }, FrameLayout.LayoutParams(artworkSize, artworkSize))
                if (until != null) {
                    val bubbleImage = ImageView(context).apply {
                        setImageResource(R.drawable.rooko_sleep_routine_bubble)
                        scaleType = ImageView.ScaleType.FIT_CENTER
                        alpha = 0f
                        importantForAccessibility = View.IMPORTANT_FOR_ACCESSIBILITY_NO
                    }
                    bubbleOverlayView = bubbleImage
                    addView(bubbleImage, FrameLayout.LayoutParams(artworkSize, artworkSize))
                }
                layoutParams = LinearLayout.LayoutParams(artworkSize, artworkSize)
            })
            addView(spacer(4))
            if (until != null) {
                addView(
                    textView("UNTIL YOUR SCHEDULE ENDS", 12f, Color.rgb(189, 189, 189), bold = true)
                        .apply { letterSpacing = 0.1f },
                )
                addView(spacer(2))
                addView(countdown)
            }
            addView(spacer(14))
            addView(textView("You’ve got this.", 16f, Color.WHITE, bold = true).apply {
                gravity = Gravity.CENTER
            })
        }

        val actionMessage = textView(
            if (until != null) "Skips tonight only. Your weekly schedule stays on." else "",
            12f,
            Color.rgb(189, 189, 189),
        )
        val actions = LinearLayout(context).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER_HORIZONTAL
            addView(actionButton("Return to Rooko", primary = true) {
                val launch = Intent(context, MainActivity::class.java).apply {
                    if (count != null) putExtra("open_daily_count_limit", true)
                    addFlags(
                        Intent.FLAG_ACTIVITY_NEW_TASK or
                            Intent.FLAG_ACTIVITY_CLEAR_TOP or
                            Intent.FLAG_ACTIVITY_SINGLE_TOP,
                    )
                }
                if (runCatching { context.startActivity(launch) }.isSuccess) {
                    hide()
                } else {
                    actionMessage.text = "Could not open Rooko. Try again."
                }
            })
            if (until != null && occurrenceStartDate != null) {
                addView(spacer(10))
                addView(actionButton("Cancel tonight", primary = false) {
                    val startDate = activeStartDate ?: occurrenceStartDate
                    if (onCancelTonight(startDate)) {
                        if (count == null) hide()
                    } else {
                        actionMessage.text = "Could not cancel tonight. Try again."
                    }
                })
            }
            addView(spacer(8))
            addView(actionMessage)
        }

        val surface = LinearLayout(context).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER_HORIZONTAL
            setPadding(24.dp(), 22.dp(), 24.dp(), 18.dp())
            background = roundedBackground(Color.rgb(16, 16, 16), 28.dp().toFloat())
            importantForAccessibility = View.IMPORTANT_FOR_ACCESSIBILITY_YES
            val centerScroll = ScrollView(context).apply {
                isFillViewport = false
                addView(center)
            }
            addView(
                centerScroll,
                LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.MATCH_PARENT,
                    0,
                    1f,
                ),
            )
            addView(actions, LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT)
        }

        val root = FrameLayout(context).apply {
            setBackgroundColor(Color.argb(214, 0, 0, 0))
            isClickable = true
            isFocusable = true
            importantForAccessibility = View.IMPORTANT_FOR_ACCESSIBILITY_YES
            addView(
                surface,
                FrameLayout.LayoutParams(
                    WindowManager.LayoutParams.MATCH_PARENT,
                    surfaceHeight,
                    Gravity.CENTER,
                ),
            )
        }
        val parameters = WindowManager.LayoutParams(
            WindowManager.LayoutParams.MATCH_PARENT,
            WindowManager.LayoutParams.MATCH_PARENT,
            WindowManager.LayoutParams.TYPE_ACCESSIBILITY_OVERLAY,
            WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN or
                WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE,
            PixelFormat.TRANSLUCENT,
        ).apply {
            gravity = Gravity.TOP or Gravity.START
        }
        root.addOnAttachStateChangeListener(object : View.OnAttachStateChangeListener {
            override fun onViewAttachedToWindow(view: View) = Unit

            override fun onViewDetachedFromWindow(view: View) {
                if (window !== root) return
                window = null
                clearWindowState()
                onWindowDetached()
            }
        })
        window = root
        activeEndMillis = endMillis
        activeStartDate = occurrenceStartDate
        activeAppId = appId
        activeCount = count
        return try {
            windowManager.addView(root, parameters)
            root.post {
                if (window === root) bubbleOverlayView?.let(::startBubblePulse)
            }
            if (until != null) updateCountdown()
            true
        } catch (_: SecurityException) {
            hide()
            false
        } catch (_: WindowManager.BadTokenException) {
            hide()
            false
        } catch (_: IllegalStateException) {
            hide()
            false
        }
    }

    fun hide() {
        val current = window
        window = null
        clearWindowState()
        if (current == null) return
        try {
            windowManager.removeViewImmediate(current)
        } catch (_: IllegalArgumentException) {
            // Android may already have removed the accessibility window.
        } catch (_: IllegalStateException) {
            // The service may disconnect while its window is being removed.
        }
    }

    private fun clearWindowState() {
        handler.removeCallbacks(countdownTick)
        bubblePulseAnimator?.cancel()
        bubblePulseAnimator = null
        bubbleOverlayView = null
        countdownView = null
        activeEndMillis = 0L
        activeStartDate = null
        activeAppId = null
        activeCount = null
    }

    private fun updateCountdown() {
        val remainingMillis = max(0L, activeEndMillis - System.currentTimeMillis())
        val totalSeconds = (remainingMillis + 999L) / 1_000L
        val hours = totalSeconds / 3_600L
        val minutes = (totalSeconds % 3_600L) / 60L
        val seconds = totalSeconds % 60L
        val value = String.format(Locale.getDefault(), "%02d:%02d:%02d", hours, minutes, seconds)
        countdownView?.text = value
        countdownView?.contentDescription =
            "${hours} hours, ${minutes} minutes, ${seconds} seconds until the schedule ends"
        if (remainingMillis > 0L) handler.postDelayed(countdownTick, COUNTDOWN_TICK_MILLIS)
    }

    private val countdownTick = Runnable { updateCountdown() }

    private fun startBubblePulse(bubble: ImageView) {
        bubble.alpha = 0f
        bubble.scaleX = 1f
        bubble.scaleY = 1f
        if (!ValueAnimator.areAnimatorsEnabled()) return

        bubblePulseAnimator = ValueAnimator.ofFloat(0f, 1f).apply {
            duration = BUBBLE_PULSE_DURATION_MILLIS
            repeatCount = ValueAnimator.INFINITE
            repeatMode = ValueAnimator.REVERSE
            interpolator = AccelerateDecelerateInterpolator()
            addUpdateListener { animator ->
                val progress = animator.animatedValue as Float
                bubble.alpha = MAX_BUBBLE_OVERLAY_ALPHA * progress
            }
            start()
        }
    }

    private fun actionButton(label: String, primary: Boolean, onClick: () -> Unit) =
        TextView(context).apply {
            text = label
            textSize = 14f
            typeface = RookoTypefaces.semiBold(context)
            includeFontPadding = false
            gravity = Gravity.CENTER
            minHeight = 52.dp()
            setPadding(16.dp(), 12.dp(), 16.dp(), 12.dp())
            setTextColor(if (primary) Color.BLACK else Color.WHITE)
            background = roundedBackground(
                if (primary) Color.WHITE else Color.rgb(48, 48, 48),
                26.dp().toFloat(),
            )
            contentDescription = label
            isClickable = true
            isFocusable = true
            setOnClickListener { onClick() }
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT,
            )
        }

    private fun textView(text: String, sizeSp: Float, color: Int, bold: Boolean = false) =
        TextView(context).apply {
            this.text = text
            textSize = sizeSp
            setTextColor(color)
            typeface = if (bold) RookoTypefaces.semiBold(context) else RookoTypefaces.regular(context)
            // Google Sans carries tall ascent/descent padding; trim it to the design's line boxes.
            includeFontPadding = false
            gravity = Gravity.CENTER
            importantForAccessibility = View.IMPORTANT_FOR_ACCESSIBILITY_YES
        }

    private fun pausedFeedLabel(appId: String): String = when (appId) {
        "instagram" -> "Instagram Reels are paused"
        "youtube" -> "YouTube Shorts are paused"
        else -> "This short-form feed is paused"
    }

    private fun countPoseResource(count: Int): Int = when (RookCountPose.fromCount(count)) {
        RookCountPose.READY -> R.drawable.rooko_count_ready
        RookCountPose.STRAINED -> R.drawable.rooko_count_strained
        RookCountPose.INJURED -> R.drawable.rooko_count_injured
        RookCountPose.QUEASY -> R.drawable.rooko_count_queasy
        RookCountPose.VOMITING -> R.drawable.rooko_count_vomiting
    }

    private fun spacer(heightDp: Int) = View(context).apply {
        layoutParams = LinearLayout.LayoutParams(1, heightDp.dp())
        importantForAccessibility = View.IMPORTANT_FOR_ACCESSIBILITY_NO
    }

    private fun roundedBackground(color: Int, radiusPx: Float) =
        GradientDrawable().apply {
            setColor(color)
            cornerRadius = radiusPx
        }

    private fun Int.dp(): Int =
        (this * context.resources.displayMetrics.density).toInt()

    private companion object {
        const val PAUSE_SURFACE_HEIGHT_RATIO = 0.79
        const val COUNTDOWN_TICK_MILLIS = 1_000L
        const val BUBBLE_PULSE_DURATION_MILLIS = 2_200L
        const val MAX_BUBBLE_OVERLAY_ALPHA = 0.75f
    }
}

/**
 * Rooko's global UI font for native surfaces: the same Google Sans files Flutter bundles
 * (pubspec fonts, served from flutter_assets). Falls back to the system sans if unavailable.
 */
internal object RookoTypefaces {
    private const val FONT_DIR = "flutter_assets/assets/fonts/"
    private val cache = mutableMapOf<String, Typeface>()

    fun regular(context: Context): Typeface =
        load(context, "GoogleSans-Regular.ttf", Typeface.DEFAULT)

    fun semiBold(context: Context): Typeface =
        load(context, "GoogleSans-SemiBold.ttf", Typeface.DEFAULT_BOLD)

    fun preload(context: Context) {
        regular(context)
        semiBold(context)
    }

    @Synchronized
    private fun load(context: Context, file: String, fallback: Typeface): Typeface =
        cache.getOrPut(file) {
            runCatching { Typeface.createFromAsset(context.assets, FONT_DIR + file) }
                .getOrDefault(fallback)
        }
}
