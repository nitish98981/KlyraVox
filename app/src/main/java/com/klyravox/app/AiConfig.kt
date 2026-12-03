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
