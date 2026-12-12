package app.easyhome.android.bridge

import android.os.Handler
import android.os.Looper
import androidx.activity.ComponentActivity
import androidx.activity.OnBackPressedCallback
import dev.hotwire.core.bridge.BridgeComponent
import dev.hotwire.core.bridge.BridgeDelegate
import dev.hotwire.core.bridge.Message
import dev.hotwire.navigation.destinations.HotwireDestination

// "sheet" bridge component (app/javascript/controllers/bridge/sheet_controller.js): while the dialog of a page is
// open (a day of the agenda), the back gesture of the phone closes it, rather than leaving the screen under it.
class SheetComponent(
    name: String,
    private val delegate: BridgeDelegate<HotwireDestination>
) : BridgeComponent<HotwireDestination>(name, delegate) {
    private var back: OnBackPressedCallback? = null
    private val handler = Handler(Looper.getMainLooper())

    override fun onReceive(message: Message) {
        when (message.event) {
            "opened" -> watchBack()
            "closed" -> forgetBack()
        }
    }

    // A gesture while the sheet goes down does nothing more. The sheet never said it closed (its page was reloaded
    // meanwhile): the gesture does what it always does.
    private fun watchBack() {
        forgetBack()
        val fragment = delegate.destination.fragment
        val activity = fragment.activity ?: return
        val callback = object : OnBackPressedCallback(true) {
            private var closing = false

            override fun handleOnBackPressed() {
                if (closing) return

                closing = true
                if (replyTo("opened")) {
                    handler.postDelayed({ goBack(activity) }, CLOSED_TIMEOUT_MS)
                } else {
                    goBack(activity)
                }
            }
        }
        runCatching { activity.onBackPressedDispatcher.addCallback(fragment.viewLifecycleOwner, callback) }
            .onSuccess { back = callback }
    }

    private fun goBack(activity: ComponentActivity) {
        if (back == null) return

        forgetBack()
        activity.onBackPressedDispatcher.onBackPressed()
    }

    private fun forgetBack() {
        handler.removeCallbacksAndMessages(null)
        back?.remove()
        back = null
    }

    private companion object {
        const val CLOSED_TIMEOUT_MS = 600L
    }
}