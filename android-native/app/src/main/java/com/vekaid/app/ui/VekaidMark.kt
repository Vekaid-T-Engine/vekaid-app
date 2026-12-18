package com.vekaid.app.ui

import androidx.compose.foundation.Canvas
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.StrokeJoin
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.runtime.Composable

/**
 * The official VEKAID V: the same open path as iOS `VEKAIDMark` (34,34 → 80,128 → 126,34 on a
 * 160 grid, stroke 18/160, round caps) and the same historical silver stops. Never filled,
 * never recoloured.
 */
private val officialSilver = listOf(
    0.00f to Color(0xFFF7F7F7), 0.29f to Color(0xFFD6D6D6), 0.49f to Color(0xFF9E9E9E),
    0.65f to Color(0xFFE3E3E3), 0.84f to Color(0xFFF2F2F2), 1.00f to Color(0xFF878787),
)

@Composable
fun VekaidMark(modifier: Modifier = Modifier) {
    Canvas(modifier) {
        val side = minOf(size.width, size.height)
        val x = (size.width - side) / 2
        val y = (size.height - side) / 2
        fun point(px: Float, py: Float) = Offset(x + side * px / 160f, y + side * py / 160f)
        val path = Path().apply {
            val a = point(34f, 34f)
            val b = point(80f, 128f)
            val c = point(126f, 34f)
            moveTo(a.x, a.y)
            lineTo(b.x, b.y)
            lineTo(c.x, c.y)
        }
        drawPath(
            path = path,
            brush = Brush.linearGradient(
                colorStops = officialSilver.toTypedArray(),
                start = point(67.2f, 27.2f),
                end = point(94.4f, 137.6f),
            ),
            style = Stroke(width = side * 18f / 160f, cap = StrokeCap.Round, join = StrokeJoin.Round),
        )
    }
}
