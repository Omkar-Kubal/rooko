package com.heykakaa.rooko

internal enum class RookCountPose(
    val pngAsset: String,
    val svgAsset: String,
) {
    READY("rook-eyes-bright-512.png", "rook-eyes-bright.svg"),
    STRAINED("rook-eyes-locked-in-512.png", "rook-eyes-locked-in.svg"),
    INJURED("rook-eyes-glazed-512.png", "rook-eyes-glazed.svg"),
    QUEASY("rook-eyes-drifting-512.png", "rook-eyes-drifting.svg"),
    VOMITING("rook-eyes-spiral-512.png", "rook-eyes-spiral.svg");

    val pngPath: String get() = "$ASSET_DIRECTORY/$pngAsset"
    val svgPath: String get() = "$ASSET_DIRECTORY/$svgAsset"

    companion object {
        const val ASSET_DIRECTORY = "flutter_assets/assets/brand/paper/eye-states"

        fun fromCount(count: Int): RookCountPose {
            require(count >= 0) { "Count cannot be negative" }
            return when (count) {
                in 0..49 -> READY
                in 50..99 -> STRAINED
                in 100..149 -> INJURED
                in 150..199 -> QUEASY
                else -> VOMITING
            }
        }
    }
}
