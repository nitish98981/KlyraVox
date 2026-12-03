package com.klyravox.app

import android.Manifest
import android.content.pm.PackageManager
import androidx.activity.compose.BackHandler
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.animation.Crossfade
import androidx.compose.animation.core.FastOutSlowInEasing
import androidx.compose.animation.core.RepeatMode
import androidx.compose.animation.core.animateFloat
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.infiniteRepeatable
import androidx.compose.animation.core.rememberInfiniteTransition
import androidx.compose.animation.core.tween
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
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
import androidx.compose.material.icons.filled.VolumeOff
import androidx.compose.material.icons.filled.VolumeUp
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Surface
import androidx.compose.material3.Switch
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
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
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.core.content.ContextCompat
import androidx.lifecycle.viewmodel.compose.viewModel
import kotlinx.coroutines.delay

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
fun Avatar(emotion: Emotion, speaking: Boolean, listening: Boolean, level: Float) {
    val t = rememberInfiniteTransition(label = "avatar")
    val breathe by t.animateFloat(
        initialValue = 1f,
        targetValue = 1.02f,
        animationSpec = infiniteRepeatable(tween(2600, easing = FastOutSlowInEasing), RepeatMode.Reverse),
        label = "breathe"
    )
    val bob by t.animateFloat(
        initialValue = 0f,
        targetValue = -8f,
        animationSpec = infiniteRepeatable(tween(320), RepeatMode.Reverse),
        label = "bob"
    )
    val glow by animateFloatAsState(
        targetValue = if (listening) 0.5f + 0.5f * level else if (speaking) 0.8f else 0.45f,
        label = "glow"
    )
    Box(Modifier.fillMaxWidth().height(320.dp), contentAlignment = Alignment.Center) {
        Canvas(Modifier.fillMaxSize()) {
            val r = size.width * 0.7f
            drawCircle(
                brush = Brush.radialGradient(
                    listOf(Neon.Pink.copy(alpha = glow), Neon.Cyan.copy(alpha = glow * 0.6f), Color.Transparent),
                    center = center,
                    radius = r
                ),
                radius = r,
                center = center
            )
        }
        Crossfade(targetState = emotion, animationSpec = tween(350), label = "emotion") { e ->
            Image(
                painter = painterResource(e.res),
                contentDescription = null,
                contentScale = ContentScale.Fit,
                modifier = Modifier.fillMaxHeight().graphicsLayer {
                    scaleX = breathe
                    scaleY = breathe
                    translationY = if (speaking) bob else 0f
                }
            )
        }
    }
}

@Composable
fun MainScreen(vm: MainViewModel, onSettings: () -> Unit) {
    val ctx = LocalContext.current
    var input by remember { mutableStateOf("") }
    val listState = rememberLazyListState()

    val permLauncher = rememberLauncherForActivityResult(ActivityResultContracts.RequestPermission()) { granted ->
        if (granted) vm.startListening() else vm.onMessage("Mic permission nahi mili, voice use nahi ho sakti")
    }

    LaunchedEffect(vm.messages.size) { listState.animateScrollToItem(vm.messages.lastIndex) }
    LaunchedEffect(vm.lastActive, vm.listening, vm.speaking) {
        delay(60_000)
        vm.goToSleep()
    }

    val onMic = {
        val ok = ContextCompat.checkSelfPermission(ctx, Manifest.permission.RECORD_AUDIO) ==
            PackageManager.PERMISSION_GRANTED
        if (!ok) permLauncher.launch(Manifest.permission.RECORD_AUDIO)
        else if (vm.listening) vm.stopListening()
        else vm.startListening()
    }

    Column(Modifier.fillMaxSize().padding(horizontal = 16.dp, vertical = 12.dp)) {
        Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
            Text(
                "KlyraVox", color = Neon.Cyan, fontSize = 22.sp,
                fontWeight = FontWeight.Bold, modifier = Modifier.weight(1f)
            )
            TextButton(onClick = { vm.toggleLang() }) {
                Text(if (vm.hindiMode) "HI" else "EN", color = Neon.Pink, fontWeight = FontWeight.Bold)
            }
            IconButton(onClick = { vm.toggleSpeakReplies() }) {
                Icon(
                    if (vm.speakReplies) Icons.Default.VolumeUp else Icons.Default.VolumeOff,
                    "Awaaz", tint = Color.White
                )
            }
            IconButton(onClick = onSettings) {
                Icon(Icons.Default.Settings, "Settings", tint = Color.White)
            }
        }
        Avatar(vm.emotion, vm.speaking, vm.listening, vm.micLevel)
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
            Box(Modifier.size(64.dp), contentAlignment = Alignment.Center) {
                if (vm.listening) {
                    Box(
                        Modifier.size((40 + 24 * vm.micLevel).dp).clip(CircleShape)
                            .background(Neon.Pink.copy(alpha = 0.3f))
                    )
                }
                IconButton(onClick = { onMic() }) {
                    Icon(Icons.Default.Mic, "Mic", tint = if (vm.listening) Neon.Danger else Neon.Pink)
                }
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
                .border(1.dp, if (m.fromUser) Neon.Cyan else Neon.Cyan.copy(alpha = 0.35f), RoundedCornerShape(14.dp))
                .padding(horizontal = 12.dp, vertical = 8.dp)
        )
    }
}

@Composable
fun SettingsScreen(onBack: () -> Unit) {
    val items = listOf(
        "Microphone / Voice" to "Ready (Phase 2)",
        "Avatar expressions" to "Ready (Phase 2)",
        "Accessibility Service" to "Planned: Phase 4",
        "Screen capture (MediaProjection)" to "Planned: Phase 5",
        "AI personality (naam, awaaz)" to "Planned: Phase 3",
        "Model selection / API keys" to "Planned: Phase 3",
        "Game Assistant Mode" to "Planned: Phase 7",
        "Privacy settings" to "Planned: Phase 4+"
    )
    Column(Modifier.fillMaxSize().padding(16.dp)) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            IconButton(onClick = onBack) { Icon(Icons.Default.ArrowBack, "Back", tint = Color.White) }
            Text("Settings", color = Neon.Cyan, fontSize = 20.sp, fontWeight = FontWeight.Bold)
        }
        LazyColumn(verticalArrangement = Arrangement.spacedBy(8.dp), modifier = Modifier.padding(top = 12.dp)) {
            items(items) { (name, status) ->
                Row(
                    Modifier.fillMaxWidth().clip(RoundedCornerShape(12.dp)).background(Neon.Panel).padding(14.dp),
                    horizontalArrangement = Arrangement.SpaceBetween
                ) {
                    Text(name, color = Color.White)
                    Text(
                        status,
                        color = if (status.startsWith("Ready")) Neon.Cyan else Neon.Pink,
                        fontSize = 12.sp
                    )
                }
            }
        }
    }
}
