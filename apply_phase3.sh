#!/data/data/com.termux/files/usr/bin/bash
set -e

# 1. app/build.gradle.kts
cat << 'GRADLE' > app/build.gradle.kts
plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
    id("org.jetbrains.kotlin.plugin.compose")
}

android {
    namespace = "com.klyravox.app"
    compileSdk = 34

    defaultConfig {
        applicationId = "com.klyravox.app"
        minSdk = 26
        targetSdk = 34
        versionCode = 3
        versionName = "0.3.0"
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }
    kotlinOptions { jvmTarget = "17" }
    buildFeatures { compose = true }
}

dependencies {
    val bom = platform("androidx.compose:compose-bom:2024.09.00")
    implementation(bom)
    implementation("androidx.compose.ui:ui")
    implementation("androidx.compose.material3:material3")
    implementation("androidx.compose.material:material-icons-extended")
    implementation("androidx.activity:activity-compose:1.9.2")
    implementation("androidx.lifecycle:lifecycle-viewmodel-compose:2.8.6")
    implementation("androidx.core:core-ktx:1.13.1")
    implementation("org.jetbrains.kotlinx:kotlinx-coroutines-android:1.8.1")
    implementation("androidx.security:security-crypto:1.1.0-alpha06")
}
GRADLE

# 2. AndroidManifest.xml (INTERNET permission added)
cat << 'MANIFEST' > app/src/main/AndroidManifest.xml
<?xml version="1.0" encoding="utf-8"?>
<manifest xmlns:android="http://schemas.android.com/apk/res/android">

    <uses-permission android:name="android.permission.INTERNET" />
    <uses-permission android:name="android.permission.RECORD_AUDIO" />

    <queries>
        <intent>
            <action android:name="android.speech.RecognitionService" />
        </intent>
        <intent>
            <action android:name="android.speech.tts.TextToSpeech" />
        </intent>
        <intent>
            <action android:name="android.intent.action.TTS_SERVICE" />
        </intent>
    </queries>

    <application
        android:allowBackup="false"
        android:label="KlyraVox"
        android:theme="@android:style/Theme.Material.NoActionBar">
        <activity
            android:name=".MainActivity"
            android:exported="true"
            android:windowSoftInputMode="adjustResize">
            <intent-filter>
                <action android:name="android.intent.action.MAIN" />
                <category android:name="android.intent.category.LAUNCHER" />
            </intent-filter>
        </activity>
    </application>
</manifest>
MANIFEST

# 3. Theme.kt (Clay Navy Dark Theme)
cat << 'THEME' > app/src/main/java/com/klyravox/app/Theme.kt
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
THEME

# 4. Emotion.kt (AI Emotion Tag Parser + Offline Fallback)
cat << 'EMOTION' > app/src/main/java/com/klyravox/app/Emotion.kt
package com.klyravox.app

enum class Emotion(val res: Int, val label: String) {
    NORMAL(R.drawable.expr_normal, "Normal"),
    HAPPY(R.drawable.expr_happy, "Happy"),
    WINK(R.drawable.expr_wink, "Wink"),
    ANGRY(R.drawable.expr_angry, "Angry"),
    SAD(R.drawable.expr_sad, "Sad"),
    SURPRISED(R.drawable.expr_surprised, "Surprised"),
    THINKING(R.drawable.expr_thinking, "Thinking"),
    SHY(R.drawable.expr_shy, "Shy"),
    PLAYFUL(R.drawable.expr_playful, "Playful"),
    SLEEP(R.drawable.expr_sleep, "Sleep");

    companion object {
        fun fromTag(tag: String?): Emotion =
            entries.firstOrNull { it.name.equals(tag?.trim(), ignoreCase = true) } ?: NORMAL
    }
}

data class ParsedAiReply(
    val text: String,
    val emotion: Emotion,
    val memorySuggestion: String?
)

object AiTagParser {
    private val emotionRx = Regex("\\[EMOTION:([A-Za-z]+)]", RegexOption.IGNORE_CASE)
    private val memoryRx = Regex("\\[REMEMBER:([^\\]]+)]", RegexOption.IGNORE_CASE)

