package com.klyravox.app

enum class Emotion(val res: Int) {
    NORMAL(R.drawable.expr_normal),
    HAPPY(R.drawable.expr_happy),
    WINK(R.drawable.expr_wink),
    ANGRY(R.drawable.expr_angry),
    SAD(R.drawable.expr_sad),
    SURPRISED(R.drawable.expr_surprised),
    THINKING(R.drawable.expr_thinking),
    SHY(R.drawable.expr_shy),
    PLAYFUL(R.drawable.expr_playful),
    SLEEP(R.drawable.expr_sleep)
}

/**
 * PLACEHOLDER: simple keyword rules. Phase 3 mein AI brain emotion tag khud return karega
 * aur ye object replace ho jayega.
 */
object EmotionRules {
    private val splitter = Regex("[\\p{L}\\p{M}]+")

    fun fromText(raw: String): Emotion {
        val t = raw.lowercase()
        val w = splitter.findAll(t).map { it.value }.toSet()
        fun has(vararg k: String) = k.any { it in w }
        return when {
            has("udaas", "dukhi", "sad", "rona", "ro", "उदास", "दुखी") || "bura lag" in t -> Emotion.SAD
            has("gussa", "angry", "bakwas", "hate", "गुस्सा") -> Emotion.ANGRY
            has("pyaar", "cute", "sundar", "beautiful", "pretty", "sweet", "प्यार") -> Emotion.SHY
            has(
                "thanks", "thank", "shukriya", "dhanyavad", "mast", "awesome", "great",
                "badhiya", "zabardast", "khush", "शुक्रिया", "धन्यवाद", "बढ़िया"
            ) -> Emotion.HAPPY
            has("wow", "omg", "really") || "sach mein" in t -> Emotion.SURPRISED
            has("joke", "mazak", "masti", "funny") -> Emotion.PLAYFUL
            has("hi", "hello", "hey", "namaste", "नमस्ते", "हेलो") ||
                "kaise ho" in t || "good morning" in t -> Emotion.WINK
            "?" in t || has("kya", "kaise", "kyun", "kyu", "why", "how", "what", "kaun", "kab", "kahan") -> Emotion.THINKING
            else -> Emotion.NORMAL
        }
    }

    fun replyFor(e: Emotion): String = when (e) {
        Emotion.SAD -> "Arre, kya hua? Main yahin hoon, batao."
        Emotion.ANGRY -> "Sorry, gussa mat ho. Main theek karne ki koshish karungi."
        Emotion.SHY -> "Hehe, aise mat bolo, sharma jaungi."
        Emotion.HAPPY -> "Yay! Mujhe bhi achha laga."
        Emotion.SURPRISED -> "Sach mein! Mujhe bhi aashcharya hua."
        Emotion.PLAYFUL -> "Hehe, masti mood on hai!"
        Emotion.WINK -> "Namaste! Bolo, aaj kya karna hai?"
        Emotion.THINKING -> "Hmm, sochne do. Is sawal ka asli jawab Phase 3 mein milega, jab mera AI brain judega."
        else -> "Theek hai, sun liya. Asli samajh aur jawab dene ke liye AI brain Phase 3 mein judega."
    }
}
