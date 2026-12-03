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

class MainViewModel(app: Application) : AndroidViewModel(app), VoiceEngine.Callback {

    val messages = mutableStateListOf(
        Msg("Namaste! Main Klyra hoon. Mic dabao aur bolo, ya type karo. Asli AI jawab Phase 3 mein judenge.", false)
    )
    var observing by mutableStateOf(false)
    var status by mutableStateOf("Idle")
    var emotion by mutableStateOf(Emotion.NORMAL)
    var listening by mutableStateOf(false)
    var speaking by mutableStateOf(false)
    var micLevel by mutableFloatStateOf(0f)
    var hindiMode by mutableStateOf(true)
    var speakReplies by mutableStateOf(true)
    var lastActive by mutableLongStateOf(System.currentTimeMillis())

    private val voice = VoiceEngine(app, this)
    private var calmJob: Job? = null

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
        val e = EmotionRules.fromText(t)
        val reply = EmotionRules.replyFor(e)
        messages.add(Msg(reply, false))
        emotion = e
        if (speakReplies) voice.speak(reply) else scheduleCalm()
    }

    fun startListening() {
        touch()
        voice.startListening()
    }

    fun stopListening() = voice.stopListening()

    fun toggleLang() {
        hindiMode = !hindiMode
        voice.locale = if (hindiMode) Locale("hi", "IN") else Locale("en", "IN")
        status = if (hindiMode) "Sunne ki bhasha: Hindi/Hinglish" else "Sunne ki bhasha: English"
    }

    fun toggleSpeakReplies() {
        speakReplies = !speakReplies
        if (!speakReplies) voice.stopSpeaking()
    }

    fun toggleObserving(on: Boolean) {
        observing = on
        status = if (on) "Observation ON (Phase 5 mein kaam karega)" else "Idle"
    }

    fun goToSleep() {
        if (!listening && !speaking) {
            emotion = Emotion.SLEEP
            status = "Idle"
        }
    }

    fun stopAutomation() {
        voice.stopAll()
        observing = false
        status = "Automation stopped"
    }

    private fun scheduleCalm() {
        calmJob?.cancel()
        calmJob = viewModelScope.launch {
            delay(4000)
            if (!speaking && !listening && emotion != Emotion.SLEEP) emotion = Emotion.NORMAL
        }
    }

    // VoiceEngine.Callback
    override fun onHeard(text: String) = send(text)

    override fun onListeningChanged(on: Boolean) {
        listening = on
        if (on) status = "Sun rahi hoon..."
        else if (status == "Sun rahi hoon...") status = "Idle"
    }

    override fun onSpeakingChanged(on: Boolean) {
        speaking = on
        if (on) {
            status = "Bol rahi hoon..."
        } else {
            if (status == "Bol rahi hoon...") status = "Idle"
            scheduleCalm()
        }
    }

    override fun onLevel(level: Float) {
        micLevel = level
    }

    override fun onMessage(msg: String) {
        status = msg
    }

    override fun onCleared() {
        voice.release()
    }
}
