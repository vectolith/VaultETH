package com.vaulteth.app.ui.theme

import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color

/**
 * Carbon Glass aurora: a faint mint glow bleeding in from the top of the screen.
 */
fun Modifier.carbonAurora(): Modifier = drawBehind {
    drawRect(
        brush = Brush.verticalGradient(
            colors = listOf(VaultMint.copy(alpha = 0.10f), Color.Transparent),
            startY = 0f,
            endY = size.height * 0.42f
        )
    )
}
