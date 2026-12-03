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