    fun parse(raw: String): ParsedAiReply {
        val emoMatch = emotionRx.find(raw)
        val emotion = Emotion.fromTag(emoMatch?.groupValues?.getOrNull(1))
        val memMatch = memoryRx.find(raw)
        val mem = memMatch?.groupValues?.getOrNull(1)?.trim()?.takeIf { it.isNotEmpty() }
        val clean = raw
            .replace(emotionRx, "")
            .replace(memoryRx, "")
            .trim()
        return ParsedAiReply(clean.ifEmpty { "..." }, emotion, mem)
    }
}

/** Offline fallback jab API key set na ho */
object EmotionRules {
    private val splitter = Regex("[\\p{L}\\p{M}]+")

    fun fromText(raw: String): Emotion {
        val t = raw.lowercase()
        val w = splitter.findAll(t).map { it.value }.toSet()
        fun has(vararg k: String) = k.any { it in w }
        return when {
            has("udaas", "dukhi", "sad", "rona") -> Emotion.SAD
            has("gussa", "angry", "bakwas") -> Emotion.ANGRY
            has("pyaar", "cute", "sundar", "sweet") -> Emotion.SHY
            has("thanks", "shukriya", "mast", "awesome", "badhiya") -> Emotion.HAPPY
            has("wow", "omg", "really") -> Emotion.SURPRISED
            has("joke", "mazak", "masti", "funny") -> Emotion.PLAYFUL
            has("hi", "hello", "hey", "namaste") -> Emotion.WINK
            "?" in t -> Emotion.THINKING
            else -> Emotion.NORMAL
        }
    }

    fun offlineReply(): String =
        "Abhi mera Cloud AI Brain connected nahi hai. Settings mein jaakar apni Gemini/OpenRouter/Groq API key save karo!"
}
EMOTION

# 5. AiConfig.kt (Providers + Encrypted Storage)
cat << 'CONFIG' > app/src/main/java/com/klyravox/app/AiConfig.kt
package com.klyravox.app

import android.content.Context
import android.content.SharedPreferences
import androidx.security.crypto.EncryptedSharedPreferences
import androidx.security.crypto.MasterKey
import org.json.JSONArray

enum class AiProvider(
    val displayName: String,
    val defaultUrl: String,
    val defaultModel: String,
    val isGemini: Boolean = false
) {
    GEMINI("Gemini", "https://generativelanguage.googleapis.com/v1beta", "gemini-2.0-flash", true),
    OPENROUTER("OpenRouter", "https://openrouter.ai/api/v1", "meta-llama/llama-3.3-70b-instruct:free"),
    GROQ("Groq", "https://api.groq.com/openai/v1", "llama-3.3-70b-versatile"),
    DEEPSEEK("DeepSeek", "https://api.deepseek.com/v1", "deepseek-chat"),
    OPENAI("OpenAI", "https://api.openai.com/v1", "gpt-4o-mini"),
    CUSTOM("Custom", "https://api.openai.com/v1", "gpt-4o-mini")
}

data class AiSettings(
    val provider: AiProvider = AiProvider.GEMINI,
    val apiKey: String = "",
    val model: String = AiProvider.GEMINI.defaultModel,
    val customBaseUrl: String = AiProvider.CUSTOM.defaultUrl,
    val personality: String = "Friendly"
)

class SecureStore(ctx: Context) {
    private val prefs: SharedPreferences = try {
        val key = MasterKey.Builder(ctx).setKeyScheme(MasterKey.KeyScheme.AES256_GCM).build()
        EncryptedSharedPreferences.create(
            ctx,
            "klyra_secure_prefs",
            key,
            EncryptedSharedPreferences.PrefKeyEncryptionScheme.AES256_SIV,
            EncryptedSharedPreferences.PrefValueEncryptionScheme.AES256_GCM
        )
    } catch (_: Exception) {
        ctx.getSharedPreferences("klyra_fallback_prefs", Context.MODE_PRIVATE)
    }

    fun loadSettings(): AiSettings {
        val pName = prefs.getString("provider", AiProvider.GEMINI.name) ?: AiProvider.GEMINI.name
        val provider = AiProvider.entries.firstOrNull { it.name == pName } ?: AiProvider.GEMINI
        return AiSettings(
            provider = provider,
            apiKey = prefs.getString("api_key_${provider.name}", "") ?: "",
            model = prefs.getString("model_${provider.name}", provider.defaultModel) ?: provider.defaultModel,
            customBaseUrl = prefs.getString("custom_url", AiProvider.CUSTOM.defaultUrl) ?: AiProvider.CUSTOM.defaultUrl,
            personality = prefs.getString("personality", "Friendly") ?: "Friendly"
        )
    }

