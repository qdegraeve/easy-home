package app.easyhome.android.bridge

import android.app.Activity
import android.graphics.Bitmap
import android.graphics.Color
import android.graphics.Rect
import android.os.Handler
import android.os.Looper
import android.view.PixelCopy
import android.view.View
import android.view.ViewGroup
import android.view.ViewGroup.LayoutParams.MATCH_PARENT
import android.widget.FrameLayout
import android.widget.ImageView
import androidx.interpolator.view.animation.FastOutSlowInInterpolator
import app.easyhome.android.R
import dev.hotwire.core.bridge.BridgeComponent
import dev.hotwire.core.bridge.BridgeDelegate
import dev.hotwire.core.bridge.Message
import dev.hotwire.navigation.destinations.HotwireDestination
import org.json.JSONObject

// "poster" bridge component (app/javascript/controllers/bridge/poster_controller.js): the poster tapped on the wall
// unfolds over the whole screen, taking its ink, then fades once its page is there; the way back to the wall keeps a
// picture of the page over the screen, which folds back into its poster, taking its ink, once the wall is there. The
// sheet belongs to the window, above the screens: one page leaves while the other arrives.
class PosterComponent(
    name: String,
    private val delegate: BridgeDelegate<HotwireDestination>
) : BridgeComponent<HotwireDestination>(name, delegate) {
    override fun onReceive(message: Message) {
        val activity = delegate.destination.fragment.activity ?: return
        val root = activity.findViewById<ViewGroup>(R.id.root) ?: return
        when (message.event) {
            // Nothing grows rather than a crash, should the page send something else one day.
            "open" -> runCatching { grow(activity, root, JSONObject(message.jsonData)) }
            "close" -> runCatching { cover(activity, root, JSONObject(message.jsonData)) }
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
        // The page takes the ink of its poster as it folds.
        (sheet as? ViewGroup)?.getChildAt(1)?.animate()?.alpha(1f)?.setDuration(GROW_MS)
    }

    // The picture of the section stays over the screen, the wall arrives under it. Without a picture (it failed), its
    // ink instead.
    private fun cover(activity: Activity, root: ViewGroup, page: JSONObject) {
        val (width, height) = size(root)
        if (width <= 0 || height <= 0 || sheet(root) != null) return

        closing = page.getString("section")
        val sheet = layeredSheet(root, page.getString("color"))
        root.addView(sheet, ViewGroup.LayoutParams(MATCH_PARENT, MATCH_PARENT))
        sheet.postDelayed({ if (sheet.parent != null && sheet.scaleX == 1f) fade(sheet) }, TIMEOUT_MS)
        picture(activity, root, sheet, Rect(0, 0, width.toInt(), height.toInt())) {}
    }

    // The poster itself unfolds over the screen, taking its ink on the way. It starts once its picture is taken (a
    // frame or two), so that nothing covers it before it moves.
    private fun grow(activity: Activity, root: ViewGroup, poster: JSONObject) {
        val (width, height) = size(root)
        if (width <= 0 || height <= 0 || sheet(root) != null) return

        // The page measures in CSS pixels, the density-independent ones of Android.
        val density = root.resources.displayMetrics.density
        fun pixels(key: String) = poster.getDouble(key).toFloat() * density

        // Only what is in sight of the poster (cut by the bottom of the screen): its picture is never stretched.
        val place = Rect(
            pixels("left").toInt(),
            pixels("top").toInt(),
            (pixels("left") + pixels("width")).toInt(),
            (pixels("top") + pixels("height")).toInt()
        )
        if (!place.intersect(0, 0, width.toInt(), height.toInt())) return

        val sheet = layeredSheet(root, poster.getString("color")).apply {
            translationX = place.left.toFloat()
            translationY = place.top.toFloat()
            scaleX = place.width() / width
            scaleY = place.height() / height
        }
        root.addView(sheet, ViewGroup.LayoutParams(MATCH_PARENT, MATCH_PARENT))
        // The page never came (no network): what the app shows instead.
        sheet.postDelayed({ if (sheet.parent != null) fade(sheet) }, TIMEOUT_MS)
        picture(activity, root, sheet, place) {
            sheet.animate()
                .translationX(0f).translationY(0f).scaleX(1f).scaleY(1f)
                .setDuration(GROW_MS)
                .setInterpolator(FastOutSlowInInterpolator())
            sheet.getChildAt(1).animate().alpha(1f).setDuration(INK_MS)
        }
    }

    // A picture of what the screen shows, under the ink (transparent until it is wanted).
    private fun layeredSheet(root: ViewGroup, color: String) = FrameLayout(root.context).apply {
        tag = TAG
        isClickable = true // a second tap goes nowhere
        pivotX = 0f
        pivotY = 0f
        addView(ImageView(root.context).apply { scaleType = ImageView.ScaleType.FIT_XY }, MATCH_PARENT, MATCH_PARENT)
        val ink = View(root.context).apply {
            setBackgroundColor(Color.parseColor(color))
            alpha = 0f
        }
        addView(ink, MATCH_PARENT, MATCH_PARENT)
    }

    // place: in the screen inside the system bars, which it must not go beyond. Without a picture (it failed), the ink
    // instead; then, whatever came, done.
    private fun picture(activity: Activity, root: ViewGroup, sheet: FrameLayout, place: Rect, done: () -> Unit) {
        val image = sheet.getChildAt(0) as ImageView
        val ink = sheet.getChildAt(1)
        val location = IntArray(2).also { root.getLocationInWindow(it) }
        val source = Rect(place).apply { offset(location[0] + root.paddingLeft, location[1] + root.paddingTop) }
        if (source.isEmpty) {
            ink.alpha = 1f
            return done()
        }

        runCatching {
            val bitmap = Bitmap.createBitmap(source.width(), source.height(), Bitmap.Config.ARGB_8888)
            PixelCopy.request(activity.window, source, bitmap, { result ->
                if (result == PixelCopy.SUCCESS) image.setImageBitmap(bitmap) else ink.alpha = 1f
                done()
            }, Handler(Looper.getMainLooper()))
        }.onFailure {
            ink.alpha = 1f
            done()
        }
    }

    private fun size(root: ViewGroup) = Pair(
        (root.width - root.paddingLeft - root.paddingRight).toFloat(),
        (root.height - root.paddingTop - root.paddingBottom).toFloat()
    )

    // Once it has finished moving (or has gone: its timeout).
    private fun whenGrown(sheet: View, action: () -> Unit) {
        val still = sheet.scaleX == 1f && sheet.scaleY == 1f && sheet.alpha == 1f
        if (still || sheet.parent == null) action() else sheet.postDelayed({ whenGrown(sheet, action) }, CHECK_MS)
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
        const val INK_MS = 250L
        const val CHECK_MS = 50L
        const val TIMEOUT_MS = 2000L
    }
}
