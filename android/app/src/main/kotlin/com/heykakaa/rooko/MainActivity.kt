package com.heykakaa.rooko

import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.SystemClock
import android.provider.Settings
import androidx.core.splashscreen.SplashScreen.Companion.installSplashScreen
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.android.FlutterActivity
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.time.LocalDate
import java.util.Locale
import java.util.UUID

class MainActivity : FlutterActivity() {
    private lateinit var trackingChannel: MethodChannel
    private lateinit var sleepRoutineChannel: MethodChannel
    private lateinit var dailyCountLimitChannel: MethodChannel
    private var pendingDailyCountLimitOpen = false
    private var pendingNotificationPermissionResult: MethodChannel.Result? = null
    private val detectorVersionRegistry by lazy { DetectorVersionRegistry(applicationContext) }

    override fun onCreate(savedInstanceState: Bundle?) {
        val splashScreen = installSplashScreen()
        val splashStartedAtMillis = SystemClock.elapsedRealtime()
        splashScreen.setKeepOnScreenCondition {
            SystemClock.elapsedRealtime() - splashStartedAtMillis <
                SPLASH_SCREEN_MIN_DURATION_MILLIS
        }
        pendingDailyCountLimitOpen = intent?.getBooleanExtra(OPEN_DAILY_COUNT_LIMIT_EXTRA, false) == true
        super.onCreate(savedInstanceState)
        detectorVersionRegistry.refreshAsync { registry ->
            SelectedAppAccessibilityService.updateRunningDetectorRegistry(registry)
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        if (intent.getBooleanExtra(OPEN_DAILY_COUNT_LIMIT_EXTRA, false)) {
            pendingDailyCountLimitOpen = true
            if (::dailyCountLimitChannel.isInitialized) {
                dailyCountLimitChannel.invokeMethod("pendingOpenChanged", null)
            }
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode != NOTIFICATION_PERMISSION_REQUEST_CODE) return
        val pending = pendingNotificationPermissionResult ?: return
        pendingNotificationPermissionResult = null
        pending.success(grantResults.firstOrNull() == PackageManager.PERMISSION_GRANTED)
    }

    /** True when granted or not needed (below API 33). Asked only from the in-app pause. */
    private fun requestNotificationPermission(result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU ||
            checkSelfPermission(android.Manifest.permission.POST_NOTIFICATIONS) ==
            PackageManager.PERMISSION_GRANTED
        ) {
            result.success(true)
            return
        }
        if (pendingNotificationPermissionResult != null) {
            result.success(false)
            return
        }
        pendingNotificationPermissionResult = result
        requestPermissions(
            arrayOf(android.Manifest.permission.POST_NOTIFICATIONS),
            NOTIFICATION_PERMISSION_REQUEST_CODE,
        )
    }

    override fun onResume() {
        super.onResume()
        SelectedAppAccessibilityService.onHostActivityResumed()
        SelectedAppAccessibilityService.hideFloatingCounter()
    }

