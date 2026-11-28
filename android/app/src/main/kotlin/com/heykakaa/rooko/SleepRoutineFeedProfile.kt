package com.heykakaa.rooko

/** Validation evidence for recognizing a feed without claiming item-count accuracy. */
internal data class SleepRoutineFeedValidation(
    val reportId: String,
    val feedCases: Long,
    val nonFeedCases: Long,
    val deviceFamilies: Long,
    val precisionPercent: Double,
    val recallPercent: Double,
    val falsePauses: Long,
) {
    fun passesGate(): Boolean =
        reportId.matches(Regex("[A-Za-z0-9][A-Za-z0-9._-]{0,95}")) &&
            feedCases >= MIN_FEED_CASES &&
            nonFeedCases >= MIN_NON_FEED_CASES &&
            deviceFamilies >= MIN_DEVICE_FAMILIES &&
            precisionPercent in MIN_PRECISION_PERCENT..100.0 &&
            recallPercent in MIN_RECALL_PERCENT..100.0 &&
            falsePauses == 0L

    private companion object {
        const val MIN_FEED_CASES = 200L
        const val MIN_NON_FEED_CASES = 100L
        const val MIN_DEVICE_FAMILIES = 3L
        const val MIN_PRECISION_PERCENT = 98.0
        const val MIN_RECALL_PERCENT = 90.0
    }
}

/** Exact-version resource markers used only for Sleep Routine feed presence. */
internal data class SleepRoutineFeedProfile(
    val profileId: String,
    val packageName: String,
    val versionName: String,
    val requiredFeedMarkerViewIds: Set<String>,
    val excludedFeedMarkerViewIds: Set<String>,
    val validation: SleepRoutineFeedValidation,
    /** True for best-effort markers shared with the estimated counter, not a validated profile. */
    val estimated: Boolean = false,
) {
    fun isRecognizedFeed(visibleResourceIds: Set<String>): Boolean =
        requiredFeedMarkerViewIds.isNotEmpty() &&
            requiredFeedMarkerViewIds.all(visibleResourceIds::contains) &&
            excludedFeedMarkerViewIds.none(visibleResourceIds::contains)
}
 
/** Exact-version Sleep Routine profiles; deliberately independent of count profiles. */
internal object SleepRoutineFeedProfiles {
    fun forVersion(
        packageName: String,
        versionName: String,
        registry: VerifiedDetectorRegistry?,
    ): SleepRoutineFeedProfile? {
        val verifiedRegistry = registry?.takeIf {
            it.schemaVersion == 3 && it.isUnexpired()
        } ?: return null
        val entry = verifiedRegistry.entryFor(packageName, versionName) ?: return null
        if (entry.status == DetectorRegistryEntryStatus.DISABLED) return null
        val profile = verifiedRegistry.sleepRoutineProfileFor(packageName, versionName) ?: return null
        if (!profile.validation.passesGate()) return null
        return profile
    }

    /**
     * A validated exact-version profile when one exists; otherwise the estimated counter's full
     * Reels/Shorts marker set with comment surfaces excluded. Sleep Routine pauses are user
     * scheduled and cancellable, so a best-effort match is acceptable behind its own consent.
     */
    fun resolve(
        packageName: String,
        versionName: String,
        registry: VerifiedDetectorRegistry?,
    ): SleepRoutineFeedProfile? =
        forVersion(packageName, versionName, registry) ?: estimatedFor(packageName, versionName)

    fun estimatedFor(packageName: String, versionName: String): SleepRoutineFeedProfile? {
        val estimate = DebugTextProfiles.forVersion(packageName, versionName) ?: return null
        if (estimate.feedMarkerIds.isEmpty()) return null
        return SleepRoutineFeedProfile(
            profileId = "estimated-${estimate.appId}",
            packageName = packageName,
            versionName = versionName,
            requiredFeedMarkerViewIds = estimate.feedMarkerIds.mapTo(linkedSetOf()) {
                "$packageName:id/$it"
            },
            excludedFeedMarkerViewIds = ESTIMATED_EXCLUDED_MARKERS.mapTo(linkedSetOf()) {
                "$packageName:id/$it"
            },
            validation = SleepRoutineFeedValidation(
                reportId = "estimated",
                feedCases = 0L,
                nonFeedCases = 0L,
                deviceFamilies = 0L,
                precisionPercent = 0.0,
                recallPercent = 0.0,
                falsePauses = 0L,
            ),
            estimated = true,
        )
    }

    private val ESTIMATED_EXCLUDED_MARKERS = setOf("comments_sheet", "comment_tray")

    fun packageNamesForSelection(
        selectedAppIds: Set<String>,
        installedVersion: (String) -> String?,
        registry: VerifiedDetectorRegistry?,
    ): Array<String> = SupportedAppsNative.all.mapNotNull { app ->
        if (app.appId !in selectedAppIds) return@mapNotNull null
        val versionName = installedVersion(app.packageName) ?: return@mapNotNull null
        if (resolve(app.packageName, versionName, registry) == null) return@mapNotNull null
        app.packageName
    }.toTypedArray()
}

/** Chooses the event filter for count, Sleep-only, or inactive service use. */
internal object AccessibilityEventPackagePolicy {
    fun resolve(
        countMonitoringActive: Boolean,
        sleepPackageNames: Array<String>,
        ownPackageName: String,
    ): Array<String>? = when {
        countMonitoringActive || sleepPackageNames.isNotEmpty() -> null
        else -> arrayOf(ownPackageName)
    }
}

/** Keeps the package qualifier required by registry profiles after validating a view ID. */
internal fun sleepRoutineResourceIdForViewId(
    fullViewId: String?,
    packageName: String,
): String? {
    val resourceName = StructuralProbeFormatter.resourceNameFor(fullViewId, packageName) ?: return null
    return "$packageName:id/$resourceName"
}
