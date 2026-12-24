package app.sunmoment

import android.view.ViewGroup
import android.widget.FrameLayout
import app.cash.paparazzi.DeviceConfig
import app.cash.paparazzi.Paparazzi
import com.android.ide.common.rendering.api.SessionParams
import com.android.resources.NightMode
import org.junit.Rule
import org.junit.Test

class WidgetRenderTest {
    @get:Rule
    val paparazzi = Paparazzi(
        deviceConfig = DeviceConfig.PIXEL_5,
        theme = "android:Theme.Material.Light.NoActionBar",
        renderingMode = SessionParams.RenderingMode.SHRINK,
        showSystemUi = false,
    )

    /** As Android 12+ picks (RemoteViews.findBestFitLayout): the closest size that fits. */
    private fun pick(w: Float, h: Float): SunMomentWidgetViews.SizeBucket =
        SunMomentWidgetViews.bestFit(SunMomentWidgetViews.sizeBuckets(), w, h)

    private fun content(s: Sample, theme: String?) = WidgetContent(
        label = s.label,
        head = s.head,
        headIsTitle = s.label.isEmpty(),
        note = s.note,
        runs = s.runs,
        updated = s.updated,
        message = s.stale,
        icon = s.icon,
        theme = theme,
        extra = s.extra,
        action = s.action?.let { WidgetAction(it, "2026-11-02", s.actionId, s.actionShort) },
        runIds = s.runIds,
    )

    @Test
    fun board() {
        val themes = (System.getenv("WIDGET_THEMES") ?: "auto").split(",")
        // WIDGET_SCALES=1.0,1.3,2.0 also renders larger letters (X11).
        val scales = (System.getenv("WIDGET_SCALES") ?: "1.0,1.3").split(",").map { it.toFloat() }
        for (theme in themes) for (dark in listOf(false, true)) for (scale in scales) {
            paparazzi.unsafeUpdateConfig(
                deviceConfig = DeviceConfig.PIXEL_5.copy(
                    screenWidth = 1400, screenHeight = 2400,
                    nightMode = if (dark) NightMode.NIGHT else NightMode.NOTNIGHT,
                    fontScale = scale,
                ),
            )
            val t = if (theme == "auto") null else theme
            val only = System.getenv("WIDGET_SAMPLES")?.split(",")
            for (s in samples.filter { only == null || it.id in only }) for ((name, wh) in sizes) {
                val ctx = paparazzi.context
                val d = ctx.resources.displayMetrics.density
                val frame = FrameLayout(ctx)
                frame.setBackgroundColor(if (dark) 0xFF101418.toInt() else 0xFF6B7F99.toInt())
                frame.setPadding((8 * d).toInt(), (8 * d).toInt(), (8 * d).toInt(), (8 * d).toInt())
                val host = FrameLayout(ctx)
                frame.addView(host, FrameLayout.LayoutParams((wh.first * d).toInt(), (wh.second * d).toInt()))
                // As Android 12+: the layout and the width of the size picked.
                val bucket = pick(wh.first.toFloat(), wh.second.toFloat())
                val v = SunMomentWidgetViews.views(
                    ctx, content(s, t), bucket.layout, bucket.narrow, bucket.width,
                ).apply(ctx, host)
                host.addView(v, FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT))
                frame.layoutParams = ViewGroup.LayoutParams(
                    ((wh.first + 16) * d).toInt(), ((wh.second + 16) * d).toInt())
                paparazzi.snapshot(frame, "${s.id}_${name}_${if (dark) "dark" else "light"}_${scale}" + (t?.let { "_$it" } ?: ""))
            }
        }
    }
}
