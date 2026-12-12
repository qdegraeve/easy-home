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
// grows over the whole screen, in its ink, then fades once its page is there; the way back to the wall covers the
// screen in the ink of the section, which folds back into its poster once the wall is there. The sheet belongs to the
// window, above the screens: one page leaves while the other arrives.
class PosterComponent(
    name: String,
    private val delegate: BridgeDelegate<HotwireDestination>
) : BridgeComponent<HotwireDestination>(name, delegate) {
    override fun onReceive(message: Message) {
        val root = delegate.destination.fragment.activity?.findViewById<ViewGroup>(R.id.root) ?: return
        when (message.event) {
            // Nothing grows rather than a crash, should the page send something else one day.
            "open" -> runCatching { grow(root, JSONObject(message.jsonData)) }
            "close" -> runCatching { cover(root, JSONObject(message.jsonData)) }
            "shown" -> sheet(root)?.let { sheet ->
                whenGrown(sheet) { runCatching { shown(root, sheet, message.jsonData) }.onFailure { fade(sheet) } }
            }
        }
    }

    private fun shown(root: ViewGroup, sheet: View, data: String) {
        val section = closing
        closing = null
        if (sheet.parent == null) return

        val poster = section?.let { JSONObject(data).optJSONObject("posters")?.optJSONObject(it) }
        if (poster == null) return fade(sheet)

        val (width, height) = size(root)
        val density = root.resources.displayMetrics.density
        fun pixels(key: String) = poster.getDouble(key).toFloat() * density
        // A poster out of sight (the wall scrolled lower): nowhere to fold into.
        if (pixels("top") >= height || pixels("top") + pixels("height") <= 0) return fade(sheet)

        sheet.animate()
            .translationX(pixels("left")).translationY(pixels("top"))
            .scaleX(pixels("width") / width).scaleY(pixels("height") / height)
            .setDuration(GROW_MS)
            .setInterpolator(FastOutSlowInInterpolator())
            .withEndAction { fade(sheet) }
    }

    // The section leaves under its ink, the wall arrives under it.
    private fun cover(root: ViewGroup, page: JSONObject) {
        if (sheet(root) != null) return

        closing = page.getString("section")
        val sheet = sheetView(root, page.getString("color")).apply { alpha = 0f }
        root.addView(sheet, ViewGroup.LayoutParams(MATCH_PARENT, MATCH_PARENT))
        sheet.animate().alpha(1f).setDuration(FADE_MS)
        sheet.postDelayed({
            if (sheet.parent != null && sheet.alpha == 1f && sheet.scaleX == 1f) fade(sheet)
        }, TIMEOUT_MS)
    }

    private fun grow(root: ViewGroup, poster: JSONObject) {
        val (width, height) = size(root)
        if (width <= 0 || height <= 0 || sheet(root) != null) return

        // The page measures in CSS pixels, the density-independent ones of Android.
        val density = root.resources.displayMetrics.density
        fun pixels(key: String) = poster.getDouble(key).toFloat() * density

        val sheet = sheetView(root, poster.getString("color")).apply {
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
        sheet.postDelayed({ if (sheet.parent != null) fade(sheet) }, TIMEOUT_MS)
    }

    private fun sheetView(root: ViewGroup, color: String) = View(root.context).apply {
        tag = TAG
        isClickable = true // a second tap goes nowhere
        setBackgroundColor(Color.parseColor(color))
        pivotX = 0f
        pivotY = 0f
    }

    private fun size(root: ViewGroup) = Pair(
        (root.width - root.paddingLeft - root.paddingRight).toFloat(),
        (root.height - root.paddingTop - root.paddingBottom).toFloat()
    )

    private fun whenGrown(sheet: View, action: () -> Unit) {
        val still = sheet.scaleX == 1f && sheet.scaleY == 1f && sheet.alpha == 1f
        if (still) action() else sheet.postDelayed(action, GROW_MS)
    }

    private fun fade(sheet: View) {
        closing = null
        sheet.isClickable = false
        sheet.animate().alpha(0f).setDuration(FADE_MS)
            .withEndAction { (sheet.parent as? ViewGroup)?.removeView(sheet) }
    }

    private fun sheet(root: ViewGroup): View? = root.findViewWithTag(TAG)

    private companion object {
        // The section folding back into its poster: the wall that tells where its posters are is another screen.
        var closing: String? = null
        const val TAG = "poster"
        const val GROW_MS = 350L
        const val FADE_MS = 200L
        const val TIMEOUT_MS = 2000L
    }
}
