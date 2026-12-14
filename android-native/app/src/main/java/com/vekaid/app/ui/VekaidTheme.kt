package com.vekaid.app.ui

import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.darkColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.Color
import com.vekaid.core.Rgb
import com.vekaid.core.VekaidElevation
import com.vekaid.core.VekaidPalette

fun Rgb.color(): Color = Color(argb)

/**
 * Material 3 dark scheme built from the shared VEKAID tokens. Material's surface containers
 * carry the elevation lesson: the higher the container, the lighter. Titanium is the primary
 * colour, used for interactive and selected states only (rare and functional).
 */
val VekaidColorScheme = darkColorScheme(
    primary = VekaidPalette.titanium.color(),
    onPrimary = VekaidPalette.graphite.color(),
    primaryContainer = VekaidPalette.titaniumDeep.color(),
    onPrimaryContainer = VekaidPalette.softWhite.color(),
    secondary = VekaidPalette.silver.color(),
    onSecondary = VekaidPalette.graphite.color(),
    secondaryContainer = VekaidPalette.selectedSurface.color(),
    onSecondaryContainer = VekaidPalette.graphite.color(),
    background = VekaidElevation.Background.rgb.color(),
    onBackground = VekaidPalette.softWhite.color(),
    surface = VekaidElevation.Background.rgb.color(),
    onSurface = VekaidPalette.softWhite.color(),
    onSurfaceVariant = VekaidPalette.mutedText.color(),
    surfaceContainerLowest = VekaidElevation.Background.rgb.color(),
    surfaceContainerLow = VekaidElevation.Secondary.rgb.color(),
    surfaceContainer = VekaidElevation.Secondary.rgb.color(),
    surfaceContainerHigh = VekaidElevation.Primary.rgb.color(),
    surfaceContainerHighest = VekaidElevation.Floating.rgb.color(),
    outline = VekaidPalette.silver.color().copy(alpha = 0.40f),
    outlineVariant = VekaidPalette.silver.color().copy(alpha = 0.16f),
)

@Composable
fun VekaidTheme(content: @Composable () -> Unit) {
    // VEKAID's identity is dark graphite; the dark scheme is used whatever the system theme.
    MaterialTheme(colorScheme = VekaidColorScheme, content = content)
}
