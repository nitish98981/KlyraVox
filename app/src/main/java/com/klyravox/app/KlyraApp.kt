package com.klyravox.app

import androidx.activity.compose.BackHandler
import androidx.compose.animation.core.FastOutSlowInEasing
import androidx.compose.animation.core.RepeatMode
import androidx.compose.animation.core.animateFloat
import androidx.compose.animation.core.infiniteRepeatable
import androidx.compose.animation.core.rememberInfiniteTransition
import androidx.compose.animation.core.tween
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.ArrowBack
import androidx.compose.material.icons.filled.Mic
import androidx.compose.material.icons.filled.Send
import androidx.compose.material.icons.filled.Settings
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Surface
import androidx.compose.material3.Switch
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.lifecycle.viewmodel.compose.viewModel

@Composable
fun KlyraApp(vm: MainViewModel = viewModel()) {
    var page by remember { mutableStateOf("main") }
    Surface(Modifier.fillMaxSize(), color = MaterialTheme.colorScheme.background) {
        if (page == "settings") {
            BackHandler { page = "main" }
            SettingsScreen { page = "main" }
        } else {
            MainScreen(vm) { page = "settings" }
        }
    }
}

@Composable
fun Avatar(active: Boolean) {
    // Placeholder orb. Real anime avatar + expressions come in Phase 2.
    val t = rememberInfiniteTransition(label = "pulse")
    val s by t.animateFloat(
        initialValue = 0.92f,
        targetValue = 1.06f,
        animationSpec = infiniteRepeatable(
            tween(if (active) 600 else 1800, easing = FastOutSlowInEasing),
            RepeatMode.Reverse
        ),
        label = "scale"
    )
    Canvas(Modifier.size(170.dp)) {
        val c = center
        val r = size.minDimension / 2
        drawCircle(Neon.Cyan.copy(alpha = 0.12f), r * s, c)
        drawCircle(
            brush = Brush.radialGradient(
                listOf(Neon.Cyan, Neon.Pink.copy(alpha = 0.6f), Color.Transparent),
                center = c,
                radius = r * 0.8f * s
            ),
            radius = r * 0.8f * s,
            center = c
        )
    }
}

@Composable
fun MainScreen(vm: MainViewModel, onSettings: () -> Unit) {
    var input by remember { mutableStateOf("") }
    val listState = rememberLazyListState()
    LaunchedEffect(vm.messages.size) { listState.animateScrollToItem(vm.messages.lastIndex) }

    Column(Modifier.fillMaxSize().padding(16.dp)) {
        Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
            Text(
                "KlyraVox", color = Neon.Cyan, fontSize = 22.sp,
                fontWeight = FontWeight.Bold, modifier = Modifier.weight(1f)
            )
            IconButton(onClick = onSettings) {
                Icon(Icons.Default.Settings, "Settings", tint = Color.White)
            }
        }
        Box(Modifier.fillMaxWidth(), contentAlignment = Alignment.Center) { Avatar(vm.observing) }
        Text(
            "Status: ${vm.status}", color = Color.White.copy(alpha = 0.7f), fontSize = 13.sp,
            modifier = Modifier.align(Alignment.CenterHorizontally).padding(vertical = 6.dp)
        )
        Row(
            Modifier.fillMaxWidth().padding(vertical = 4.dp),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.SpaceBetween
        ) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                Switch(checked = vm.observing, onCheckedChange = { vm.toggleObserving(it) })
                Text("  Screen observation", color = Color.White, fontSize = 13.sp)
                if (vm.observing) {
                    Box(Modifier.padding(start = 8.dp).size(10.dp).clip(CircleShape).background(Neon.Danger))
                }
            }
            Button(
                onClick = { vm.stopAutomation() },
                colors = ButtonDefaults.buttonColors(containerColor = Neon.Danger)
            ) { Text("STOP", color = Color.White) }
        }
        LazyColumn(
            state = listState,
            modifier = Modifier.weight(1f).fillMaxWidth().padding(vertical = 8.dp),
            verticalArrangement = Arrangement.spacedBy(8.dp)
        ) {
            items(vm.messages) { Bubble(it) }
        }
        Row(verticalAlignment = Alignment.CenterVertically) {
            IconButton(onClick = { vm.micTapped() }) {
                Icon(Icons.Default.Mic, "Mic", tint = Neon.Pink)
            }
            OutlinedTextField(
                value = input,
                onValueChange = { input = it },
                modifier = Modifier.weight(1f),
                placeholder = { Text("Klyra se baat karo...") },
                maxLines = 3
            )
            IconButton(onClick = { vm.send(input); input = "" }) {
                Icon(Icons.Default.Send, "Send", tint = Neon.Cyan)
            }
        }
    }
}

@Composable
fun Bubble(m: Msg) {
    Box(Modifier.fillMaxWidth(), contentAlignment = if (m.fromUser) Alignment.CenterEnd else Alignment.CenterStart) {
        Text(
            m.text,
            color = if (m.fromUser) Color.Black else Color.White,
            modifier = Modifier
                .clip(RoundedCornerShape(14.dp))
                .background(if (m.fromUser) Neon.Cyan else Neon.Panel)
                .padding(horizontal = 12.dp, vertical = 8.dp)
        )
    }
}

@Composable
fun SettingsScreen(onBack: () -> Unit) {
    val items = listOf(
        "Accessibility Service" to "Phase 4",
        "Microphone / Voice" to "Phase 2",
        "Screen capture (MediaProjection)" to "Phase 5",
        "AI personality" to "Phase 2",
        "Model selection / API keys" to "Phase 3",
        "Game Assistant Mode" to "Phase 7",
        "Privacy settings" to "Phase 1 se aage"
    )
    Column(Modifier.fillMaxSize().padding(16.dp)) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            IconButton(onClick = onBack) { Icon(Icons.Default.ArrowBack, "Back", tint = Color.White) }
            Text("Settings", color = Neon.Cyan, fontSize = 20.sp, fontWeight = FontWeight.Bold)
        }
        LazyColumn(verticalArrangement = Arrangement.spacedBy(8.dp), modifier = Modifier.padding(top = 12.dp)) {
            items(items) { (name, phase) ->
                Row(
                    Modifier.fillMaxWidth().clip(RoundedCornerShape(12.dp)).background(Neon.Panel).padding(14.dp),
                    horizontalArrangement = Arrangement.SpaceBetween
                ) {
                    Text(name, color = Color.White)
                    Text("Planned: $phase", color = Neon.Pink, fontSize = 12.sp)
                }
            }
        }
    }
}