    fun saveSettings(s: AiSettings) {
        prefs.edit()
            .putString("provider", s.provider.name)
            .putString("api_key_${s.provider.name}", s.apiKey.trim())
            .putString("model_${s.provider.name}", s.model.trim().ifEmpty { s.provider.defaultModel })
            .putString("custom_url", s.customBaseUrl.trim())
            .putString("personality", s.personality)
            .apply()
    }

    fun loadMemories(): List<String> {
        val raw = prefs.getString("memories_json", "[]") ?: "[]"
        return try {
            val arr = JSONArray(raw)
            List(arr.length()) { arr.getString(it) }
        } catch (_: Exception) {
            emptyList()
        }
    }

    fun saveMemories(list: List<String>) {
        val arr = JSONArray()
        list.forEach { arr.put(it) }
        prefs.edit().putString("memories_json", arr.toString()).apply()
    }
}
CONFIG

# 6. AiBrain.kt (Cloud API Client)
cat << 'BRAIN' > app/src/main/java/com/klyravox/app/AiBrain.kt
package com.klyravox.app

import java.io.BufferedReader
import java.io.InputStreamReader
import java.io.OutputStreamWriter
import java.net.HttpURLConnection
import java.net.URL
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import org.json.JSONArray
import org.json.JSONObject

class AiBrain {

    private fun buildSystemPrompt(settings: AiSettings, memories: List<String>): String {
        val tone = when (settings.personality) {
            "Playful" -> "Tu thodi masti-mazak aur playful anime companion hai."
            "Calm" -> "Tu shaant, helpful aur supportive anime companion hai."
            else -> "Tu ek friendly, warm aur smart anime companion hai."
        }
        val memBlock = if (memories.isEmpty()) "" else
            "\nUser ke baare mein approved yaadein:\n" + memories.joinToString("\n") { "- $it" }

        return """
            Tumhara naam Klyra hai (KlyraVox app ki AI anime companion). $tone
            Hinglish mein short, natural aur clear jawab do (jab tak user English ya pure Hindi na maange).
            HAR jawab ki shuruat mein ek emotion tag zaroor lagao:
            [EMOTION:NORMAL], [EMOTION:HAPPY], [EMOTION:WINK], [EMOTION:ANGRY], [EMOTION:SAD], [EMOTION:SURPRISED], [EMOTION:THINKING], [EMOTION:SHY], [EMOTION:PLAYFUL], ya [EMOTION:SLEEP].
            Agar user apne baare mein koi nayi important baat bataye (naam, pasand, goal), to jawab ke aakhir mein optional tag add kar sakti ho: [REMEMBER:short fact].
            $memBlock
        """.trimIndent()
    }

    suspend fun chat(
        settings: AiSettings,
        history: List<Msg>,
        memories: List<String>
    ): Result<ParsedAiReply> = withContext(Dispatchers.IO) {
        if (settings.apiKey.isBlank()) {
            return@withContext Result.failure(IllegalStateException("API key set nahi hai"))
        }
        try {
            val sys = buildSystemPrompt(settings, memories)
            val recent = history.takeLast(12)
            val raw = if (settings.provider.isGemini) {
                callGemini(settings, sys, recent)
            } else {
                callOpenAiCompat(settings, sys, recent)
            }
            Result.success(AiTagParser.parse(raw))
        } catch (e: Exception) {
            Result.failure(e)
        }
    }

    suspend fun testConnection(settings: AiSettings): Result<String> = withContext(Dispatchers.IO) {
        if (settings.apiKey.isBlank()) return@withContext Result.failure(Exception("API key khali hai"))
        try {
            val testMsg = listOf(Msg("Say hi in 3 words.", true))
            val raw = if (settings.provider.isGemini) {
                callGemini(settings, "Reply briefly.", testMsg)
            } else {
                callOpenAiCompat(settings, "Reply briefly.", testMsg)
            }
            Result.success(raw.take(80))
        } catch (e: Exception) {
            Result.failure(e)
        }
    }

