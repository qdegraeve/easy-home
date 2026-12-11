package app.easyhome.android.bridge

import android.graphics.Color
import android.view.View
import android.view.ViewGroup
import android.view.ViewGroup.LayoutParams.MATCH_PARENT
import androidx.interpolator.view.animation.FastOutSlowInInterpolator
import app.easyhome.android.R
import dev.hotwire.core.bridge.BridgeComponent
import dev.hotwire.core.bridge.BridgeDelegate
import dev.hotwire.core.bridge.Message
import dev.hotwire.navigation.destinations.HotwireDestination
import org.json.JSONObject

// "poster" bridge component (app/javascript/controllers/bridge/poster_controller.js): the poster tapped on the wall
// grows over the whole screen, in its ink, then fades once its page is there. The sheet belongs to the window, above
// the screens: the wall leaves while its page arrives.
class PosterComponent(
    name: String,
    private val delegate: BridgeDelegate<HotwireDestination>
) : BridgeComponent<HotwireDestination>(name, delegate) {
    override fun onReceive(message: Message) {
        val root = delegate.destination.fragment.activity?.findViewById<ViewGroup>(R.id.root) ?: return
        when (message.event) {
            // Nothing grows rather than a crash, should the page send something else one day.
            "open" -> runCatching { grow(root, JSONObject(message.jsonData)) }
            "shown" -> sheet(root)?.let { whenGrown(it) { fade(it) } }
        }
    }

    private fun grow(root: ViewGroup, poster: JSONObject) {
        val width = root.width - root.paddingLeft - root.paddingRight
        val height = root.height - root.paddingTop - root.paddingBottom
        if (width <= 0 || height <= 0 || sheet(root) != null) return

        // The page measures in CSS pixels, the density-independent ones of Android.
        val density = root.resources.displayMetrics.density
        fun pixels(key: String) = poster.getDouble(key).toFloat() * density

        val sheet = View(root.context).apply {
            tag = TAG
            isClickable = true // a second tap goes nowhere
            setBackgroundColor(Color.parseColor(poster.getString("color")))
            pivotX = 0f
            pivotY = 0f
            translationX = pixels("left")
            translationY = pixels("top")
            scaleX = pixels("width") / width
            scaleY = pixels("height") / height
        }
        root.addView(sheet, ViewGroup.LayoutParams(MATCH_PARENT, MATCH_PARENT))
        sheet.animate()
            .translationX(0f).translationY(0f).scaleX(1f).scaleY(1f)
            .setDuration(GROW_MS)
            .setInterpolator(FastOutSlowInInterpolator())
        // The page never came (no network): what the app shows instead.
        sheet.postDelayed({ fade(sheet) }, TIMEOUT_MS)
    }

    private fun whenGrown(sheet: View, action: () -> Unit) {
        if (sheet.scaleX == 1f && sheet.scaleY == 1f) action() else sheet.postDelayed(action, GROW_MS)
    }

    private fun fade(sheet: View) {
        sheet.isClickable = false
        sheet.animate().alpha(0f).setDuration(FADE_MS)
            .withEndAction { (sheet.parent as? ViewGroup)?.removeView(sheet) }
    }

    private fun sheet(root: ViewGroup): View? = root.findViewWithTag(TAG)

    private companion object {
        const val TAG = "poster"
        const val GROW_MS = 350L
        const val FADE_MS = 200L
        const val TIMEOUT_MS = 2000L
    }
}
