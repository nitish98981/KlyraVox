package com.klyravox.app

import android.content.Context
import android.content.Intent
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.speech.RecognitionListener
import android.speech.RecognizerIntent
import android.speech.SpeechRecognizer
import android.speech.tts.TextToSpeech
import android.speech.tts.UtteranceProgressListener
import java.util.Locale

/** Speech-to-text (SpeechRecognizer) + text-to-speech (TextToSpeech). Main thread se use karo. */
class VoiceEngine(private val ctx: Context, private val cb: Callback) {

    interface Callback {
        fun onHeard(text: String)
        fun onListeningChanged(on: Boolean)
        fun onSpeakingChanged(on: Boolean)
        fun onLevel(level: Float)
        fun onMessage(msg: String)
    }

    private val main = Handler(Looper.getMainLooper())
    private var recognizer: SpeechRecognizer? = null
    private var tts: TextToSpeech? = null
    private var ttsReady = false

    /** Sunne ki bhasha. Hinglish bolne par hi-IN best chalta hai. */
    var locale: Locale = Locale("hi", "IN")

    private val devanagari = Regex("[\\u0900-\\u097F]")

    init {
        tts = TextToSpeech(ctx.applicationContext) { status ->
            ttsReady = status == TextToSpeech.SUCCESS
            if (ttsReady) {
                tts?.setPitch(1.2f)
                tts?.setOnUtteranceProgressListener(object : UtteranceProgressListener() {
                    override fun onStart(utteranceId: String?) {
                        main.post { cb.onSpeakingChanged(true) }
                    }

                    override fun onDone(utteranceId: String?) {
                        main.post { cb.onSpeakingChanged(false) }
                    }

                    @Deprecated("Deprecated in Java")
                    override fun onError(utteranceId: String?) {
                        main.post { cb.onSpeakingChanged(false) }
                    }
                })
            } else {
                main.post { cb.onMessage("Text-to-speech engine nahi mila") }
            }
        }
    }

    fun speak(text: String) {
        val t = tts
        if (!ttsReady || t == null) {
            cb.onMessage("Awaaz abhi ready nahi hai")
            return
        }
        // Romanized Hinglish ke liye Indian English voice, Devanagari ke liye Hindi voice.
        val want = if (devanagari.containsMatchIn(text)) Locale("hi", "IN") else Locale("en", "IN")
        val r = t.setLanguage(want)
        if (r == TextToSpeech.LANG_MISSING_DATA || r == TextToSpeech.LANG_NOT_SUPPORTED) {
            cb.onMessage("Is bhasha ka voice data nahi mila, default voice use ho rahi hai")
            t.setLanguage(Locale.getDefault())
        }
        t.speak(text, TextToSpeech.QUEUE_FLUSH, null, "klyra")
    }

    fun stopSpeaking() {
        tts?.stop()
        cb.onSpeakingChanged(false)
    }

    fun startListening() {
        if (!SpeechRecognizer.isRecognitionAvailable(ctx)) {
            cb.onMessage("Speech recognition available nahi (Google app / Speech services check karo)")
            return
        }
        stopSpeaking()
        recognizer?.destroy()
        val r = SpeechRecognizer.createSpeechRecognizer(ctx)
        r.setRecognitionListener(listener)
        recognizer = r
        val i = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
            putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
            putExtra(RecognizerIntent.EXTRA_LANGUAGE, locale.toLanguageTag())
            putExtra(RecognizerIntent.EXTRA_PARTIAL_RESULTS, false)
            putExtra(RecognizerIntent.EXTRA_MAX_RESULTS, 1)
            putExtra(RecognizerIntent.EXTRA_CALLING_PACKAGE, ctx.packageName)
        }
        r.startListening(i)
        cb.onListeningChanged(true)
    }

    fun stopListening() {
        recognizer?.cancel()
        cb.onLevel(0f)
        cb.onListeningChanged(false)
    }

    fun stopAll() {
        stopListening()
        stopSpeaking()
    }

    fun release() {
        recognizer?.destroy()
        recognizer = null
        tts?.stop()
        tts?.shutdown()
        tts = null
    }

    private fun errorText(code: Int): String = when (code) {
        SpeechRecognizer.ERROR_NO_MATCH,
        SpeechRecognizer.ERROR_SPEECH_TIMEOUT -> "Kuch sunai nahi diya, dobara try karo"
        SpeechRecognizer.ERROR_INSUFFICIENT_PERMISSIONS -> "Mic permission chahiye"
        SpeechRecognizer.ERROR_NETWORK,
        SpeechRecognizer.ERROR_NETWORK_TIMEOUT -> "Internet check karo (voice recognition ko net chahiye)"
        SpeechRecognizer.ERROR_RECOGNIZER_BUSY -> "Recognizer busy hai, thodi der baad try karo"
        else -> "Voice error ($code)"
    }

    private val listener = object : RecognitionListener {
        override fun onReadyForSpeech(params: Bundle?) {}
        override fun onBeginningOfSpeech() {}
        override fun onRmsChanged(rmsdB: Float) {
            cb.onLevel(((rmsdB + 2f) / 12f).coerceIn(0f, 1f))
        }

        override fun onBufferReceived(buffer: ByteArray?) {}
        override fun onEndOfSpeech() {}
        override fun onError(error: Int) {
            cb.onLevel(0f)
            cb.onListeningChanged(false)
            cb.onMessage(errorText(error))
        }

        override fun onResults(results: Bundle?) {
            cb.onLevel(0f)
            cb.onListeningChanged(false)
            val t = results?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)?.firstOrNull()
            if (!t.isNullOrBlank()) cb.onHeard(t) else cb.onMessage("Kuch samajh nahi aaya, dobara bolo")
        }

        override fun onPartialResults(partialResults: Bundle?) {}
        override fun onEvent(eventType: Int, params: Bundle?) {}
    }
}