    private fun callGemini(settings: AiSettings, sys: String, history: List<Msg>): String {
        val model = settings.model.ifBlank { AiProvider.GEMINI.defaultModel }
        val url = "${settings.provider.defaultUrl}/models/$model:generateContent?key=${settings.apiKey}"
        val contents = JSONArray()
        history.forEach { m ->
            contents.put(JSONObject().apply {
                put("role", if (m.fromUser) "user" else "model")
                put("parts", JSONArray().put(JSONObject().put("text", m.text)))
            })
        }
        val body = JSONObject().apply {
            put("systemInstruction", JSONObject().put("parts", JSONArray().put(JSONObject().put("text", sys))))
            put("contents", contents)
        }
        val resp = postJson(url, body.toString(), emptyMap())
        val json = JSONObject(resp)
        return json.getJSONArray("candidates")
            .getJSONObject(0)
            .getJSONObject("content")
            .getJSONArray("parts")
            .getJSONObject(0)
            .getString("text")
    }

    private fun callOpenAiCompat(settings: AiSettings, sys: String, history: List<Msg>): String {
        val base = if (settings.provider == AiProvider.CUSTOM) settings.customBaseUrl.trimEnd('/')
        else settings.provider.defaultUrl.trimEnd('/')
        val url = "$base/chat/completions"
        val msgs = JSONArray().apply {
            put(JSONObject().put("role", "system").put("content", sys))
            history.forEach { m ->
                put(JSONObject().put("role", if (m.fromUser) "user" else "assistant").put("content", m.text))
            }
        }
        val body = JSONObject().apply {
            put("model", settings.model.ifBlank { settings.provider.defaultModel })
            put("messages", msgs)
        }
        val headers = mutableMapOf("Authorization" to "Bearer ${settings.apiKey}")
        if (settings.provider == AiProvider.OPENROUTER) {
            headers["HTTP-Referer"] = "https://github.com/nitish98981"
            headers["X-Title"] = "KlyraVox"
        }
        val resp = postJson(url, body.toString(), headers)
        val json = JSONObject(resp)
        return json.getJSONArray("choices")
            .getJSONObject(0)
            .getJSONObject("message")
            .getString("content")
    }

    private fun postJson(urlStr: String, body: String, headers: Map<String, String>): String {
        val conn = (URL(urlStr).openConnection() as HttpURLConnection).apply {
            requestMethod = "POST"
            connectTimeout = 20_000
            readTimeout = 30_000
            doOutput = true
            setRequestProperty("Content-Type", "application/json")
            headers.forEach { (k, v) -> setRequestProperty(k, v) }
        }
        OutputStreamWriter(conn.outputStream).use { it.write(body) }
        val code = conn.responseCode
        val stream = if (code in 200..299) conn.inputStream else conn.errorStream
        val text = BufferedReader(InputStreamReader(stream)).use { it.readText() }
        conn.disconnect()
        if (code !in 200..299) {
            throw RuntimeException("HTTP $code: ${text.take(180)}")
        }
        return text
    }
}
BRAIN

# 7. MainViewModel.kt (Brain + Memory + UI State)
cat << 'VM' > app/src/main/java/com/klyravox/app/MainViewModel.kt
package com.klyravox.app

import android.app.Application
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.mutableLongStateOf
import androidx.compose.runtime.mutableStateListOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.lifecycle.AndroidViewModel
import androidx.lifecycle.viewModelScope
import java.util.Locale
import kotlinx.coroutines.Job
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch

data class Msg(val text: String, val fromUser: Boolean)

enum class AppTab { HOME, CHAT, MEMORY, SETTINGS }

class MainViewModel(app: Application) : AndroidViewModel(app), VoiceEngine.Callback {

    private val store = SecureStore(app)
    private val brain = AiBrain()
    private val voice = VoiceEngine(app, this)

    var settings by mutableStateOf(store.loadSettings())
    val memories = mutableStateListOf<String>().apply { addAll(store.loadMemories()) }
    var pendingMemory by mutableStateOf<String?>(null)

    val messages = mutableStateListOf(
        Msg("Namaste! Main Klyra hoon. Settings mein apni API key daalo, phir hum asli baat-cheet shuru karenge!", false)
    )

