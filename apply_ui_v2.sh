#!/data/data/com.termux/files/usr/bin/bash
set -e

cat << 'APP' > app/src/main/java/com/klyravox/app/KlyraApp.kt
package com.klyravox.app

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import android.os.BatteryManager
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
import androidx.compose.foundation.clickable
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.lazy.itemsIndexed
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.AutoAwesome
import androidx.compose.material.icons.rounded.Bolt
import androidx.compose.material.icons.rounded.CalendarMonth
import androidx.compose.material.icons.rounded.DeleteOutline
import androidx.compose.material.icons.rounded.Forum
import androidx.compose.material.icons.rounded.Home
import androidx.compose.material.icons.rounded.Mic
import androidx.compose.material.icons.rounded.MovieCreation
import androidx.compose.material.icons.rounded.Psychology
import androidx.compose.material.icons.rounded.Send
import androidx.compose.material.icons.rounded.Stop
import androidx.compose.material.icons.rounded.Tune
import androidx.compose.material.icons.rounded.VolumeOff
import androidx.compose.material.icons.rounded.VolumeUp
import androidx.compose.material.icons.rounded.WbCloudy
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.OutlinedTextFieldDefaults
import androidx.compose.material3.Surface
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
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.PasswordVisualTransformation
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.core.content.ContextCompat
import androidx.lifecycle.viewmodel.compose.viewModel
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import kotlinx.coroutines.delay

// Matte-White Translucent Glass Colors
private val GlassBg = Color.White.copy(alpha = 0.08f)
private val GlassBorder = Color.White.copy(alpha = 0.22f)
private val GlassBgStrong = Color.White.copy(alpha = 0.13f)

@Composable
fun KlyraApp(vm: MainViewModel = viewModel()) {
    val ctx = LocalContext.current
    val permLauncher = rememberLauncherForActivityResult(ActivityResultContracts.RequestPermission()) { granted ->
        if (granted) vm.startListening() else vm.onMessage("Mic permission nahi mili")
    }

    LaunchedEffect(vm.lastActive, vm.listening, vm.speaking, vm.thinking) {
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

    Surface(Modifier.fillMaxSize(), color = Clay.Bg) {
        Column(Modifier.fillMaxSize()) {
            TopBar(vm)
            Box(Modifier.weight(1f).fillMaxWidth()) {
                when (vm.activeTab) {
                    AppTab.HOME -> HomeTab(vm)
                    AppTab.CHAT -> ChatTab(vm)
                    AppTab.MEMORY -> MemoryTab(vm)
                    AppTab.SETTINGS -> SettingsTab(vm)
                }
            }
            BottomNavBar(vm, onMic)
        }
    }
}

@Composable
fun TopBar(vm: MainViewModel) {
    Row(
        Modifier
            .fillMaxWidth()
            .padding(horizontal = 16.dp, vertical = 10.dp),
        verticalAlignment = Alignment.CenterVertically
    ) {
        Column(Modifier.weight(1f)) {
            Text("KlyraVox", color = Color.White, fontSize = 20.sp, fontWeight = FontWeight.Bold)
            Row(verticalAlignment = Alignment.CenterVertically) {
                val dotColor = when {
                    vm.observing || vm.listening -> Clay.Danger
                    vm.thinking -> Clay.Purple
                    vm.speaking -> Clay.Cyan
                    else -> Clay.Success
                }
                Box(Modifier.size(7.dp).clip(CircleShape).background(dotColor))
                Spacer(Modifier.width(6.dp))
                Text(vm.status, color = Clay.TextSub, fontSize = 12.sp, maxLines = 1, overflow = TextOverflow.Ellipsis)
            }
        }
        ClayChip(if (vm.hindiMode) "HI" else "EN", Color.White) { vm.toggleLang() }
        Spacer(Modifier.width(6.dp))
        Box(
            Modifier
                .size(36.dp)
                .clip(CircleShape)
                .background(GlassBg)
                .border(1.dp, GlassBorder, CircleShape)
                .clickable { vm.toggleSpeakReplies() },
            contentAlignment = Alignment.Center
        ) {
            Icon(
                if (vm.speakReplies) Icons.Rounded.VolumeUp else Icons.Rounded.VolumeOff,
                "Voice",
                tint = if (vm.speakReplies) Clay.Cyan else Clay.TextSub,
                modifier = Modifier.size(18.dp)
            )
        }
        Spacer(Modifier.width(6.dp))
        Box(
            Modifier
                .clip(RoundedCornerShape(50))
                .background(Clay.Danger.copy(alpha = 0.2f))
                .border(1.dp, Clay.Danger.copy(alpha = 0.6f), RoundedCornerShape(50))
                .clickable { vm.stopAll() }
                .padding(horizontal = 10.dp, vertical = 6.dp),
            contentAlignment = Alignment.Center
        ) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                Icon(Icons.Rounded.Stop, "Stop", tint = Clay.Danger, modifier = Modifier.size(14.dp))
                Spacer(Modifier.width(3.dp))
                Text("STOP", color = Clay.Danger, fontSize = 11.sp, fontWeight = FontWeight.Bold)
            }
        }
    }
}

