package com.vaulteth.app.ui.theme

import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color

/**
 * Carbon Glass aurora field: four low-opacity color pools (mint, azure, violet,
 * teal) layered into one another, matching the iOS VaultAuroraField. Any glass
 * surface sitting on top reads as real, lit glass rather than a flat dark card.
 *
 * Implemented with drawRect + linear gradients only (no radial shaders) so the
 * Robolectric native-graphics screenshot pipeline can render it headlessly.
 */
fun Modifier.carbonAurora(): Modifier = drawBehind {
    if (size.width <= 0f || size.height <= 0f) return@drawBehind
    val w = size.width
    val h = size.height

    fun cornerPool(corner: Offset, target: Offset, color: Color) {
        drawRect(
            brush = Brush.linearGradient(
                colors = listOf(color, Color.Transparent),
                start = corner,
                end = target
            )
        )
    }

    // Mint pool, top-left (matches iOS 0.14/0.07 at 0.30 opacity)
    cornerPool(Offset(0.06f * w, 0.05f * h), Offset(0.72f * w, 0.55f * h), VaultMint.copy(alpha = 0.30f))
    // Azure pool, top-right
    cornerPool(Offset(w, 0.12f * h), Offset(0.34f * w, 0.62f * h), Color(0xFF6294FF).copy(alpha = 0.22f))
    // Violet pool, bottom-right
    cornerPool(Offset(0.90f * w, h), Offset(0.30f * w, 0.38f * h), Color(0xFFA869FF).copy(alpha = 0.20f))
    // Teal pool, bottom-left
    cornerPool(Offset(0.02f * w, 0.92f * h), Offset(0.66f * w, 0.42f * h), Color(0xFF00D1BD).copy(alpha = 0.18f))
    // Top sheen
    drawRect(
        brush = Brush.verticalGradient(
            colors = listOf(Color.White.copy(alpha = 0.06f), Color.Transparent),
            startY = 0f,
            endY = h * 0.25f
        )
    )
}
