package com.kaiisenn.vitro.ui.theme

import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.darkColorScheme
import androidx.compose.runtime.Composable

private val VitroColors = darkColorScheme(
    primary = Cyan,
    secondary = Indigo,
    background = Amoled,
    surface = Glass,
    onPrimary = Amoled,
    onBackground = androidx.compose.ui.graphics.Color.White,
    onSurface = androidx.compose.ui.graphics.Color.White
)

@Composable
fun VitroTheme(content: @Composable () -> Unit) {
    MaterialTheme(colorScheme = VitroColors, content = content)
}
