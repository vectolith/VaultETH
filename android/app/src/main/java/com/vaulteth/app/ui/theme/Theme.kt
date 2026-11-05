package com.vaulteth.app.ui.theme

import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.darkColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.Color

// Liquid Glass reference palette — charcoal glass on near-black
val VaultBackground = Color(0xFF0A0A0A)
val VaultSurface = Color(0xFF1A1A1A)
val VaultSurfaceElevated = Color(0xFF1E1E1E)
val VaultSurfaceVariant = Color(0xFF1A1A1A)
val VaultCardHover = Color(0xFF222222)
val VaultBorder = Color(0x1AFFFFFF) // rgba(255, 255, 255, 0.10)
val VaultBorderHighlight = Color(0x33FFFFFF) // rgba(255, 255, 255, 0.20)

// Vibrant Neon Mint (#00FF7F) — reference spec accent
val VaultMint = Color(0xFF00FF7F)
val VaultMintHover = Color(0xFF0FFF92)
val VaultPrimary = VaultMint
val VaultCyan = VaultMint // Aliased for backward compatibility

// Accents and Semantic Status
val VaultViolet = Color(0xFF6B7380) // neutral slate (monochrome system)
val VaultEmerald = VaultMint
val VaultDanger = Color(0xFFE5484D)
val VaultRose = VaultDanger
val VaultAmber = Color(0xFFD99E42)
val VaultBlue = Color(0xFF6B7380) // neutral slate (monochrome system)

// Text Tones
val VaultTextPrimary = Color(0xFFFFFFFF)
val VaultTextSecondary = Color(0xFF888888)
val VaultTextMuted = Color(0xFF707070)

private val DarkColorScheme = darkColorScheme(
    primary = VaultMint,
    onPrimary = Color.Black,
    secondary = VaultViolet,
    onSecondary = Color.White,
    tertiary = VaultMint,
    background = VaultBackground,
    onBackground = VaultTextPrimary,
    surface = VaultSurfaceVariant,
    onSurface = VaultTextPrimary,
    surfaceVariant = VaultSurfaceElevated,
    onSurfaceVariant = VaultTextSecondary,
    outline = VaultBorder
)

@Composable
fun VaultETHTheme(
    darkTheme: Boolean = isSystemInDarkTheme(),
    content: @Composable () -> Unit
) {
    // VaultETH is always rendered in Obsidian Matte FinTech luxury dark theme
    MaterialTheme(
        colorScheme = DarkColorScheme,
        content = content
    )
}
