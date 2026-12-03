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