@Composable
fun ClayChip(label: String, accent: Color, onClick: () -> Unit) {
    Box(
        Modifier
            .clip(RoundedCornerShape(50))
            .background(GlassBg)
            .border(1.dp, GlassBorder, RoundedCornerShape(50))
            .clickable(onClick = onClick)
            .padding(horizontal = 12.dp, vertical = 6.dp)
    ) {
        Text(label, color = accent, fontSize = 12.sp, fontWeight = FontWeight.Bold)
    }
}

@Composable
fun AvatarView(emotion: Emotion, speaking: Boolean, listening: Boolean, level: Float) {
    val t = rememberInfiniteTransition(label = "avatar")
    val breathe by t.animateFloat(
        initialValue = 1f,
        targetValue = 1.02f,
        animationSpec = infiniteRepeatable(tween(2600, easing = FastOutSlowInEasing), RepeatMode.Reverse),
        label = "breathe"
    )
    val bob by t.animateFloat(
        initialValue = 0f,
        targetValue = -6f,
        animationSpec = infiniteRepeatable(tween(320), RepeatMode.Reverse),
        label = "bob"
    )
    val glow by animateFloatAsState(
        targetValue = if (listening) 0.5f + 0.45f * level else if (speaking) 0.75f else 0.42f,
        label = "glow"
    )
    Box(Modifier.fillMaxWidth().height(255.dp), contentAlignment = Alignment.Center) {
        Canvas(Modifier.fillMaxSize()) {
            val r = size.width * 0.6f
            drawCircle(
                brush = Brush.radialGradient(
                    listOf(Clay.Purple.copy(alpha = glow), Clay.Cyan.copy(alpha = glow * 0.45f), Color.Transparent),
                    center = center,
                    radius = r
                ),
                radius = r,
                center = center
            )
        }
        Crossfade(targetState = emotion, animationSpec = tween(320), label = "emotion") { e ->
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
fun HomeTab(vm: MainViewModel) {
    val ctx = LocalContext.current
    var input by remember { mutableStateOf("") }
    val lastAiMsg = vm.messages.lastOrNull { !it.fromUser }?.text ?: ""

    // Real Date & Battery
    val todayDate = remember { SimpleDateFormat("dd MMM", Locale.getDefault()).format(Date()) }
    val batteryPct = remember {
        val bm = ctx.getSystemService(Context.BATTERY_SERVICE) as? BatteryManager
        val pct = bm?.getIntProperty(BatteryManager.BATTERY_PROPERTY_CAPACITY) ?: -1
        if (pct in 0..100) "$pct%" else "--"
    }

    Column(
        Modifier
            .fillMaxSize()
            .padding(horizontal = 16.dp),
        verticalArrangement = Arrangement.SpaceBetween
    ) {
        Column(horizontalAlignment = Alignment.CenterHorizontally) {
            AvatarView(vm.emotion, vm.speaking, vm.listening, vm.micLevel)

            // Memory Approval Banner
            vm.pendingMemory?.let { mem ->
                Row(
                    Modifier
                        .fillMaxWidth()
                        .padding(bottom = 8.dp)
                        .clip(RoundedCornerShape(16.dp))
                        .background(GlassBgStrong)
                        .border(1.dp, Clay.Purple.copy(alpha = 0.6f), RoundedCornerShape(16.dp))
                        .padding(10.dp),
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Text(
                        "Yaad rakhu? \"$mem\"",
                        color = Color.White,
                        fontSize = 12.sp,
                        modifier = Modifier.weight(1f)
                    )
                    Text(
                        "Save",
                        color = Clay.Success,
                        fontSize = 12.sp,
                        fontWeight = FontWeight.Bold,
                        modifier = Modifier.clickable { vm.approveMemory() }.padding(horizontal = 8.dp)
                    )
                    Text(
                        "Ignore",
                        color = Clay.TextSub,
                        fontSize = 12.sp,
                        modifier = Modifier.clickable { vm.rejectMemory() }.padding(horizontal = 4.dp)
                    )
                }
            }

            // Frosted Matte-White Chat Bubble
            Box(
                Modifier
                    .fillMaxWidth()
                    .clip(RoundedCornerShape(18.dp))
                    .background(GlassBg)
                    .border(1.dp, GlassBorder, RoundedCornerShape(18.dp))
                    .padding(14.dp)
            ) {
                Text(
                    lastAiMsg,
                    color = Color.White,
                    fontSize = 14.sp,
                    maxLines = 3,
                    overflow = TextOverflow.Ellipsis
                )
            }

            Spacer(Modifier.height(10.dp))

            // 2 Generator Buttons (Image Generator + Video Generator)
            Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                StudioGlassButton(
                    title = "Image Generator",
                    icon = Icons.Rounded.AutoAwesome,
                    accent = Clay.Pink,
                    modifier = Modifier.weight(1f)
                ) {
                    vm.onMessage("Image Generator: Next update mein API judegi")
                }
                StudioGlassButton(
                    title = "Video Generator",
                    icon = Icons.Rounded.MovieCreation,
                    accent = Clay.Cyan,
                    modifier = Modifier.weight(1f)
                ) {
                    vm.onMessage("Video Generator: Next update mein API judegi")
                }
            }

            Spacer(Modifier.height(10.dp))

            // 3 Matte-White Glass Cards (Weather, Date, Battery)
            Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                GlassInfoCard(
                    title = "Weather",
                    value = "Check",
                    icon = Icons.Rounded.WbCloudy,
                    accent = Clay.Cyan,
                    modifier = Modifier.weight(1f)
                ) {
                    vm.send("Aaj ka mausam kaisa rahega? Short mein batao.")
                }
                GlassInfoCard(
                    title = "Date",
                    value = todayDate,
                    icon = Icons.Rounded.CalendarMonth,
                    accent = Color.White,
                    modifier = Modifier.weight(1f)
                ) {}
                GlassInfoCard(
                    title = "Battery",
                    value = batteryPct,
                    icon = Icons.Rounded.Bolt,
                    accent = Clay.Success,
                    modifier = Modifier.weight(1f)
                ) {}
            }
        }

        // Floating Capsule Input Bar
        CapsuleInputBar(
            value = input,
            onValueChange = { input = it },
            onSend = { vm.send(input); input = "" }
        )
    }
}

@Composable
fun StudioGlassButton(
    title: String,
    icon: ImageVector,
    accent: Color,
    modifier: Modifier,
    onClick: () -> Unit
) {
    Row(
        modifier
            .clip(RoundedCornerShape(16.dp))
            .background(GlassBgStrong)
            .border(1.dp, GlassBorder, RoundedCornerShape(16.dp))
            .clickable(onClick = onClick)
            .padding(horizontal = 12.dp, vertical = 11.dp),
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.Center
    ) {
        Icon(icon, title, tint = accent, modifier = Modifier.size(18.dp))
        Spacer(Modifier.width(7.dp))
        Text(
            title,
            color = Color.White,
            fontSize = 12.sp,
            fontWeight = FontWeight.SemiBold,
            maxLines = 1,
            overflow = TextOverflow.Ellipsis
        )
    }
}

@Composable
fun GlassInfoCard(
    title: String,
    value: String,
    icon: ImageVector,
    accent: Color,
    modifier: Modifier,
    onClick: () -> Unit
) {
    Column(
        modifier
            .clip(RoundedCornerShape(16.dp))
            .background(GlassBg)
            .border(1.dp, GlassBorder, RoundedCornerShape(16.dp))
            .clickable(onClick = onClick)
            .padding(vertical = 10.dp, horizontal = 8.dp),
        horizontalAlignment = Alignment.CenterHorizontally
    ) {
        Icon(icon, title, tint = accent, modifier = Modifier.size(20.dp))
        Spacer(Modifier.height(4.dp))
        Text(value, color = Color.White, fontSize = 13.sp, fontWeight = FontWeight.Bold, maxLines = 1)
        Text(title, color = Clay.TextSub, fontSize = 10.sp)
    }
}

@Composable
fun CapsuleInputBar(value: String, onValueChange: (String) -> Unit, onSend: () -> Unit) {
    Row(
        Modifier
            .fillMaxWidth()
            .padding(vertical = 10.dp)
            .clip(RoundedCornerShape(28.dp))
            .background(GlassBg)
            .border(1.dp, GlassBorder, RoundedCornerShape(28.dp))
            .padding(horizontal = 8.dp, vertical = 2.dp),
        verticalAlignment = Alignment.CenterVertically
    ) {
        OutlinedTextField(
            value = value,
            onValueChange = onValueChange,
            modifier = Modifier.weight(1f),
            placeholder = { Text("Klyra se baat karo...", color = Clay.TextSub, fontSize = 14.sp) },
            maxLines = 3,
            colors = OutlinedTextFieldDefaults.colors(
                focusedBorderColor = Color.Transparent,
                unfocusedBorderColor = Color.Transparent,
                focusedTextColor = Color.White,
                unfocusedTextColor = Color.White
            )
        )
        IconButton(onClick = onSend) {
            Icon(Icons.Rounded.Send, "Send", tint = Clay.Cyan)
        }
    }
}

@Composable
fun ChatTab(vm: MainViewModel) {
    var input by remember { mutableStateOf("") }
    val listState = rememberLazyListState()
    LaunchedEffect(vm.messages.size) {
        if (vm.messages.isNotEmpty()) listState.animateScrollToItem(vm.messages.lastIndex)
    }

    Column(Modifier.fillMaxSize().padding(horizontal = 16.dp)) {
        LazyColumn(
            state = listState,
            modifier = Modifier.weight(1f).fillMaxWidth(),
            verticalArrangement = Arrangement.spacedBy(10.dp)
        ) {
            items(vm.messages) { m ->
                Box(
                    Modifier.fillMaxWidth(),
                    contentAlignment = if (m.fromUser) Alignment.CenterEnd else Alignment.CenterStart
                ) {
                    Text(
                        m.text,
                        color = Color.White,
                        fontSize = 14.sp,
                        modifier = Modifier
                            .clip(RoundedCornerShape(16.dp))
                            .background(if (m.fromUser) Clay.Purple.copy(alpha = 0.35f) else GlassBg)
                            .border(
                                1.dp,
                                if (m.fromUser) Clay.Purple else GlassBorder,
                                RoundedCornerShape(16.dp)
                            )
                            .padding(horizontal = 14.dp, vertical = 10.dp)
                    )
                }
            }
        }
        CapsuleInputBar(input, { input = it }) { vm.send(input); input = "" }
    }
}

@Composable
fun MemoryTab(vm: MainViewModel) {
    Column(Modifier.fillMaxSize().padding(16.dp)) {
        Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween, verticalAlignment = Alignment.CenterVertically) {
            Text("Approved Yaadein (${vm.memories.size})", color = Color.White, fontSize = 18.sp, fontWeight = FontWeight.Bold)
            if (vm.memories.isNotEmpty()) {
                Text("Clear All", color = Clay.Danger, fontSize = 13.sp, modifier = Modifier.clickable { vm.clearMemories() })
            }
        }
        Spacer(Modifier.height(10.dp))
        if (vm.memories.isEmpty()) {
            Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
                Text("Abhi koi memory saved nahi hai.\nJab Klyra pooche tab Save dabao.", color = Clay.TextSub, fontSize = 13.sp)
            }
        } else {
            LazyColumn(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                itemsIndexed(vm.memories) { idx, mem ->
                    Row(
                        Modifier
                            .fillMaxWidth()
                            .clip(RoundedCornerShape(14.dp))
                            .background(GlassBg)
                            .border(1.dp, GlassBorder, RoundedCornerShape(14.dp))
                            .padding(12.dp),
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Text(mem, color = Color.White, fontSize = 14.sp, modifier = Modifier.weight(1f))
                        IconButton(onClick = { vm.deleteMemory(idx) }) {
                            Icon(Icons.Rounded.DeleteOutline, "Delete", tint = Clay.Danger, modifier = Modifier.size(18.dp))
                        }
                    }
                }
            }
        }
    }
}

