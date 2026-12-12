package app.easyhome.android.bridge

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

    override fun onReceive(message: Message) {
        when (message.event) {
            "opened" -> watchBack()
            "closed" -> forgetBack()
        }
    }

    private fun watchBack() {
        forgetBack()
        val fragment = delegate.destination.fragment
        val activity = fragment.activity ?: return
        val callback = object : OnBackPressedCallback(true) {
            override fun handleOnBackPressed() {
                forgetBack()
                // The page is gone meanwhile (nothing to answer): the gesture does what it always does.
                if (!replyTo("opened")) activity.onBackPressedDispatcher.onBackPressed()
            }
        }
        runCatching { activity.onBackPressedDispatcher.addCallback(fragment.viewLifecycleOwner, callback) }
            .onSuccess { back = callback }
    }

    private fun forgetBack() {
        back?.remove()
        back = null
    }
}
