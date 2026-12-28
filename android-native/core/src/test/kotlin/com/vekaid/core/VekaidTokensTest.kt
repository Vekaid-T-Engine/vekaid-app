package com.vekaid.core

import java.io.File
import java.math.BigDecimal
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNull
import kotlin.test.assertTrue

class VekaidTokensTest {
    private val shared = File(System.getProperty("vekaid.shared"))

    /** The Android palette is the iOS one, read from the shared file both platforms check. */
    @Test
    fun paletteMatchesTheSharedTokensExactly() {
        val json = shared.resolve("design/vekaid-tokens.json").readText()
        val expected = Regex("\"(\\w+)\": \"(#[0-9A-F]{6})\"").findAll(json.substringAfter("\"palette\"").substringBefore("}"))
            .associate { it.groupValues[1] to it.groupValues[2] }
        assertEquals(expected, VekaidPalette.all.mapValues { it.value.hex })
    }

    /** Owner lesson: each elevation is lighter than the one below (monotonic luminance). */
    @Test
    fun surfacesGetLighterWithElevation() {
        val levels = VekaidElevation.entries
        assertEquals(listOf("#08090B", "#171A1F", "#20242A", "#292D33"), levels.map { it.rgb.hex })
        levels.zipWithNext().forEach { (lower, upper) ->
            assertTrue(upper.rgb.luminance > lower.rgb.luminance, "$upper must be lighter than $lower")
        }
    }

    /**
     * WCAG 2.2: 1.4.6 (AAA, 7:1) is VEKAID's internal target for body and secondary text;
     * 1.4.3 (AA, 4.5:1) is the floor for the titanium accent used on links and labels.
     */
    @Test
    fun textAndAccentAreReadableAtEveryElevation() {
        VekaidElevation.entries.forEach { level ->
            assertTrue(VekaidPalette.softWhite.contrast(level.rgb) >= 7.0, "ink on $level")
            assertTrue(VekaidPalette.mutedText.contrast(level.rgb) >= 7.0, "muted text on $level")
            assertTrue(VekaidPalette.titanium.contrast(level.rgb) >= 4.5, "titanium on $level")
            assertTrue(VekaidPalette.titaniumBright.contrast(level.rgb) >= 7.0, "bright titanium on $level")
        }
        // Primary buttons: graphite text on soft white.
        assertTrue(VekaidPalette.graphite.contrast(VekaidPalette.softWhite) >= 7.0)
    }

    /** The 16 languages carry every shared key, none empty (same reviewed copy as iOS). */
    @Test
    fun sharedCopyIsCompleteInSixteenLanguages() {
        val json = shared.resolve("i18n/vekaid-shell.json").readText()
        val locales = listOf("fr", "en", "ar", "de", "es", "hi", "id", "it", "ja", "ko", "nl", "pt", "ru", "tr", "vi", "zh-Hans")
        val keysPerLocale = locales.map { locale ->
            val start = json.indexOf("\"$locale\": {")
            assertTrue(start >= 0, locale)
            val body = json.substring(start, json.indexOf("\n  }", start))
            val pairs = Regex("\"(\\w+)\": \"((?:[^\"\\\\]|\\\\.)*)\"").findAll(body).map { it.groupValues[1] to it.groupValues[2] }.toList()
            pairs.forEach { (key, value) -> assertTrue(value.isNotBlank(), "$locale $key") }
            pairs.map { it.first }.toSet()
        }
        keysPerLocale.forEach { assertEquals(keysPerLocale.first(), it) }
        assertEquals(165, keysPerLocale.first().size)
    }

    @Test
    fun yearlySavingIsComputedFromStorePrices() {
        assertEquals(33, SubscriptionCatalog.yearlySavingsPercent(BigDecimal("4.99"), BigDecimal("39.99")))
        assertNull(SubscriptionCatalog.yearlySavingsPercent(BigDecimal("5"), BigDecimal("60")))
        assertNull(SubscriptionCatalog.yearlySavingsPercent(BigDecimal.ZERO, BigDecimal("10")))
    }
}