    var activeTab by mutableStateOf(AppTab.HOME)
    var observing by mutableStateOf(false)
    var status by mutableStateOf("Idle")
    var emotion by mutableStateOf(Emotion.NORMAL)
    var listening by mutableStateOf(false)
    var speaking by mutableStateOf(false)
    var thinking by mutableStateOf(false)
    var micLevel by mutableFloatStateOf(0f)
    var hindiMode by mutableStateOf(true)
    var speakReplies by mutableStateOf(true)
    var lastActive by mutableLongStateOf(System.currentTimeMillis())
    var testStatus by mutableStateOf<String?>(null)

    private var calmJob: Job? = null
    private var aiJob: Job? = null

    val isBrainReady: Boolean get() = settings.apiKey.isNotBlank()

    private fun touch() {
        lastActive = System.currentTimeMillis()
        calmJob?.cancel()
        if (emotion == Emotion.SLEEP) emotion = Emotion.NORMAL
    }

    fun send(text: String) {
        val t = text.trim()
        if (t.isEmpty()) return
        touch()
        messages.add(Msg(t, true))

        if (!isBrainReady) {
            val e = EmotionRules.fromText(t)
            val reply = EmotionRules.offlineReply()
            messages.add(Msg(reply, false))
            emotion = e
            if (speakReplies) voice.speak(reply) else scheduleCalm()
            return
        }

        aiJob?.cancel()
        thinking = true
        emotion = Emotion.THINKING
        status = "Soch rahi hoon..."

        aiJob = viewModelScope.launch {
            val result = brain.chat(settings, messages.toList(), memories.toList())
            thinking = false
            result.onSuccess { parsed ->
                messages.add(Msg(parsed.text, false))
                emotion = parsed.emotion
                status = "Idle"
                if (parsed.memorySuggestion != null && parsed.memorySuggestion !in memories) {
                    pendingMemory = parsed.memorySuggestion
                }
                if (speakReplies) voice.speak(parsed.text) else scheduleCalm()
            }.onFailure { err ->
                emotion = Emotion.SAD
                status = "API Error"
                messages.add(Msg("AI se connect nahi ho paya: ${err.message}", false))
            }
        }
    }

    fun updateSettings(newSettings: AiSettings) {
        settings = newSettings
        store.saveSettings(newSettings)
        testStatus = "Settings saved!"
    }

    fun testApiKey(candidate: AiSettings) {
        testStatus = "Testing connection..."
        viewModelScope.launch {
            val res = brain.testConnection(candidate)
            testStatus = res.fold(
                onSuccess = { "Connected! Reply: $it" },
                onFailure = { "Failed: ${it.message}" }
            )
        }
    }

    fun approveMemory() {
        val m = pendingMemory ?: return
        if (m !in memories) {
            memories.add(m)
            store.saveMemories(memories.toList())
        }
        pendingMemory = null
        status = "Yaad save ho gayi"
    }

    fun rejectMemory() {
        pendingMemory = null
    }

    fun deleteMemory(index: Int) {
        if (index in memories.indices) {
            memories.removeAt(index)
            store.saveMemories(memories.toList())
        }
    }

    fun clearMemories() {
        memories.clear()
        store.saveMemories(emptyList())
    }

    fun startListening() {
        touch()
        voice.startListening()
    }

    fun stopListening() = voice.stopListening()

    fun toggleLang() {
        hindiMode = !hindiMode
        voice.locale = if (hindiMode) Locale("hi", "IN") else Locale("en", "IN")
        status = if (hindiMode) "Bhasha: Hindi/Hinglish" else "Bhasha: English"
    }

    fun toggleSpeakReplies() {
        speakReplies = !speakReplies
        if (!speakReplies) voice.stopSpeaking()
    }

    fun toggleObserving() {
        observing = !observing
        status = if (observing) "Screen Watch ON (Phase 5)" else "Idle"
    }

    fun goToSleep() {
        if (!listening && !speaking && !thinking) {
            emotion = Emotion.SLEEP
            status = "Idle"
        }
    }

    fun stopAll() {
        aiJob?.cancel()
        thinking = false
        voice.stopAll()
        observing = false
        emotion = Emotion.NORMAL
        status = "Stopped"
    }

    private fun scheduleCalm() {
        calmJob?.cancel()
        calmJob = viewModelScope.launch {
            delay(4500)
            if (!speaking && !listening && !thinking && emotion != Emotion.SLEEP) {
                emotion = Emotion.NORMAL
            }
        }
    }

