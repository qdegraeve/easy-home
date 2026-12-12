package app.easyhome.android

import android.Manifest
import android.content.Intent
import android.graphics.Color
import android.os.Build
import android.os.Bundle
import android.view.View
import androidx.activity.SystemBarStyle
import androidx.activity.enableEdgeToEdge
import androidx.activity.result.contract.ActivityResultContracts.RequestPermission
import androidx.core.view.ViewCompat
import androidx.core.view.WindowInsetsCompat
import androidx.core.view.updatePadding
import dev.hotwire.navigation.activities.HotwireActivity
import dev.hotwire.navigation.navigator.Navigator
import dev.hotwire.navigation.navigator.NavigatorConfiguration

// The pages on the whole screen, in one stack that starts at the wall: the wall and the banners lead everywhere.
class MainActivity : HotwireActivity() {
    // Notification permission (Android 13+), asked by the "push" bridge component when the user turns notifications
    // on. Registered with the activity, as Android requires; the answer goes to the component that asked.
    private var onNotificationPermission: ((Boolean) -> Unit)? = null
    private val notificationPermission = registerForActivityResult(RequestPermission()) { granted ->
        onNotificationPermission?.invoke(granted)
        onNotificationPermission = null
    }

    // The page of a tapped notification, opened once the stack is ready (cold start).
    private var pendingNotificationPath: String? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        // Light icons on the system bars, navy by day and by night.
        enableEdgeToEdge(
            statusBarStyle = SystemBarStyle.dark(Color.TRANSPARENT),
            navigationBarStyle = SystemBarStyle.dark(Color.TRANSPARENT)
        )
        super.onCreate(savedInstanceState)
        setContentView(R.layout.activity_main)
        applyInsets(findViewById(R.id.root))
        if (savedInstanceState == null) pendingNotificationPath = PushNotifications.pathOf(intent)
    }

    override fun navigatorConfigurations() = listOf(
        NavigatorConfiguration(name = "main", startLocation = url("/"), navigatorHostId = R.id.navigator_host)
    )

    // Opened from a notification: its page, above the wall, which loads first anyway.
    override fun onNavigatorReady(navigator: Navigator) {
        pendingNotificationPath?.takeIf { it != "/" }?.let { path ->
            findViewById<View>(R.id.root).post { navigator.route(url(path)) }
        }
        pendingNotificationPath = null
    }

    // A notification tapped while the app runs (single instance): back to the wall, then its page.
    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        val path = PushNotifications.pathOf(intent) ?: return
        val navigator = delegate.currentNavigator
        if (navigator == null) {
            pendingNotificationPath = path // not ready yet: onNavigatorReady opens it
            return
        }
        navigator.clearAll {
            if (path == "/") {
                navigator.currentDestination?.refresh(displayProgress = false)
            } else {
                navigator.route(url(path))
            }
        }
    }

    fun requestNotificationPermission(callback: (Boolean) -> Unit) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) return callback(PushNotifications.permitted(this))

        onNotificationPermission = callback
        notificationPermission.launch(Manifest.permission.POST_NOTIFICATIONS)
    }

    private fun url(path: String) = BuildConfig.BASE_URL.trimEnd('/') + path

    // The pages keep clear of the system bars, of the camera and of the keyboard.
    private fun applyInsets(root: View) {
        ViewCompat.setOnApplyWindowInsetsListener(root) { view, insets ->
            val types = WindowInsetsCompat.Type.systemBars() or
                WindowInsetsCompat.Type.displayCutout() or
                WindowInsetsCompat.Type.ime()
            val space = insets.getInsets(types)
            view.updatePadding(left = space.left, top = space.top, right = space.right, bottom = space.bottom)
            WindowInsetsCompat.CONSUMED
        }
    }
}