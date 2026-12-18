package com.vekaid.core

import kotlin.math.max
import kotlin.math.min
import kotlin.math.pow

/**
 * VEKAID colour tokens, identical to iOS `VEKAIDTheme.Palette` (shared/design/vekaid-tokens.json).
 * Graphite x Liquid Silver x Subtle Titanium Blue belongs to VEKAID only.
 */
data class Rgb(val red: Int, val green: Int, val blue: Int) {
    val argb: Long get() = 0xFF000000L or (red.toLong() shl 16) or (green.toLong() shl 8) or blue.toLong()
    val hex: String get() = "#%02X%02X%02X".format(red, green, blue)

    /** WCAG 2.x relative luminance. */
    val luminance: Double
        get() {
            fun channel(value: Int): Double {
                val c = value / 255.0
                return if (c <= 0.03928) c / 12.92 else ((c + 0.055) / 1.055).pow(2.4)
            }
            return 0.2126 * channel(red) + 0.7152 * channel(green) + 0.0722 * channel(blue)
        }

    fun contrast(other: Rgb): Double {
        val a = luminance
        val b = other.luminance
        return (max(a, b) + 0.05) / (min(a, b) + 0.05)
    }

    companion object {
        fun of(hex: Int) = Rgb((hex shr 16) and 0xFF, (hex shr 8) and 0xFF, hex and 0xFF)
    }
}

object VekaidPalette {
    val graphite = Rgb.of(0x0B0D10)
    val surface = Rgb.of(0x12161B)
    val silver = Rgb.of(0xAEB7C2)
    val softWhite = Rgb.of(0xF3F5F7)
    val titanium = Rgb.of(0x7298C9)
    val titaniumBright = Rgb.of(0xB7D2F2)
    val titaniumDeep = Rgb.of(0x405D82)
    val titaniumInteractive = Rgb.of(0x4E7BFF)
    val surfaceRaised = Rgb.of(0x1A1F26)
    val mutedText = Rgb.of(0xC5CCD5)
    val selectedSurface = Rgb.of(0xDCE6F2)
    val floating = Rgb.of(0x252C35)

    val all: Map<String, Rgb> = linkedMapOf(
        "graphite" to graphite, "surface" to surface, "silver" to silver, "softWhite" to softWhite,
        "titanium" to titanium, "titaniumBright" to titaniumBright, "titaniumDeep" to titaniumDeep,
        "titaniumInteractive" to titaniumInteractive, "surfaceRaised" to surfaceRaised,
        "mutedText" to mutedText, "selectedSurface" to selectedSurface, "floating" to floating,
    )
}

/** Dark-mode elevation: the higher the surface, the lighter (owner lesson, 13 December 2026). */
enum class VekaidElevation(val rgb: Rgb) {
    Background(VekaidPalette.graphite),
    Secondary(VekaidPalette.surface),
    Primary(VekaidPalette.surfaceRaised),
    Floating(VekaidPalette.floating),
}