    override fun onHeard(text: String) = send(text)
    override fun onListeningChanged(on: Boolean) {
        listening = on
        if (on) status = "Sun rahi hoon..."
        else if (status == "Sun rahi hoon...") status = "Idle"
    }
    override fun onSpeakingChanged(on: Boolean) {
        speaking = on
        if (on) status = "Bol rahi hoon..."
        else {
            if (status == "Bol rahi hoon...") status = "Idle"
            scheduleCalm()
        }
    }
    override fun onLevel(level: Float) { micLevel = level }
    override fun onMessage(msg: String) { status = msg }
    override fun onCleared() { voice.release() }
}
VM

# 8. KlyraApp.kt (Clay Navy Redesign + Settings + Memory + Chat)
cat << 'APP' > app/src/main/java/com/klyravox/app/KlyraApp.kt
package com.klyravox.app

import android.Manifest
import android.content.pm.PackageManager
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
import androidx.compose.material.icons.filled.ChatBubbleOutline
import androidx.compose.material.icons.filled.Delete
import androidx.compose.material.icons.filled.Home
import androidx.compose.material.icons.filled.Mic
import androidx.compose.material.icons.filled.Psychology
import androidx.compose.material.icons.filled.Send
import androidx.compose.material.icons.filled.Settings
import androidx.compose.material.icons.filled.Stop
import androidx.compose.material.icons.filled.Visibility
import androidx.compose.material.icons.filled.VolumeOff
import androidx.compose.material.icons.filled.VolumeUp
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
import kotlinx.coroutines.delay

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
        ClayChip(if (vm.hindiMode) "HI" else "EN", Clay.Purple) { vm.toggleLang() }
        Spacer(Modifier.width(6.dp))
        Box(
            Modifier
                .size(36.dp)
                .clip(CircleShape)
                .background(Clay.Card)
                .border(1.dp, Clay.CardBorder, CircleShape)
                .clickable { vm.toggleSpeakReplies() },
            contentAlignment = Alignment.Center
        ) {
            Icon(
                if (vm.speakReplies) Icons.Default.VolumeUp else Icons.Default.VolumeOff,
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
                Icon(Icons.Default.Stop, "Stop", tint = Clay.Danger, modifier = Modifier.size(14.dp))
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
            .background(Clay.Card)
            .border(1.dp, accent.copy(alpha = 0.5f), RoundedCornerShape(50))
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
    Box(Modifier.fillMaxWidth().height(290.dp), contentAlignment = Alignment.Center) {
        Canvas(Modifier.fillMaxSize()) {
            val r = size.width * 0.62f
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
    var input by remember { mutableStateOf("") }
    val lastAiMsg = vm.messages.lastOrNull { !it.fromUser }?.text ?: ""

    Column(
        Modifier
            .fillMaxSize()
            .padding(horizontal = 16.dp),
        verticalArrangement = Arrangement.SpaceBetween
    ) {
        Column(horizontalAlignment = Alignment.CenterHorizontally) {
            AvatarView(vm.emotion, vm.speaking, vm.listening, vm.micLevel)

            // Memory Approval Banner (Privacy-First)
            vm.pendingMemory?.let { mem ->
                Row(
                    Modifier
                        .fillMaxWidth()
                        .padding(bottom = 8.dp)
                        .clip(RoundedCornerShape(16.dp))
                        .background(Clay.Purple.copy(alpha = 0.18f))
                        .border(1.dp, Clay.Purple.copy(alpha = 0.5f), RoundedCornerShape(16.dp))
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

            // Latest Klyra Bubble
            Box(
                Modifier
                    .fillMaxWidth()
                    .clip(RoundedCornerShape(18.dp))
                    .background(Clay.Card)
                    .border(1.dp, Clay.CardBorder, RoundedCornerShape(18.dp))
                    .padding(14.dp)
            ) {
                Text(
                    lastAiMsg,
                    color = Color.White,
                    fontSize = 14.sp,
                    maxLines = 4,
                    overflow = TextOverflow.Ellipsis
                )
            }

            Spacer(Modifier.height(12.dp))

            // 3 Clay Info Cards (Maya-inspired)
            Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                InfoCard("Mood", vm.emotion.label, Clay.Pink, Modifier.weight(1f)) {}
                InfoCard(
                    "Brain",
                    if (vm.isBrainReady) vm.settings.provider.displayName else "Offline",
                    if (vm.isBrainReady) Clay.Cyan else Clay.TextSub,
                    Modifier.weight(1f)
                ) { vm.activeTab = AppTab.SETTINGS }
                InfoCard(
                    "Screen",
                    if (vm.observing) "ON" else "OFF",
                    if (vm.observing) Clay.Danger else Clay.TextSub,
                    Modifier.weight(1f)
                ) { vm.toggleObserving() }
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
fun InfoCard(title: String, value: String, accent: Color, modifier: Modifier, onClick: () -> Unit) {
    Column(
        modifier
            .clip(RoundedCornerShape(16.dp))
            .background(Clay.Surface)
            .border(1.dp, Clay.CardBorder, RoundedCornerShape(16.dp))
            .clickable(onClick = onClick)
            .padding(12.dp),
        horizontalAlignment = Alignment.CenterHorizontally
    ) {
        Text(title, color = Clay.TextSub, fontSize = 11.sp)
        Spacer(Modifier.height(4.dp))
        Text(value, color = accent, fontSize = 13.sp, fontWeight = FontWeight.Bold, maxLines = 1)
    }
}

@Composable
fun CapsuleInputBar(value: String, onValueChange: (String) -> Unit, onSend: () -> Unit) {
    Row(
        Modifier
            .fillMaxWidth()
            .padding(vertical = 10.dp)
            .clip(RoundedCornerShape(28.dp))
            .background(Clay.Surface)
            .border(1.dp, Clay.CardBorder, RoundedCornerShape(28.dp))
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
            Icon(Icons.Default.Send, "Send", tint = Clay.Cyan)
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
                            .background(if (m.fromUser) Clay.Purple.copy(alpha = 0.35f) else Clay.Card)
                            .border(
                                1.dp,
                                if (m.fromUser) Clay.Purple else Clay.CardBorder,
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
                            .background(Clay.Card)
                            .border(1.dp, Clay.CardBorder, RoundedCornerShape(14.dp))
                            .padding(12.dp),
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Text(mem, color = Color.White, fontSize = 14.sp, modifier = Modifier.weight(1f))
                        IconButton(onClick = { vm.deleteMemory(idx) }) {
                            Icon(Icons.Default.Delete, "Delete", tint = Clay.Danger, modifier = Modifier.size(18.dp))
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

        // Provider Selector
        Row(Modifier.horizontalScroll(rememberScrollState()), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            AiProvider.entries.forEach { p ->
                val selected = p == provider
                Box(
                    Modifier
                        .clip(RoundedCornerShape(12.dp))
                        .background(if (selected) Clay.Purple else Clay.Card)
                        .border(1.dp, if (selected) Clay.Purple else Clay.CardBorder, RoundedCornerShape(12.dp))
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
                        .background(if (sel) Clay.Cyan.copy(alpha = 0.25f) else Clay.Card)
                        .border(1.dp, if (sel) Clay.Cyan else Clay.CardBorder, RoundedCornerShape(12.dp))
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
                    .background(Clay.Card)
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
            .border(1.dp, Clay.CardBorder)
            .padding(vertical = 8.dp, horizontal = 12.dp),
        horizontalArrangement = Arrangement.SpaceAround,
        verticalAlignment = Alignment.CenterVertically
    ) {
        NavItem(Icons.Default.Home, "Home", vm.activeTab == AppTab.HOME) { vm.activeTab = AppTab.HOME }
        NavItem(Icons.Default.ChatBubbleOutline, "Chat", vm.activeTab == AppTab.CHAT) { vm.activeTab = AppTab.CHAT }

        // Center Glowing Mic Button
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
            Icon(Icons.Default.Mic, "Mic", tint = Color.White, modifier = Modifier.size(26.dp))
        }

        NavItem(Icons.Default.Psychology, "Yaadein", vm.activeTab == AppTab.MEMORY) { vm.activeTab = AppTab.MEMORY }
        NavItem(Icons.Default.Settings, "Settings", vm.activeTab == AppTab.SETTINGS) { vm.activeTab = AppTab.SETTINGS }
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

echo "Phase 3 + Clay Navy UI patch applied successfully!"
