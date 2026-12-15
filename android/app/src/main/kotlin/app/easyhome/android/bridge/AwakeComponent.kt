package app.easyhome.android.bridge

import android.view.WindowManager
import dev.hotwire.core.bridge.BridgeComponent
import dev.hotwire.core.bridge.BridgeDelegate
import dev.hotwire.core.bridge.Message
import dev.hotwire.navigation.destinations.HotwireDestination

// "awake" bridge component (app/javascript/controllers/bridge/awake_controller.js): keeps the screen on while
// the page asking for it is open (the cooking mode), for a web view that has no Screen Wake Lock API. The page says
// "keepOn" when it opens and "release" when it is left; the screen is left to turn off while the page is not the one
// shown (another screen on top of it, the app in the background).
class AwakeComponent(
    name: String,
    private val delegate: BridgeDelegate<HotwireDestination>
) : BridgeComponent<HotwireDestination>(name, delegate) {
    private var keeping = false

    override fun onReceive(message: Message) {
        when (message.event) {
            "keepOn" -> {
                keeping = true
                apply(true)
                replyTo("keepOn")
            }
            "release" -> {
                keeping = false
                apply(false)
            }
        }
    }

    override fun onStart() {
        if (keeping) apply(true)
    }

    override fun onStop() {
        apply(false)
    }

    private fun apply(on: Boolean) {
        val window = delegate.destination.fragment.activity?.window ?: return
        if (on) {
            window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        } else {
            window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        }
    }
}