@Composable
fun SettingsTab(vm: MainViewModel) {
    var provider by remember(vm.settings) { mutableStateOf(vm.settings.provider) }
    var apiKey by remember(vm.settings) { mutableStateOf(vm.settings.apiKey) }
    var model by remember(vm.settings) { mutableStateOf(vm.settings.model) }
    var customUrl by remember(vm.settings) { mutableStateOf(vm.settings.customBaseUrl) }
    var personality by remember(vm.settings) { mutableStateOf(vm.settings.personality) }

    Column(
        Modifier
            .fillMaxSize()
            .verticalScroll(rememberScrollState())
            .padding(16.dp),
        verticalArrangement = Arrangement.spacedBy(12.dp)
    ) {
        Text("Dimaag (Cloud AI Brain)", color = Clay.Cyan, fontSize = 18.sp, fontWeight = FontWeight.Bold)

        Row(Modifier.horizontalScroll(rememberScrollState()), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            AiProvider.entries.forEach { p ->
                val selected = p == provider
                Box(
                    Modifier
                        .clip(RoundedCornerShape(12.dp))
                        .background(if (selected) Clay.Purple else GlassBg)
                        .border(1.dp, if (selected) Clay.Purple else GlassBorder, RoundedCornerShape(12.dp))
                        .clickable {
                            provider = p
                            model = p.defaultModel
                        }
                        .padding(horizontal = 14.dp, vertical = 8.dp)
                ) {
                    Text(p.displayName, color = Color.White, fontSize = 13.sp, fontWeight = FontWeight.Medium)
                }
            }
        }

        if (provider == AiProvider.CUSTOM) {
            OutlinedTextField(
                value = customUrl,
                onValueChange = { customUrl = it },
                label = { Text("Custom Base URL") },
                modifier = Modifier.fillMaxWidth(),
                singleLine = true
            )
        }

        OutlinedTextField(
            value = model,
            onValueChange = { model = it },
            label = { Text("Model ID") },
            modifier = Modifier.fillMaxWidth(),
            singleLine = true
        )

        OutlinedTextField(
            value = apiKey,
            onValueChange = { apiKey = it },
            label = { Text("${provider.displayName} API Key (Encrypted)") },
            visualTransformation = PasswordVisualTransformation(),
            modifier = Modifier.fillMaxWidth(),
            singleLine = true
        )

        Text("Personality", color = Clay.TextSub, fontSize = 13.sp)
        Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            listOf("Friendly", "Playful", "Calm").forEach { mode ->
                val sel = personality == mode
                Box(
                    Modifier
                        .clip(RoundedCornerShape(12.dp))
                        .background(if (sel) Clay.Cyan.copy(alpha = 0.25f) else GlassBg)
                        .border(1.dp, if (sel) Clay.Cyan else GlassBorder, RoundedCornerShape(12.dp))
                        .clickable { personality = mode }
                        .padding(horizontal = 14.dp, vertical = 8.dp)
                ) {
                    Text(mode, color = Color.White, fontSize = 13.sp)
                }
            }
        }

        val draft = AiSettings(provider, apiKey, model, customUrl, personality)
        Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(10.dp)) {
            Button(
                onClick = { vm.updateSettings(draft) },
                colors = ButtonDefaults.buttonColors(containerColor = Clay.Purple),
                modifier = Modifier.weight(1f)
            ) { Text("Save") }
            OutlinedButton(
                onClick = { vm.testApiKey(draft) },
                modifier = Modifier.weight(1f)
            ) { Text("Test Key", color = Clay.Cyan) }
        }

        vm.testStatus?.let {
            Text(it, color = if (it.startsWith("Connected") || it.startsWith("Settings")) Clay.Success else Clay.Danger, fontSize = 12.sp)
        }

        Spacer(Modifier.height(8.dp))
        Text("Phase Status", color = Clay.Cyan, fontSize = 16.sp, fontWeight = FontWeight.Bold)
        listOf(
            "Phase 1-2: UI + Avatar + Voice" to "Ready",
            "Phase 3: Cloud AI + Memory + Emotions" to "Active",
            "Phase 4: Accessibility Automation" to "Next",
            "Phase 5: Screen OCR (MediaProjection)" to "Planned",
            "Phase 6-7: App Mgmt + Game Assistant" to "Planned"
        ).forEach { (k, v) ->
            Row(
                Modifier
                    .fillMaxWidth()
                    .clip(RoundedCornerShape(12.dp))
                    .background(GlassBg)
                    .border(1.dp, GlassBorder, RoundedCornerShape(12.dp))
                    .padding(12.dp),
                horizontalArrangement = Arrangement.SpaceBetween
            ) {
                Text(k, color = Color.White, fontSize = 13.sp)
                Text(v, color = if (v == "Ready" || v == "Active") Clay.Success else Clay.TextSub, fontSize = 12.sp)
            }
        }
    }
}

