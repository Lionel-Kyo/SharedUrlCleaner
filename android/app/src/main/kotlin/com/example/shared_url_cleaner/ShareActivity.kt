package com.example.shared_url_cleaner

import android.app.Activity
import android.content.ClipData
import android.content.ClipboardManager
import android.content.Context
import android.net.Uri
import android.os.Bundle
import android.widget.Toast
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import java.net.HttpURLConnection
import java.net.URL

class ShareActivity : Activity() {

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        val sharedText = intent?.getStringExtra(android.content.Intent.EXTRA_TEXT)

        if (intent?.action == android.content.Intent.ACTION_SEND && sharedText != null) {
            resolveAndCleanUrl(sharedText)
        } else {
            finish()
        }
    }

    private fun resolveAndCleanUrl(rawInput: String) {
        val sanitizedInput = rawInput.trim()
        
        val urlRegex = Regex("""https?://(www\.)?[-a-zA-Z0-9@:%._+~#=]{1,256}\.[a-zA-Z0-9()]{1,6}\b([-a-zA-Z0-9()@:%_+.~#?&/=]*)""")
        val match = urlRegex.find(sanitizedInput)?.value

        if (match == null) {
            Toast.makeText(this, "No valid URL found in shared text.", Toast.LENGTH_SHORT).show()
            finish()
            return
        }

        val extractedUrl = match

        CoroutineScope(Dispatchers.IO).launch {
            var currentUrl = extractedUrl
            val redirectCodes = setOf(301, 302, 303, 307, 308)

            try {
                for (i in 0 until 5) {
                    val url = URL(currentUrl)
                    val conn = url.openConnection() as HttpURLConnection
                    conn.instanceFollowRedirects = false
                    conn.connectTimeout = 10000
                    conn.readTimeout = 10000
                    
                    conn.setRequestProperty("User-Agent", "curl/8.5.0")
                    conn.setRequestProperty("Accept", "*/*")

                    val statusCode = conn.responseCode

                    if (redirectCodes.contains(statusCode)) {
                        val redirectLocation = conn.getHeaderField("Location")
                        conn.disconnect()

                        if (!redirectLocation.isNullOrEmpty()) {
                            currentUrl = URL(URL(currentUrl), redirectLocation).toString()
                            continue
                        }
                    }
                    
                    conn.disconnect()
                    break
                }
            } catch (e: Exception) {
                currentUrl = extractedUrl
            }

            val cleanedUrl = cleanUrl(currentUrl)

            withContext(Dispatchers.Main) {
                copyToClipboard(cleanedUrl)
                Toast.makeText(applicationContext, "Tracker removed link copied to clipboard.", Toast.LENGTH_SHORT).show()
                finish()
            }
        }
    }

    private fun cleanUrl(targetUrl: String): String {
        return try {
            val uri = Uri.parse(targetUrl)
            val host = uri.host?.lowercase() ?: ""
            
            val builder = uri.buildUpon().clearQuery()

            if (host.contains("youtube.com") || host.contains("youtu.be")) {
                val vParam = uri.getQueryParameter("v")
                val tParam = uri.getQueryParameter("t")

                if (vParam != null) builder.appendQueryParameter("v", vParam)
                if (tParam != null) builder.appendQueryParameter("t", tParam)
            }

            builder.build().toString()
        } catch (e: Exception) {
            targetUrl
        }
    }

    private fun copyToClipboard(text: String) {
        val clipboard = getSystemService(Context.CLIPBOARD_SERVICE) as ClipboardManager
        val clip = ClipData.newPlainText("Cleaned URL", text)
        clipboard.setPrimaryClip(clip)
    }
}