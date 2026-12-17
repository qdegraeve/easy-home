package app.easyhome.android.bridge

import android.content.Intent
import dev.hotwire.core.bridge.BridgeComponent
import dev.hotwire.core.bridge.BridgeDelegate
import dev.hotwire.core.bridge.Message
import dev.hotwire.navigation.destinations.HotwireDestination
import org.json.JSONObject

// "share" bridge component (app/javascript/controllers/bridge/share_controller.js): opens the share menu of Android
// with the text of a recipe, for a web view that has no Web Share API. Only when the person taps "Partager".
class ShareComponent(
    name: String,
    private val delegate: BridgeDelegate<HotwireDestination>
) : BridgeComponent<HotwireDestination>(name, delegate) {
    override fun onReceive(message: Message) {
        if (message.event != "share") return

        val activity = delegate.destination.fragment.activity ?: return
        val data = JSONObject(message.jsonData)
        val send = Intent(Intent.ACTION_SEND).apply {
            type = "text/plain"
            putExtra(Intent.EXTRA_SUBJECT, data.optString("title"))
            putExtra(Intent.EXTRA_TEXT, data.optString("text"))
        }
        activity.startActivity(Intent.createChooser(send, null))
    }
}
