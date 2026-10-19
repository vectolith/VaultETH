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

    // Single faint mint ambience from the top — near-black overall
    cornerPool(Offset(0.06f * w, 0.04f * h), Offset(0.78f * w, 0.60f * h), VaultMint.copy(alpha = 0.10f))
    // Top sheen
    drawRect(
        brush = Brush.verticalGradient(
            colors = listOf(Color.White.copy(alpha = 0.04f), Color.Transparent),
            startY = 0f,
            endY = h * 0.22f
        )
    )
}
