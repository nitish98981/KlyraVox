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
