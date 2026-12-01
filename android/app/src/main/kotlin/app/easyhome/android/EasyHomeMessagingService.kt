package app.easyhome.android

import com.google.firebase.messaging.FirebaseMessagingService
import com.google.firebase.messaging.RemoteMessage

// Receives the push notifications from Firebase (ADR 0012). Rails sends data only messages (ADR 0021): this is
// called for each of them, the app being on screen or not, and builds the notification itself.
class EasyHomeMessagingService : FirebaseMessagingService() {
    override fun onMessageReceived(message: RemoteMessage) {
        if (message.data.containsKey("kind")) return PushNotifications.receive(this, message.data)

        // Former format, from a server not yet updated.
        val notification = message.notification ?: return
        PushNotifications.show(this, notification.title, notification.body, message.data[PushNotifications.PATH_EXTRA])
    }

    // A renewed token: nothing to do here (no session in a service). The next page of the app sends it to Rails
    // (PushComponent, push_controller.js), as the session does not know it.
    override fun onNewToken(token: String) = Unit
}
