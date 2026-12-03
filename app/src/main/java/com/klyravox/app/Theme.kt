package com.klyravox.app

import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.darkColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.Color

object Clay {
    val Bg = Color(0xFF0A0E1A)
    val Surface = Color(0xFF131A2C)
    val Card = Color(0xFF1A233A)
    val CardBorder = Color(0xFF2B3759)
    val Purple = Color(0xFF9B6BFF)
    val Cyan = Color(0xFF00E5FF)
    val Pink = Color(0xFFFF4FD8)
    val Danger = Color(0xFFFF4D5E)
    val Success = Color(0xFF2EE59D)
    val TextSub = Color(0xFF9BA7C4)
}

@Composable
fun KlyraTheme(content: @Composable () -> Unit) {
    MaterialTheme(
        colorScheme = darkColorScheme(
            primary = Clay.Purple,
            secondary = Clay.Cyan,
            background = Clay.Bg,
            surface = Clay.Surface,
            onBackground = Color.White,
            onSurface = Color.White,
            onPrimary = Color.White
        ),
        content = content
    )
}
