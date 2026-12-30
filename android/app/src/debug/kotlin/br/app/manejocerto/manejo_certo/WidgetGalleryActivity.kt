package br.app.manejocerto.manejo_certo

import android.annotation.SuppressLint
import android.app.Activity
import android.graphics.Bitmap
import android.graphics.BitmapShader
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Shader
import android.os.Bundle
import android.util.TypedValue
import android.view.View
import android.view.ViewGroup
import android.widget.FrameLayout
import android.widget.RemoteViews

/**
 * So existe no build de debug: mostra um widget no tamanho pedido, montado pelo mesmo
 * caminho usado pelo launcher (`RemoteViews.apply`), para conferir recortes e textos.
 *
 * adb shell am start -n br.app.manejocerto.manejo_certo/.WidgetGalleryActivity \
 *   --es items "carousel:340x192:0,compact:160x160" --es data <json> --es market <json>
 *
 * Com `--es export nome` grava o primeiro item em `files/nome.webp`, com os cantos
 * transparentes: e assim que nascem as imagens `widget_preview_*` do seletor de widgets.
 */
class WidgetGalleryActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val board = FrameLayout(this).apply { setBackgroundColor(Color.parseColor("#3B5D50")) }
        setContentView(board)

        val prefs = getSharedPreferences("widget_gallery", MODE_PRIVATE)
        prefs.edit().clear().apply {
            for ((extra, key) in KEYS) {
                val file = java.io.File(filesDir, "gallery_$extra.json")
                val value = intent.getStringExtra(extra) ?: if (file.exists()) file.readText() else null
                value?.let { putString(key, it) }
            }
        }.commit()

        var top = dp(40f)
        var left = dp(8f)
        var rowHeight = 0
        for (item in intent.getStringExtra("items").orEmpty().split(",").filter { it.isNotBlank() }) {
            val parts = item.split(":")
            val (width, height) = parts[1].split("x").map { it.toFloat() }
            val views: RemoteViews = ManejoCertoWidgetRenderer.buildForGallery(
                context = this,
                kind = parts[0],
                widthDp = width,
                heightDp = height,
                page = parts.getOrNull(2)?.toInt() ?: 0,
                widgetData = prefs,
            )
            if (left > dp(8f) && left + dp(width) > resources.displayMetrics.widthPixels) {
                left = dp(8f)
                top += rowHeight + dp(10f)
                rowHeight = 0
            }
            val view = views.apply(applicationContext, board)
            board.addView(
                view,
                FrameLayout.LayoutParams(dp(width), dp(height)).apply {
                    leftMargin = left
                    topMargin = top
                },
            )
            left += dp(width) + dp(10f)
            rowHeight = maxOf(rowHeight, dp(height))
        }
        intent.getStringExtra("export")?.let { name -> board.post { export(board.getChildAt(0), name) } }
        board.layoutParams = board.layoutParams.apply { height = ViewGroup.LayoutParams.MATCH_PARENT }
    }

    @SuppressLint("NewApi")
    private fun export(view: View, name: String) {
        val content = Bitmap.createBitmap(view.width, view.height, Bitmap.Config.ARGB_8888)
        view.draw(Canvas(content))
        val rounded = Bitmap.createBitmap(view.width, view.height, Bitmap.Config.ARGB_8888)
        val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            shader = BitmapShader(content, Shader.TileMode.CLAMP, Shader.TileMode.CLAMP)
        }
        val radius = dp(26f).toFloat()
        Canvas(rounded).drawRoundRect(0f, 0f, view.width.toFloat(), view.height.toFloat(), radius, radius, paint)
        java.io.File(filesDir, "$name.webp").outputStream().use {
            rounded.compress(Bitmap.CompressFormat.WEBP_LOSSY, 90, it)
        }
    }

    private fun dp(value: Float): Int =
        TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, value, resources.displayMetrics).toInt()

    private companion object {
        val KEYS = mapOf(
            "data" to "mc_widget_snapshot_v1",
            "market" to "mc_widget_market_v1",
            "style" to "mc_widget_style_v1",
            "motion" to "mc_widget_motion_v1",
        )
    }
}
