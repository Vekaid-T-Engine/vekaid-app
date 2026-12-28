package com.vekaid.core

import kotlin.math.max
import kotlin.math.min
import kotlin.math.pow

/**
 * VEKAID colour tokens, identical to iOS `VEKAIDTheme.Palette` (shared/design/vekaid-tokens.json).
 * Graphite × Liquid Silver belongs to VEKAID only.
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
    val graphite = Rgb.of(0x08090B)
    val surface = Rgb.of(0x171A1F)
    val silver = Rgb.of(0xA9AFB7)
    val softWhite = Rgb.of(0xEDEFF2)
    val titanium = Rgb.of(0xA9AFB7)
    val titaniumBright = Rgb.of(0xEDEFF2)
    val titaniumDeep = Rgb.of(0x353F4B)
    val titaniumInteractive = Rgb.of(0xD1D5DA)
    val surfaceRaised = Rgb.of(0x20242A)
    val mutedText = Rgb.of(0xC5C9CE)
    val selectedSurface = Rgb.of(0xEDEFF2)
    val floating = Rgb.of(0x292D33)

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