    /** Flutter reconciles Rooko Pro with Google Play and mirrors the result here. */
    private fun handleProMethod(call: MethodCall, result: MethodChannel.Result) {
        val store = ProEntitlementStore(applicationContext)
        when (call.method) {
            "getEntitlement" -> result.success(store.isActive())
            "setEntitlement" -> {
                val active = call.argument<Boolean>("active") == true
                if (store.setActive(active)) {
                    SelectedAppAccessibilityService.updateSleepRoutineState(this)
                }
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        trackingChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            TRACKING_CHANNEL,
        )
        trackingChannel.setMethodCallHandler(::handleTrackingMethod)
        sleepRoutineChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            SLEEP_ROUTINE_CHANNEL,
        )
        sleepRoutineChannel.setMethodCallHandler(::handleSleepRoutineMethod)
        dailyCountLimitChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            DAILY_COUNT_LIMIT_CHANNEL,
        )
        dailyCountLimitChannel.setMethodCallHandler(::handleDailyCountLimitMethod)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, PRO_CHANNEL)
            .setMethodCallHandler(::handleProMethod)
    }

    private fun handleDailyCountLimitMethod(call: MethodCall, result: MethodChannel.Result) {
        try {
            val store = DailyCountLimitStore(applicationContext)
            when (call.method) {
                "consumePendingOpen" -> {
                    result.success(pendingDailyCountLimitOpen)
                    pendingDailyCountLimitOpen = false
                    intent?.removeExtra(OPEN_DAILY_COUNT_LIMIT_EXTRA)
                }
                "getSnapshot" -> result.success(buildDailyCountLimitSnapshot(store))
                "saveConfig" -> {
                    val enabled = call.argument<Boolean>("enabled") ?: false
                    val limit = call.argument<Int>("limit")
                        ?: throw IllegalArgumentException("A limit is required")
                    if (enabled && !store.load().config.enabled) requireDailyCountLimitAccess()
                    store.saveConfig(DailyCountLimitConfig(enabled, limit))
                    SelectedAppAccessibilityService.updateDailyCountLimitState(this)
                    result.success(null)
                }
                "setEnabled" -> {
                    val enabled = call.argument<Boolean>("enabled") == true
                    if (enabled) requireDailyCountLimitAccess()
                    store.setEnabled(enabled)
                    SelectedAppAccessibilityService.updateDailyCountLimitState(this)
                    result.success(null)
                }
                "setDisclosureConsent" -> {
                    store.setDisclosureConsent(call.argument<Boolean>("accepted") == true)
                    SelectedAppAccessibilityService.updateDailyCountLimitState(this)
                    result.success(null)
                }
                "unblockForToday" -> {
                    val state = store.load()
                    val today = LocalDate.now()
                    val total = dailyCountLimitTotal(today)
                    require(DailyCountLimitEvaluator.evaluate(state, total, today) ==
                        DailyCountLimitDecision.Reached) { "The limit has not been reached" }
                    store.unblockForToday(today)
                    SelectedAppAccessibilityService.updateDailyCountLimitState(this)
                    result.success(null)
                }
                "openAccessibilitySettings" -> result.success(openSleepRoutineAccessibilitySettings())
                else -> result.notImplemented()
            }
        } catch (error: Exception) {
            result.error("DAILY_COUNT_LIMIT_ERROR", error.message ?: "Limit request failed.", null)
        }
    }

    private fun requireDailyCountLimitAccess() {
        require(trackingPreferences().getBoolean(
            SelectedAppAccessibilityService.CONSENT_ACKNOWLEDGED_KEY, false,
        )) { "Tracking consent is required" }
        require(SelectedAppAccessibilityService.isEnabled(this) &&
            SelectedAppAccessibilityService.isOperational(this)) {
            "Rooko Accessibility must be running"
        }
    }

    private fun dailyCountLimitTotal(today: LocalDate): Int? =
        dailyCountLimitAppCounts(today)?.values?.sum()

    /** Today's counted items per selected app, or null when the local store cannot be read. */
    private fun dailyCountLimitAppCounts(today: LocalDate): Map<String, Int>? = runCatching {
        val selected = trackingPreferences().getStringSet(
            SelectedAppAccessibilityService.SELECTED_APP_IDS_KEY, emptySet(),
        ).orEmpty()
        val counts = ProgressRepositoryProvider.get(this).countsFor(today.toString(), selected)
        selected.associateWith { appId -> counts[appId]?.countedCount ?: 0 }
    }.getOrNull()

    private fun buildDailyCountLimitSnapshot(store: DailyCountLimitStore): Map<String, Any?> {
        val today = LocalDate.now()
        val state = store.load()
        val selected = trackingPreferences().getStringSet(
            SelectedAppAccessibilityService.SELECTED_APP_IDS_KEY, emptySet(),
        ).orEmpty()
        val registry = detectorVersionRegistry.readVerified()
        val appCounts = dailyCountLimitAppCounts(today)
        val targets = SupportedAppsNative.all.associate { app ->
            val version = installedVersion(app.packageName)
            val profile = version?.let {
                SleepRoutineFeedProfiles.resolve(app.packageName, it, registry)
            }
            app.appId to mapOf(
                "selected" to (app.appId in selected),
                "installed" to (version != null),
                "available" to (profile != null),
                "estimated" to (profile?.estimated == true),
                "count" to appCounts?.get(app.appId),
            )
        }
        val total = appCounts?.values?.sum()
        val trackingConsent = trackingPreferences().getBoolean(
            SelectedAppAccessibilityService.CONSENT_ACKNOWLEDGED_KEY, false,
        )
        val accessibilityEnabled = SelectedAppAccessibilityService.isEnabled(this)
        val serviceOperational = SelectedAppAccessibilityService.isOperational(this)
        val decision = DailyCountLimitEvaluator.evaluate(state, total, today)
        val status = when {
            !state.config.enabled -> "disabled"
            !state.disclosureAccepted -> "needsConsent"
            !trackingConsent || selected.isEmpty() -> "needsTracking"
            !accessibilityEnabled -> "needsAccessibility"
            !serviceOperational -> "serviceUnavailable"
            total == null -> "unavailableTotal"
            decision == DailyCountLimitDecision.Unblocked -> "unblocked"
            targets.values.none { target ->
                target["selected"] == true && target["available"] == true
            } -> "recognitionUnavailable"
            decision == DailyCountLimitDecision.Reached &&
                SelectedAppAccessibilityService.isDailyCountLimitOverlayUnavailable() ->
                "pauseUnavailable"
            decision == DailyCountLimitDecision.Reached -> "reached"
            else -> "below"
        }
        return mapOf(
            "schemaVersion" to 1,
            "enabled" to state.config.enabled,
            "limit" to state.config.limit,
            "disclosureAccepted" to state.disclosureAccepted,
            "trackingConsent" to trackingConsent,
            "accessibilityEnabled" to accessibilityEnabled,
            "serviceOperational" to serviceOperational,
            "total" to total,
            "status" to status,
            "targets" to targets,
        )
    }

    private fun handleSleepRoutineMethod(call: MethodCall, result: MethodChannel.Result) {
        try {
            val store = SleepRoutineStore(applicationContext)
            when (call.method) {
                "getSnapshot" -> result.success(buildSleepRoutineSnapshot(store))
                "saveSchedule" -> {
                    val input = call.argument<Map<String, Any?>>("schedule")
                        ?: throw IllegalArgumentException("A schedule is required")
                    val schedule = SleepRoutineSchedule(
                        enabled = input["enabled"] as? Boolean ?: false,
                        targetAppIds = (input["targetAppIds"] as? List<*>)
                            .orEmpty().filterIsInstance<String>().toSet(),
                        weekdays = (input["weekdays"] as? List<*>)
                            .orEmpty().mapNotNull { value ->
                                (value as? Number)?.toInt()?.let {
                                    runCatching { java.time.DayOfWeek.of(it) }.getOrNull()
                                }
                            }.toSet(),
                        startMinuteOfDay = (input["startMinuteOfDay"] as? Number)?.toInt()
                            ?: SleepRoutineSchedule.DEFAULT_START_MINUTE,
                        endMinuteOfDay = (input["endMinuteOfDay"] as? Number)?.toInt()
                            ?: SleepRoutineSchedule.DEFAULT_END_MINUTE,
                    )
                    if (schedule.enabled && !store.load().disclosureAccepted) {
                        throw IllegalStateException("Sleep Routine disclosure is required")
                    }
                    store.saveSchedule(schedule)
                    SelectedAppAccessibilityService.updateSleepRoutineState(this)
                    result.success(null)
                }
                "setDisclosureConsent" -> {
                    store.setDisclosureConsent(call.argument<Boolean>("accepted") == true)
                    SelectedAppAccessibilityService.updateSleepRoutineState(this)
                    result.success(null)
                }
                "setEnabled" -> {
                    store.setEnabled(call.argument<Boolean>("enabled") == true)
                    SelectedAppAccessibilityService.updateSleepRoutineState(this)
                    result.success(null)
                }
                "cancelCurrentOccurrence" -> {
                    val cancelled = store.cancelCurrentOccurrence()
                    SelectedAppAccessibilityService.updateSleepRoutineState(this)
                    result.success(cancelled?.toString())
                }
                "openAccessibilitySettings" -> result.success(openSleepRoutineAccessibilitySettings())
                else -> result.notImplemented()
            }
        } catch (error: Exception) {
            result.error(
                "SLEEP_ROUTINE_ERROR",
                error.message ?: "Sleep Routine request failed.",
                null,
            )
        }
    }

    private fun buildSleepRoutineSnapshot(store: SleepRoutineStore): Map<String, Any?> {
        val now = java.time.ZonedDateTime.now()
        val state = store.load(now)
        val registry = detectorVersionRegistry.readVerified()
        val targets = SupportedAppsNative.all.associate { app ->
            val versionName = installedVersion(app.packageName)
            val sleepProfile = versionName?.let {
                SleepRoutineFeedProfiles.resolve(app.packageName, it, registry)
            }
            app.appId to mapOf(
                "installed" to (versionName != null),
                "profileSupported" to (sleepProfile != null),
                "profileEstimated" to (sleepProfile?.estimated == true),
            )
        }
        val accessibilityEnabled = SelectedAppAccessibilityService.isEnabled(this)
        val serviceOperational = SelectedAppAccessibilityService.isOperational()
        val missingProfile = state.schedule.targetAppIds.any { appId ->
            val target = targets[appId] as? Map<*, *>
            target?.get("profileSupported") != true
        }
        val status = when {
            !state.schedule.enabled -> "disabled"
            !state.disclosureAccepted -> "needsConsent"
            !accessibilityEnabled -> "needsAccessibility"
            !serviceOperational -> "serviceUnavailable"
            missingProfile -> "unsupportedProfile"
            SleepRoutineScheduleEvaluator.currentWindow(state.schedule, now)
                ?.startDate in state.cancelledOccurrenceStartDates -> "cancelledTonight"
            SelectedAppAccessibilityService.isSleepRoutineOverlayUnavailable() -> "overlayUnavailable"
            else -> "ready"
        }
        val nextWindow = SleepRoutineScheduleEvaluator.nextWindow(
            state.schedule,
            now,
            state.cancelledOccurrenceStartDates,
        )
        return mapOf(
            "schemaVersion" to 1,
            "schedule" to mapOf(
                "enabled" to state.schedule.enabled,
                "targetAppIds" to state.schedule.targetAppIds.sorted(),
                "weekdays" to state.schedule.weekdays.map { it.value }.sorted(),
                "startMinuteOfDay" to state.schedule.startMinuteOfDay,
                "endMinuteOfDay" to state.schedule.endMinuteOfDay,
            ),
            "disclosureAccepted" to state.disclosureAccepted,
            "accessibilityEnabled" to accessibilityEnabled,
            "serviceOperational" to serviceOperational,
            "status" to status,
            "targets" to targets,
            "nextWindowStartMillis" to nextWindow?.startsAt?.toInstant()?.toEpochMilli(),
            "nextWindowEndMillis" to nextWindow?.endsAt?.toInstant()?.toEpochMilli(),
        )
    }

    private fun openSleepRoutineAccessibilitySettings(): Boolean = try {
        startActivity(Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS))
        true
    } catch (_: Exception) {
        false
    }

    private fun handleTrackingMethod(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "setSelectedApps" -> {
                val appIds = call.argument<List<String>>("appIds")
                    .orEmpty()
                    .filter { SupportedAppsNative.byId(it) != null }
                    .toSet()
                trackingPreferences().edit()
                    .putStringSet(
                        SelectedAppAccessibilityService.SELECTED_APP_IDS_KEY,
                        appIds,
                    )
                    .apply()
                SelectedAppAccessibilityService.updateRunningInstance(appIds)
                result.success(null)
            }

            "setTrackingConsentAcknowledged" -> {
                val acknowledged = call.argument<Boolean>("acknowledged") ?: false
                trackingPreferences().edit().apply {
                    putBoolean(
                        SelectedAppAccessibilityService.CONSENT_ACKNOWLEDGED_KEY,
                        acknowledged,
                    )
                    if (!acknowledged) putBoolean(
                        SelectedAppAccessibilityService.BUBBLE_ENABLED_KEY,
                        false,
                    )
                }.apply()
                val selectedAppIds = trackingPreferences().getStringSet(
                    SelectedAppAccessibilityService.SELECTED_APP_IDS_KEY,
                    emptySet(),
                ).orEmpty()
                SelectedAppAccessibilityService.updateRunningInstance(selectedAppIds)
                result.success(null)
            }

            "getTrackingSnapshot" -> {
                val appIds = call.argument<List<String>>("appIds")
                    ?.toSet()
                    ?: trackingPreferences().getStringSet(
                        SelectedAppAccessibilityService.SELECTED_APP_IDS_KEY,
                        emptySet(),
                    ).orEmpty()
                val cachedRegistry = detectorVersionRegistry.readVerified()
                val installedVersions = SupportedAppsNative.all.mapNotNull { app ->
                    installedVersion(app.packageName)?.let { app.packageName to it }
                }
                val cacheNeedsVersionLookup = installedVersions.any { (packageName, versionName) ->
                    cachedRegistry?.entryFor(packageName, versionName) == null
                }
                if (cacheNeedsVersionLookup) {
                    detectorVersionRegistry.refreshAsync { registry ->
                        SelectedAppAccessibilityService.updateRunningDetectorRegistry(registry)
                        runOnUiThread {
                            result.success(buildTrackingSnapshot(appIds, registry))
                        }
                    }
                } else {
                    result.success(buildTrackingSnapshot(appIds, cachedRegistry))
                    detectorVersionRegistry.refreshAsync { registry ->
                        SelectedAppAccessibilityService.updateRunningDetectorRegistry(registry)
                    }
                }
            }

            "queryProgress" -> queryProgress(call, result)
            "addCorrection" -> addCorrection(call, result)
            "undoCorrection" -> undoCorrection(call, result)

            "setBubbleEnabled" -> {
                val enabled = call.argument<Boolean>("enabled") ?: false
                if (enabled && !trackingPreferences().getBoolean(
                        SelectedAppAccessibilityService.CONSENT_ACKNOWLEDGED_KEY, false,
                    )
                ) {
                    result.error("CONSENT_REQUIRED", "Set up tracking before the counter.", null)
                    return
                }
                trackingPreferences().edit()
                    .putBoolean(SelectedAppAccessibilityService.BUBBLE_ENABLED_KEY, enabled)
                    .apply()
                val selected = trackingPreferences().getStringSet(
                    SelectedAppAccessibilityService.SELECTED_APP_IDS_KEY, emptySet(),
                ).orEmpty()
                SelectedAppAccessibilityService.updateRunningInstance(selected)
                result.success(null)
            }

            "openOverlaySettings" -> {
                result.success(openOverlaySettings())
            }

            "openAccessibilitySettings" -> {
                result.success(openAccessibilitySettings())
            }

            "pauseForPayment" -> {
                result.success(SelectedAppAccessibilityService.requestPaymentPause())
            }

            "requestNotificationPermission" -> requestNotificationPermission(result)

            "openPaymentPauseSettings" -> {
                result.success(PaymentPauseDestination.start(this))
            }

            "openSupportedApp" -> {
                result.success(openSupportedApp(call.argument<String>("appId")))
            }

            "openInstagramProfile" -> {
                result.success(openInstagramProfile(call.argument<String>("handle")))
            }

            "openInstagramHashtag" -> {
                result.success(openInstagramHashtag(call.argument<String>("tag")))
            }

            "openYoutubeDestination" -> {
                result.success(openYoutubeDestination(call.argument<String>("url")))
            }

            "openYoutubeSearch" -> {
                result.success(openYoutubeSearch(call.argument<String>("query")))
            }

            "openExternalBrowser" -> {
                result.success(openExternalBrowser(call.argument<String>("url")))
            }

            "openSupportedAppSettings" -> {
                result.success(openSupportedAppSettings(call.argument<String>("appId")))
            }

            "openSupportEmail" -> {
                result.success(openSupportEmail(call.argument<String>("kind")))
            }

            else -> result.notImplemented()
        }
    }

    private fun queryProgress(call: MethodCall, result: MethodChannel.Result) {
        val startDate = call.argument<String>("startDate")
        val endDate = call.argument<String>("endDate")
        if (startDate == null || endDate == null) {
            result.error("INVALID_ARGUMENT", "A start and end date are required.", null)
            return
        }
        runCatching {
            ProgressRepositoryProvider.get(this).queryProgress(startDate, endDate)
        }.onSuccess { days ->
            result.success(
                mapOf(
                    "schemaVersion" to PROGRESS_SCHEMA_VERSION,
                    "checkedAtMillis" to System.currentTimeMillis(),
                    "days" to days.map(::progressDayMap),
                ),
            )
        }.onFailure { error ->
            val code = if (error is IllegalArgumentException) "INVALID_ARGUMENT"
                else "PROGRESS_UNAVAILABLE"
            result.error(code, error.message ?: "Progress is unavailable.", null)
        }
    }

    private fun addCorrection(call: MethodCall, result: MethodChannel.Result) {
        val localDate = call.argument<String>("localDate")
        val appId = call.argument<String>("appId")
        val delta = (call.argument<Any>("delta") as? Number)?.toInt()
        if (localDate == null || appId == null || delta == null) {
            result.error("INVALID_ARGUMENT", "Date, app, and change are required.", null)
            return
        }
        runCatching {
            ProgressRepositoryProvider.get(this).addCorrection(
                localDate = localDate,
                appId = appId,
                delta = delta,
                reason = call.argument("reason"),
                createdAtMillis = System.currentTimeMillis(),
            )
        }.onSuccess { correction ->
            result.success(
                mapOf(
                    "schemaVersion" to PROGRESS_SCHEMA_VERSION,
                    "correction" to correctionMap(correction),
                ),
            )
        }.onFailure { error ->
            val code = if (error is InvalidCorrectionException) "INVALID_CORRECTION"
                else "INVALID_ARGUMENT"
            result.error(code, error.message ?: "Correction could not be saved.", null)
        }
    }

    private fun undoCorrection(call: MethodCall, result: MethodChannel.Result) {
        val correctionId = call.argument<String>("correctionId")
        if (correctionId.isNullOrBlank()) {
            result.error("INVALID_ARGUMENT", "A correction id is required.", null)
            return
        }
        runCatching {
            ProgressRepositoryProvider.get(this).undoCorrection(
                id = correctionId,
                createdAtMillis = System.currentTimeMillis(),
            )
        }.onSuccess { correction ->
            result.success(
                mapOf(
                    "schemaVersion" to PROGRESS_SCHEMA_VERSION,
                    "correction" to correctionMap(correction),
                ),
            )
        }.onFailure { error ->
            val code = if (error is InvalidCorrectionException) "INVALID_CORRECTION"
                else "PROGRESS_UNAVAILABLE"
            result.error(code, error.message ?: "Correction could not be undone.", null)
        }
    }

    private fun openAccessibilitySettings(): Boolean {
        val consentAcknowledged = trackingPreferences().getBoolean(
            SelectedAppAccessibilityService.CONSENT_ACKNOWLEDGED_KEY,
            false,
        )
        if (!TrackingConsentGate.canOpenAccessibilitySettings(consentAcknowledged)) {
            return false
        }
        return try {
            startActivity(Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS))
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun openOverlaySettings(): Boolean {
        val optedIn = trackingPreferences().getBoolean(
            SelectedAppAccessibilityService.BUBBLE_ENABLED_KEY, false,
        )
        if (!optedIn) return false
        return try {
            startActivity(Intent(
                Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                Uri.parse("package:$packageName"),
            ))
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun openSupportedApp(appId: String?): Boolean {
        val targetPackage = when (appId) {
            "instagram" -> "com.instagram.android"
            "youtube" -> "com.google.android.youtube"
            else -> return false
        }
        return try {
            val intent = packageManager.getLaunchIntentForPackage(targetPackage) ?: return false
            startActivity(intent)
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun openInstagramProfile(handle: String?): Boolean {
        if (handle == null ||
            !Regex("^[A-Za-z0-9._]{1,30}$").matches(handle) ||
            handle.startsWith('.') ||
            handle.endsWith('.') ||
            handle.lowercase() in setOf(
                "accounts", "direct", "explore", "p", "reel", "reels", "stories", "tags", "tv",
            )
        ) {
            return false
        }
        return try {
            val profileUri = Uri.parse("https://www.instagram.com/${handle.lowercase()}/")
            val intent = Intent(Intent.ACTION_VIEW, profileUri)
                .setPackage("com.instagram.android")
            if (intent.resolveActivity(packageManager) == null) return false
            startActivity(intent)
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun openInstagramHashtag(tag: String?): Boolean {
        val normalizedTag = tag?.lowercase(Locale.ROOT) ?: return false
        if (!isValidInstagramHashtag(normalizedTag)) return false

        return try {
            val encodedTag = Uri.encode(normalizedTag)
            val searchUri = Uri.parse(
                "https://www.instagram.com/explore/tags/$encodedTag/",
            )
            val intent = Intent(Intent.ACTION_VIEW, searchUri)
                .setPackage("com.instagram.android")
            if (intent.resolveActivity(packageManager) == null) return false
            startActivity(intent)
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun isValidInstagramHashtag(tag: String): Boolean {
        if (tag.codePointCount(0, tag.length) !in 1..100) return false
        var index = 0
        while (index < tag.length) {
            val codePoint = tag.codePointAt(index)
            val type = Character.getType(codePoint)
            val supported = Character.isLetter(codePoint) ||
                type == Character.NON_SPACING_MARK.toInt() ||
                type == Character.COMBINING_SPACING_MARK.toInt() ||
                type == Character.ENCLOSING_MARK.toInt() ||
                type == Character.DECIMAL_DIGIT_NUMBER.toInt() ||
                type == Character.LETTER_NUMBER.toInt() ||
                type == Character.OTHER_NUMBER.toInt() ||
                codePoint == '_'.code
            if (!supported) return false
            index += Character.charCount(codePoint)
        }
        return true
    }

    private fun openYoutubeDestination(url: String?): Boolean {
        val canonicalUrl = YoutubeDestinationUrlValidator.canonicalize(url) ?: return false
        return openYoutubeUri(Uri.parse(canonicalUrl))
    }

    private fun openYoutubeSearch(query: String?): Boolean {
        val normalizedQuery = YoutubeSearchQueryValidator.normalize(query) ?: return false
        val searchUri = Uri.parse("https://www.youtube.com/results")
            .buildUpon()
            .appendQueryParameter("search_query", normalizedQuery)
            .build()
        return openYoutubeUri(searchUri)
    }

    private fun openYoutubeUri(uri: Uri): Boolean {
        return try {
            val intent = Intent(Intent.ACTION_VIEW, uri)
                .setPackage(YOUTUBE_PACKAGE)
            if (intent.resolveActivity(packageManager) == null) return false
            startActivity(intent)
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun openExternalBrowser(url: String?): Boolean {
        val canonicalUrl = ExternalBrowserUrlValidator.canonicalize(url) ?: return false
        val uri = Uri.parse(canonicalUrl)
        val browserDiscovery = Intent(Intent.ACTION_MAIN)
            .addCategory(Intent.CATEGORY_APP_BROWSER)
        val browserPackages = packageManager.queryIntentActivities(
            browserDiscovery,
            PackageManager.MATCH_DEFAULT_ONLY,
        ).mapNotNull { it.activityInfo?.packageName }.distinct()
        if (browserPackages.isEmpty()) return false

        val viewIntent = Intent(Intent.ACTION_VIEW, uri)
            .addCategory(Intent.CATEGORY_BROWSABLE)
        val resolvedPackage = packageManager.resolveActivity(
            viewIntent,
            PackageManager.MATCH_DEFAULT_ONLY,
        )?.activityInfo?.packageName
        if (resolvedPackage != null && resolvedPackage in browserPackages) {
            return try {
                startActivity(Intent(viewIntent).setPackage(resolvedPackage))
                true
            } catch (_: Exception) {
                false
            }
        }

        val browserIntents = browserPackages.mapNotNull { packageName ->
            val explicitIntent = Intent(viewIntent).setPackage(packageName)
            explicitIntent.takeIf { it.resolveActivity(packageManager) != null }
        }
        if (browserIntents.isEmpty()) return false
        return try {
            if (browserIntents.size == 1) {
                startActivity(browserIntents.single())
            } else {
                val chooser = Intent.createChooser(browserIntents.first(), "Open in browser")
                chooser.putParcelableArrayListExtra(
                    Intent.EXTRA_INITIAL_INTENTS,
                    ArrayList(browserIntents.drop(1)),
                )
                startActivity(chooser)
            }
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun openSupportedAppSettings(appId: String?): Boolean {
        val targetPackage = when (appId) {
            "instagram" -> "com.instagram.android"
            "youtube" -> "com.google.android.youtube"
            else -> return false
        }
        if (installedVersion(targetPackage) == null) return false
        return try {
            startActivity(
                Intent(
                    Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                    Uri.parse("package:$targetPackage"),
                ),
            )
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun openSupportEmail(kind: String?): Boolean {
        val subject = when (kind) {
            "feature_request" -> "Rooko Feature Request"
            "support" -> "Rooko Support"
            else -> return false
        }
        return try {
            val intent = Intent(Intent.ACTION_SENDTO).apply {
                data = Uri.fromParts("mailto", SUPPORT_EMAIL, null)
                putExtra(Intent.EXTRA_SUBJECT, subject)
            }
            startActivity(intent)
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun buildTrackingSnapshot(
        selectedAppIds: Set<String>,
        registry: VerifiedDetectorRegistry? = detectorVersionRegistry.readVerified(),
    ): Map<String, Any?> {
        val checkedAt = System.currentTimeMillis()
        val localDate = LocalDate.now().toString()
        val serviceEnabled = SelectedAppAccessibilityService.isEnabled(this)
        val serviceOperational = SelectedAppAccessibilityService.isOperational(this)
        if (selectedAppIds.isNotEmpty() && serviceEnabled && !serviceOperational) {
            SelectedAppAccessibilityService.recordCoverageGap(this, localDate)
        }
        val serviceInterruptedToday = selectedAppIds.isNotEmpty() &&
            SelectedAppAccessibilityService.hasCoverageGapOn(this, localDate)
        val appIds = SupportedAppsNative.all.map { it.appId }.toSet()
        val progressRepository = ProgressRepositoryProvider.get(this)
        val countStore = roomCountStore()
        val counts = countStore.countsFor(localDate, appIds)
        val adjustedCounts = progressRepository.adjustedCountsFor(localDate, appIds)
        val lastDetectionAtMillis = countStore.lastDetectionAtMillis(localDate)
        val apps = SupportedAppsNative.all.map { app ->
            val versionName = installedVersion(app.packageName)
            val profile = versionName?.let {
                DetectorProfiles.forVersion(app.packageName, it, registry)
            }
            val dailyCount = counts[app.appId] ?: DailyAppCount(0, 0)
            val adjustedDailyCount = adjustedCounts[app.appId] ?: DailyAppCount(0, 0)
            mapOf(
                "appId" to app.appId,
                "packageName" to app.packageName,
                "selected" to (app.appId in selectedAppIds),
                "installed" to (versionName != null),
                "versionName" to versionName,
                "profileAvailable" to (profile != null),
                "debugProfileAvailable" to (versionName != null &&
                    DebugTextProfiles.forVersion(app.packageName, versionName) != null),
                "confidence" to profile?.confidence?.name?.lowercase(),
                "confirmedCount" to dailyCount.confirmed,
                "adjustedConfirmedCount" to adjustedDailyCount.confirmed,
                "estimatedCount" to dailyCount.estimated,
            )
        }
        return mapOf(
            "serviceEnabled" to serviceEnabled,
            "serviceOperational" to serviceOperational,
            "serviceInterruptedToday" to serviceInterruptedToday,
            "consentAcknowledged" to trackingPreferences().getBoolean(
                SelectedAppAccessibilityService.CONSENT_ACKNOWLEDGED_KEY,
                false,
            ),
            "bubbleEnabled" to trackingPreferences().getBoolean(
                SelectedAppAccessibilityService.BUBBLE_ENABLED_KEY, false,
            ),
            "debugCountingEnabled" to trackingPreferences().getBoolean(
                SelectedAppAccessibilityService.CONSENT_ACKNOWLEDGED_KEY, false,
            ),
            "overlayPermissionGranted" to Settings.canDrawOverlays(this),
            "checkedAtMillis" to checkedAt,
            "appVersion" to BuildConfig.VERSION_NAME,
            "androidVersion" to Build.VERSION.RELEASE,
            "androidApiLevel" to Build.VERSION.SDK_INT,
            "lastDetectionAtMillis" to (
                lastDetectionAtMillis.takeIf { it >= 0L } ?: 0L
            ),
            "lastValidatedFeedExitAtMillis" to trackingPreferences().getLong(
                SelectedAppAccessibilityService.LAST_VALIDATED_FEED_EXIT_AT_MILLIS_KEY,
                0L,
            ),
            "localDate" to localDate,
            // An enabled service is never paused, even if a stale flag survived a crash.
            "paymentPaused" to (!serviceEnabled &&
                SelectedAppAccessibilityService.isPaymentPaused(this)),
            "apps" to apps,
        )
    }

    private fun installedVersion(packageName: String): String? = try {
        @Suppress("DEPRECATION")
        packageManager.getPackageInfo(packageName, 0).versionName
    } catch (_: Exception) {
        null
    }

    private fun roomCountStore(): RoomCountStore {
        val preferences = trackingPreferences()
        val salt = preferences.getString(ITEM_IDENTITY_SALT_KEY, null)
            ?: UUID.randomUUID().toString().also {
                preferences.edit().putString(ITEM_IDENTITY_SALT_KEY, it).apply()
            }
        return RoomCountStore(ProgressRepositoryProvider.get(this), salt)
    }

    private fun progressDayMap(day: ProgressDay): Map<String, Any?> = mapOf(
        "localDate" to day.localDate,
        "timeZoneId" to day.timeZoneId,
        "offsetSeconds" to day.offsetSeconds,
        "coverage" to day.coverage.name.lowercase(),
        "coverageReason" to day.coverageReason,
        "lastDetectionAtMillis" to day.lastDetectionAtMillis,
        "observedFeedDurationMillis" to day.observedFeedDurationMillis,
        "hourlyCounts" to day.hourlyCounts,
        "countedTimes" to day.countedTimes.map { time ->
            mapOf(
                "appId" to time.appId,
                "wallClockMillis" to time.wallClockMillis,
                "offsetSeconds" to time.offsetSeconds,
            )
        },
        "hasHourlyBreakdown" to day.hasHourlyBreakdown,
            "isPersonalBest" to day.isPersonalBest,
        "apps" to day.apps.map { app ->
            mapOf(
                "appId" to app.appId,
                "confirmedCount" to app.confirmedCount,
                "estimatedCount" to app.estimatedCount,
                "correctionDelta" to app.correctionDelta,
                "adjustedConfirmedCount" to app.adjustedConfirmedCount,
                "correctionCount" to app.correctionCount,
                "pendingUndoCorrectionId" to app.pendingUndoCorrectionId,
            )
        },
    )

    private fun correctionMap(correction: StoredCorrection): Map<String, Any?> = mapOf(
        "id" to correction.id,
        "localDate" to correction.localDate,
        "appId" to correction.appId,
        "delta" to correction.delta,
        "reason" to correction.reason,
        "createdAtMillis" to correction.createdAtMillis,
        "reversesCorrectionId" to correction.reversesCorrectionId,
    )

    private fun trackingPreferences(): SharedPreferences =
        getSharedPreferences(
            SelectedAppAccessibilityService.TRACKING_PREFERENCES,
            Context.MODE_PRIVATE,
        )

    private companion object {
        private const val SPLASH_SCREEN_MIN_DURATION_MILLIS = 1_500L
        private const val NOTIFICATION_PERMISSION_REQUEST_CODE = 4102
        private const val YOUTUBE_PACKAGE = "com.google.android.youtube"
        const val TRACKING_CHANNEL = "com.heykakaa.rooko/tracking_v1"
        private const val SLEEP_ROUTINE_CHANNEL = "com.heykakaa.rooko/sleep_routine_v1"
        private const val DAILY_COUNT_LIMIT_CHANNEL = "com.heykakaa.rooko/daily_count_limit_v1"
        private const val PRO_CHANNEL = "com.heykakaa.rooko/pro_v1"
        private const val OPEN_DAILY_COUNT_LIMIT_EXTRA = "open_daily_count_limit"
        const val ITEM_IDENTITY_SALT_KEY = "item_identity_salt"
        const val PROGRESS_SCHEMA_VERSION = 1
        private const val SUPPORT_EMAIL = "omkarkubal@protonmail.com"
    }
}