@Composable
fun BottomNavBar(vm: MainViewModel, onMic: () -> Unit) {
    Row(
        Modifier
            .fillMaxWidth()
            .background(Clay.Surface)
            .border(1.dp, GlassBorder)
            .padding(vertical = 8.dp, horizontal = 12.dp),
        horizontalArrangement = Arrangement.SpaceAround,
        verticalAlignment = Alignment.CenterVertically
    ) {
        NavItem(Icons.Rounded.Home, "Home", vm.activeTab == AppTab.HOME) { vm.activeTab = AppTab.HOME }
        NavItem(Icons.Rounded.Forum, "Chat", vm.activeTab == AppTab.CHAT) { vm.activeTab = AppTab.CHAT }

        Box(
            Modifier
                .size(54.dp)
                .clip(CircleShape)
                .background(
                    Brush.linearGradient(
                        if (vm.listening) listOf(Clay.Danger, Clay.Pink) else listOf(Clay.Purple, Clay.Cyan)
                    )
                )
                .clickable { onMic() },
            contentAlignment = Alignment.Center
        ) {
            Icon(Icons.Rounded.Mic, "Mic", tint = Color.White, modifier = Modifier.size(26.dp))
        }

        NavItem(Icons.Rounded.Psychology, "Yaadein", vm.activeTab == AppTab.MEMORY) { vm.activeTab = AppTab.MEMORY }
        NavItem(Icons.Rounded.Tune, "Settings", vm.activeTab == AppTab.SETTINGS) { vm.activeTab = AppTab.SETTINGS }
    }
}

@Composable
fun NavItem(icon: ImageVector, label: String, active: Boolean, onClick: () -> Unit) {
    Column(
        Modifier.clickable(onClick = onClick).padding(horizontal = 8.dp, vertical = 4.dp),
        horizontalAlignment = Alignment.CenterHorizontally
    ) {
        Icon(icon, label, tint = if (active) Clay.Cyan else Clay.TextSub, modifier = Modifier.size(22.dp))
        Text(label, color = if (active) Clay.Cyan else Clay.TextSub, fontSize = 10.sp)
    }
}
APP

echo "UI v2 (Matte-White Glass + Generators + Weather/Date/Battery) applied!"
