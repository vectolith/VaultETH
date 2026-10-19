package com.vaulteth.app.ui.theme

import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color

/**
 * Carbon Glass aurora field: four low-opacity color pools (mint, azure, violet,
 * teal) blurred into one another, matching the iOS VaultAuroraField. Any glass
 * surface sitting on top reads as real, lit glass rather than a flat dark card.
 */
fun Modifier.carbonAurora(): Modifier = drawBehind {
    val side = maxOf(size.width, size.height)
    fun pool(cx: Float, cy: Float, radius: Float, color: Color) {
        drawCircle(
            brush = Brush.radialGradient(
                colors = listOf(color, Color.Transparent),
                center = Offset(size.width * cx, size.height * cy),
                radius = radius
            ),
            radius = radius,
            center = Offset(size.width * cx, size.height * cy)
        )
    }
    // Mint pool, top-left (matches iOS 0.14/0.07 at 0.30 opacity)
    pool(0.14f, 0.07f, side * 0.62f, VaultMint.copy(alpha = 0.30f))
    // Azure pool, top-right
    pool(0.96f, 0.15f, side * 0.58f, Color(0xFF6294FF).copy(alpha = 0.22f))
    // Violet pool, bottom-right
    pool(0.86f, 0.96f, side * 0.60f, Color(0xFFA869FF).copy(alpha = 0.20f))
    // Teal pool, bottom-left
    pool(0.02f, 0.88f, side * 0.58f, Color(0xFF00D1BD).copy(alpha = 0.18f))
    // Top sheen
    drawRect(
        brush = Brush.verticalGradient(
            colors = listOf(Color.White.copy(alpha = 0.06f), Color.Transparent),
            startY = 0f,
            endY = size.height * 0.25f
        )
    )
}
