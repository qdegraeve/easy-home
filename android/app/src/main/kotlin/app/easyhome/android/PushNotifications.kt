package app.easyhome.android

import android.Manifest
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.ContextCompat
import com.google.firebase.FirebaseApp

// Push notifications (ADR 0012, 0021): what the app knows about them. Rails decides what to send and when; the app
// registers the phone (PushComponent), builds the notifications from the data Rails sends, opens the page they point
// to and sends the "Fait" of a reminder (CompletionReceiver).
object PushNotifications {
    const val CHANNEL_ID = "reminders" // also the default channel of Firebase (AndroidManifest.xml)
    const val PATH_EXTRA = "path" // data of the notification: the page to open (data.path on the Rails side)

    // A notification with a thread (a task's reminder) is found again by its tag: replaced by a follow-up, by the
    // answer to "Fait", removed by a dismiss. Its id is then always the same.
    private const val THREAD_ID = 1
    private const val ALREADY_DONE_TIMEOUT_MS = 8_000L

    // Firebase is configured only when app/google-services.json was there at build time.
    fun available(context: Context) = FirebaseApp.getApps(context).isNotEmpty()

    // Android 13+ asks for a permission; before, notifications are allowed unless turned off in the settings.
    fun permitted(context: Context) = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
        ContextCompat.checkSelfPermission(context, Manifest.permission.POST_NOTIFICATIONS) ==
            PackageManager.PERMISSION_GRANTED
    } else {
        NotificationManagerCompat.from(context).areNotificationsEnabled()
    }

    // The channel the user sees in the settings of the app ("Rappels"), created at every start (no-op when known).
    fun createChannel(context: Context) {
        val channel = NotificationChannel(
            CHANNEL_ID,
            context.getString(R.string.notification_channel_reminders),
            NotificationManager.IMPORTANCE_HIGH
        ).apply { description = context.getString(R.string.notification_channel_reminders_description) }
        context.getSystemService(NotificationManager::class.java).createNotificationChannel(channel)
    }

    // A data only message from Rails (ADR 0021), the app being open or not.
    fun receive(context: Context, data: Map<String, String>) {
        val thread = data["thread"]
        when (data["kind"]) {
            "reminder" -> showReminder(context, data["title"], data["body"], data[PATH_EXTRA], thread, data["token"])
            "digest", "test" -> notify(context, thread, builder(context, data["title"], data["body"], data[PATH_EXTRA]))
            "dismiss" -> thread?.let { cancel(context, it) }
        }
    }

    // A message in the former format (a server not yet updated), shown when the app is on screen; in the
    // background, Firebase shows it itself.
    fun show(context: Context, title: String?, body: String?, path: String?) =
        notify(context, null, builder(context, title, body, path))

    // A task's reminder: "Fait" without opening the app; a tap elsewhere opens the task.
    private fun showReminder(
        context: Context,
        title: String?,
        body: String?,
        path: String?,
        thread: String?,
        token: String?
    ) {
        val builder = builder(context, title, body, path)
        if (thread != null && token != null) {
            val intent = Intent(context, CompletionReceiver::class.java)
                .putExtra(CompletionReceiver.TOKEN_EXTRA, token)
                .putExtra(CompletionReceiver.THREAD_EXTRA, thread)
                .putExtra(CompletionReceiver.TITLE_EXTRA, title)
                .putExtra(PATH_EXTRA, path)
            val done = PendingIntent.getBroadcast(
                context,
                thread.hashCode(),
                intent,
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
            )
            builder.addAction(0, context.getString(R.string.notification_done), done)
        }
        notify(context, thread, builder)
    }

    // "Fait" pressed: the same notification, without the button (no second press) while Rails answers.
    fun showSending(context: Context, thread: String, title: String?, path: String?) {
        val builder = builder(context, title, context.getString(R.string.notification_sending), path)
            .setProgress(0, 0, true)
            .setOnlyAlertOnce(true)
        notify(context, thread, builder.setSilent(true))
    }

    // Done by someone else in between: said, then gone by itself.
    fun showAlreadyDone(context: Context, thread: String, title: String?, by: String?, path: String?) {
        val text = by?.let { context.getString(R.string.notification_already_done_by, it) }
            ?: context.getString(R.string.notification_already_done)
        val builder = builder(context, text, title, path)
            .setSilent(true)
            .setTimeoutAfter(ALREADY_DONE_TIMEOUT_MS)
        notify(context, thread, builder)
    }

    // No network, right withdrawn, link too old, nothing to do any more: the task opens to see why.
    fun showFailure(context: Context, thread: String, title: String?, path: String?) {
        val builder = builder(context, context.getString(R.string.notification_failed), title, path).setSilent(true)
        notify(context, thread, builder)
    }

    fun cancel(context: Context, thread: String) = NotificationManagerCompat.from(context).cancel(thread, THREAD_ID)

    // The page a notification points to, when it is one of the app's own paths (never another site).
    fun pathOf(intent: Intent?): String? =
        intent?.getStringExtra(PATH_EXTRA)?.takeIf { it.startsWith("/") && !it.startsWith("//") }

    private fun builder(context: Context, title: String?, body: String?, path: String?): NotificationCompat.Builder {
        val intent = Intent(context, MainActivity::class.java).putExtra(PATH_EXTRA, path)
        val pendingIntent = PendingIntent.getActivity(
            context,
            System.currentTimeMillis().toInt(),
            intent,
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
        )
        return NotificationCompat.Builder(context, CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_notification)
            .setColor(ContextCompat.getColor(context, R.color.brand))
            .setContentTitle(title)
            .setContentText(body)
            .setStyle(NotificationCompat.BigTextStyle().bigText(body))
            .setCategory(Notification.CATEGORY_REMINDER)
            .setAutoCancel(true)
            .setContentIntent(pendingIntent)
    }

    private fun notify(context: Context, thread: String?, builder: NotificationCompat.Builder) {
        if (!permitted(context)) return

        try {
            val id = if (thread == null) System.currentTimeMillis().toInt() else THREAD_ID
            NotificationManagerCompat.from(context).notify(thread, id, builder.build())
        } catch (_: SecurityException) {
            // Permission withdrawn in between: nothing to show.
        }
    }
}
