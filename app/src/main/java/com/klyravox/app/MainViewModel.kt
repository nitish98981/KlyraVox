package com.klyravox.app

import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateListOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.lifecycle.ViewModel

data class Msg(val text: String, val fromUser: Boolean)

class MainViewModel : ViewModel() {
    val messages = mutableStateListOf(
        Msg("Namaste! Main Klyra hoon. Abhi Phase 1 (basic UI) chal raha hai, baaki features aage ke phases mein judenge.", false)
    )
    var observing by mutableStateOf(false)
    var status by mutableStateOf("Idle")

    fun send(text: String) {
        val t = text.trim()
        if (t.isEmpty()) return
        messages.add(Msg(t, true))
        messages.add(Msg("AI brain Phase 3 mein judega. Abhi main sirf tumhara message dekh sakti hoon.", false))
    }

    fun toggleObserving(on: Boolean) {
        observing = on
        status = if (on) "Observation ON (Phase 5 mein kaam karega)" else "Idle"
    }

    fun stopAutomation() {
        observing = false
        status = "Automation stopped"
    }

    fun micTapped() {
        status = "Voice Phase 2 mein aayega"
    }
}
