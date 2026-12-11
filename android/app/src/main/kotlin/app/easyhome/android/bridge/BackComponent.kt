package app.easyhome.android.bridge

import app.easyhome.android.BuildConfig
import dev.hotwire.core.bridge.BridgeComponent
import dev.hotwire.core.bridge.BridgeDelegate
import dev.hotwire.core.bridge.Message
import dev.hotwire.navigation.destinations.HotwireDestination
import org.json.JSONObject

// "back" bridge component (app/javascript/controllers/bridge/back_controller.js): the way back in the banner of a page
// does what the back gesture of the phone does, closing a modal included. On the first screen, nothing to go back to:
// the page the link leads to.
class BackComponent(
    name: String,
    private val delegate: BridgeDelegate<HotwireDestination>
) : BridgeComponent<HotwireDestination>(name, delegate) {
    override fun onReceive(message: Message) {
        if (message.event != "back") return

        val navigator = delegate.destination.navigator
        if (navigator.isAtStartDestination()) {
            // One of the app's own pages, never another site.
            val path = JSONObject(message.jsonData).optString("path")
            if (path.startsWith("/") && !path.startsWith("//")) {
                navigator.route(BuildConfig.BASE_URL.trimEnd('/') + path)
            }
        } else {
            navigator.pop()
        }
    }
}
