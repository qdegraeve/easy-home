package app.easyhome.android

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import java.io.IOException
import java.net.HttpURLConnection
import java.net.URL
import kotlin.concurrent.thread
import org.json.JSONException
import org.json.JSONObject

// The "Fait" button of a reminder (ADR 0021): sends the token of the notification to Rails in the background, without
// opening the app, then says how it went in place of the notification.
class CompletionReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val token = intent.getStringExtra(TOKEN_EXTRA) ?: return
        val thread = intent.getStringExtra(THREAD_EXTRA) ?: return
        val title = intent.getStringExtra(TITLE_EXTRA)
        val path = intent.getStringExtra(PushNotifications.PATH_EXTRA)

        PushNotifications.showSending(context, thread, title, path)
        // The request runs out of the main thread; goAsync keeps the app alive until it ends.
        val pending = goAsync()
        thread {
            try {
                when (val answer = complete(token)) {
                    Answer.Done -> PushNotifications.cancel(context, thread)
                    is Answer.AlreadyDone -> PushNotifications.showAlreadyDone(context, thread, title, answer.by, path)
                    Answer.Failed -> PushNotifications.showFailure(context, thread, title, path)
                }
            } finally {
                pending.finish()
            }
        }
    }

    private sealed interface Answer {
        data object Done : Answer
        data class AlreadyDone(val by: String?) : Answer
        data object Failed : Answer
    }

    // POST /api/v1/push_completions: done, already done (by whom), or anything else (expired, forbidden, closed, no
    // network), which the user sees the same way.
    private fun complete(token: String): Answer {
        val connection = URL(BuildConfig.BASE_URL.trimEnd('/') + PATH).openConnection() as HttpURLConnection
        return try {
            connection.requestMethod = "POST"
            connection.connectTimeout = TIMEOUT_MS
            connection.readTimeout = TIMEOUT_MS
            connection.doOutput = true
            connection.setRequestProperty("Content-Type", "application/json")
            connection.setRequestProperty("Accept", "application/json")
            connection.outputStream.use { it.write(JSONObject().put("token", token).toString().toByteArray()) }

            if (connection.responseCode != HttpURLConnection.HTTP_OK) return Answer.Failed
            val body = JSONObject(connection.inputStream.bufferedReader().use { it.readText() })
            when (body.optString("status")) {
                "done" -> Answer.Done
                "already_done" -> Answer.AlreadyDone(if (body.isNull("by")) null else body.getString("by"))
                else -> Answer.Failed
            }
        } catch (_: IOException) {
            Answer.Failed
        } catch (_: JSONException) {
            Answer.Failed
        } finally {
            connection.disconnect()
        }
    }

    companion object {
        const val TOKEN_EXTRA = "token"
        const val THREAD_EXTRA = "thread"
        const val TITLE_EXTRA = "title"

        private const val PATH = "/api/v1/push_completions"
        // Within the time Android gives a receiver (goAsync), with the tunnel's latency.
        private const val TIMEOUT_MS = 4_000
    }
}
