package com.klyravox.app

import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.darkColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.Color

object Neon {
    val Bg = Color(0xFF0A0A14)
    val Panel = Color(0xFF14142A)
    val Cyan = Color(0xFF00E5FF)
    val Pink = Color(0xFFFF4FD8)
    val Danger = Color(0xFFFF4D5E)
}

@Composable
fun KlyraTheme(content: @Composable () -> Unit) {
    MaterialTheme(
        colorScheme = darkColorScheme(
            primary = Neon.Cyan,
            secondary = Neon.Pink,
            background = Neon.Bg,
            surface = Neon.Panel,
            onBackground = Color.White,
            onSurface = Color.White,
            onPrimary = Color.Black
        ),
        content = content
    )
}
