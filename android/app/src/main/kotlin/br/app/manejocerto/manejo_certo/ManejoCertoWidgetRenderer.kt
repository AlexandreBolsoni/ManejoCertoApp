package br.app.manejocerto.manejo_certo

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.graphics.Color
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.PowerManager
import android.provider.Settings
import android.text.SpannableStringBuilder
import android.text.Spanned
import android.text.style.ForegroundColorSpan
import android.text.style.RelativeSizeSpan
import android.util.SizeF
import android.util.TypedValue
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetBackgroundIntent
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import org.json.JSONObject

/**
 * Renderizador dos sete widgets Android do Manejo Certo.
 *
 * - Fundo com o mesmo ceu do aplicativo: tres momentos por clima, alternados pelo
 *   proprio launcher (`ViewFlipper`), sem acordar o app.
 * - Cada tamanho informado pelo launcher recebe seu proprio arranjo, escondendo o que
 *   nao cabe em vez de cortar texto.
 * - No widget de tres abas (Clima | Horas | Mercado), a aba fica salva por `appWidgetId`.
 */
object ManejoCertoWidgetRenderer {
    private const val SNAPSHOT_KEY = "mc_widget_snapshot_v1"
    private const val MARKET_SNAPSHOT_KEY = "mc_widget_market_v1"
    private const val WIDGET_STYLE_KEY = "mc_widget_style_v1"
    private const val WIDGET_MOTION_KEY = "mc_widget_motion_v1"
    private const val CAROUSEL_PAGE_PREFIX = "mc_widget_carousel_page_"

    private const val STYLE_TRADITIONAL = "traditional"
    private const val STYLE_ATMOSPHERIC = "atmospheric"
    private const val STYLE_NEUTRAL = "neutral"

    private const val MOTION_SYSTEM = "system"
    private const val MOTION_ALWAYS = "always"
    private const val MOTION_OFF = "off"

    const val ACTION_CAROUSEL_PREV = "br.app.manejocerto.manejo_certo.ACTION_CAROUSEL_PREV"
    const val ACTION_CAROUSEL_NEXT = "br.app.manejocerto.manejo_certo.ACTION_CAROUSEL_NEXT"
    const val ACTION_CAROUSEL_SET_PAGE = "br.app.manejocerto.manejo_certo.ACTION_CAROUSEL_SET_PAGE"
    const val EXTRA_CAROUSEL_TARGET_PAGE = "mc_carousel_target_page"

    private const val CAROUSEL_PAGE_COUNT = 3
    private const val REFRESH_URI = "manejocerto://widget/refresh"
    private const val DEFAULT_HOME_URI = "manejocerto://widget/hoje"
    private const val DEFAULT_ALERTS_URI = "manejocerto://widget/alertas"
    private const val DEFAULT_MARKET_URI = "manejocerto://widget/mercado"

    private val CAROUSEL_TITLES = arrayOf("Clima", "Horas", "Mercado")

    private val DEFAULT_MARKET_LABELS = arrayOf("Dólar", "Café", "Soja", "Milho")

    private val COLOR_WHITE = Color.parseColor("#FFFFFF")
    private val COLOR_SOFT = Color.parseColor("#D9FFFFFF")
    private val COLOR_GOOD = Color.parseColor("#8FF0B2")
    private val COLOR_CAUTION = Color.parseColor("#FFE08A")
    private val COLOR_ALERT = Color.parseColor("#FFC2B8")
    private val COLOR_WARM = Color.parseColor("#FFCF8A")
    private val COLOR_COOL = Color.parseColor("#9FD6FF")

    private val VALUE_WITH_UNIT = Regex("""^([+\-−]?\d[\d.,]*)(\s*)([^\d.,\s].*)$""")
    private val PRICE_WITH_CURRENCY = Regex("""^(\D+?)\s*(\d.*)$""")

    private class StripIds(
        val labels: IntArray,
        val icons: IntArray,
        val temps: IntArray,
        val rains: IntArray = IntArray(0),
    )

    private class QuoteIds(val labels: IntArray, val prices: IntArray, val changes: IntArray)

    private val NO_FRAMES = IntArray(0)
    private val SKY_FRAMES = intArrayOf(R.id.widget_sky_0, R.id.widget_sky_1, R.id.widget_sky_2)
    private val CAROUSEL_PAGES = intArrayOf(R.id.page_weather, R.id.page_hourly, R.id.page_market)
    private val CAROUSEL_TABS = intArrayOf(R.id.carousel_tab_0, R.id.carousel_tab_1, R.id.carousel_tab_2)

    private val WEEKLY_CAROUSEL = StripIds(
        labels = intArrayOf(
            R.id.cw_0_label,
            R.id.cw_1_label,
            R.id.cw_2_label,
            R.id.cw_3_label,
            R.id.cw_4_label,
        ),
        icons = intArrayOf(
            R.id.cw_0_icon,
            R.id.cw_1_icon,
            R.id.cw_2_icon,
            R.id.cw_3_icon,
            R.id.cw_4_icon,
        ),
        temps = intArrayOf(
            R.id.cw_0_temp,
            R.id.cw_1_temp,
            R.id.cw_2_temp,
            R.id.cw_3_temp,
            R.id.cw_4_temp,
        ),
    )

    private val WEEKLY_LARGE = StripIds(
        labels = intArrayOf(
            R.id.w_day_0_label,
            R.id.w_day_1_label,
            R.id.w_day_2_label,
            R.id.w_day_3_label,
            R.id.w_day_4_label,
        ),
        icons = intArrayOf(
            R.id.w_day_0_icon,
            R.id.w_day_1_icon,
            R.id.w_day_2_icon,
            R.id.w_day_3_icon,
            R.id.w_day_4_icon,
        ),
        temps = intArrayOf(
            R.id.w_day_0_temp,
            R.id.w_day_1_temp,
            R.id.w_day_2_temp,
            R.id.w_day_3_temp,
            R.id.w_day_4_temp,
        ),
    )

    private val HOURLY = StripIds(
        labels = intArrayOf(
            R.id.h_0_label,
            R.id.h_1_label,
            R.id.h_2_label,
            R.id.h_3_label,
            R.id.h_4_label,
        ),
        icons = intArrayOf(
            R.id.h_0_icon,
            R.id.h_1_icon,
            R.id.h_2_icon,
            R.id.h_3_icon,
            R.id.h_4_icon,
        ),
        temps = intArrayOf(
            R.id.h_0_temp,
            R.id.h_1_temp,
            R.id.h_2_temp,
            R.id.h_3_temp,
            R.id.h_4_temp,
        ),
        rains = intArrayOf(
            R.id.h_0_rain,
            R.id.h_1_rain,
            R.id.h_2_rain,
            R.id.h_3_rain,
            R.id.h_4_rain,
        ),
    )

    private val HOURLY_CAROUSEL = StripIds(
        labels = intArrayOf(
            R.id.ch_0_label,
            R.id.ch_1_label,
            R.id.ch_2_label,
            R.id.ch_3_label,
            R.id.ch_4_label,
        ),
        icons = intArrayOf(
            R.id.ch_0_icon,
            R.id.ch_1_icon,
            R.id.ch_2_icon,
            R.id.ch_3_icon,
            R.id.ch_4_icon,
        ),
        temps = intArrayOf(
            R.id.ch_0_temp,
            R.id.ch_1_temp,
            R.id.ch_2_temp,
            R.id.ch_3_temp,
            R.id.ch_4_temp,
        ),
        rains = intArrayOf(
            R.id.ch_0_rain,
            R.id.ch_1_rain,
            R.id.ch_2_rain,
            R.id.ch_3_rain,
            R.id.ch_4_rain,
        ),
    )

    private val MARKET = QuoteIds(
        labels = intArrayOf(R.id.m_0_label, R.id.m_1_label, R.id.m_2_label, R.id.m_3_label),
        prices = intArrayOf(R.id.m_0_price, R.id.m_1_price, R.id.m_2_price, R.id.m_3_price),
        changes = intArrayOf(R.id.m_0_change, R.id.m_1_change, R.id.m_2_change, R.id.m_3_change),
    )

    private val MARKET_CAROUSEL = QuoteIds(
        labels = intArrayOf(R.id.cmk_0_label, R.id.cmk_1_label, R.id.cmk_2_label, R.id.cmk_3_label),
        prices = intArrayOf(R.id.cmk_0_price, R.id.cmk_1_price, R.id.cmk_2_price, R.id.cmk_3_price),
        changes = intArrayOf(R.id.cmk_0_change, R.id.cmk_1_change, R.id.cmk_2_change, R.id.cmk_3_change),
    )

    enum class PresetLayout {
        COMPACT_2X2,
        EXPANDED_4X2,
        WIDE_5X2,
        LARGE_4X3,
    }

    // -------------------------------------------------------------------------
    // Presets padrao (2x2, 4x2, 5x2, 4x3)
    // -------------------------------------------------------------------------

    fun updateAll(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
        defaultPreset: PresetLayout,
    ) {
        val snapshot = parseSnapshot(widgetData.getString(SNAPSHOT_KEY, null))
        val look = readLook(context, widgetData)
        for (appWidgetId in appWidgetIds) {
            val options = appWidgetManager.getAppWidgetOptions(appWidgetId)
            val views = buildResponsiveRemoteViews(options) { widthDp, heightDp ->
                buildStandardViews(
                    context = context,
                    widthDp = widthDp,
                    heightDp = heightDp,
                    defaultPreset = defaultPreset,
                    snapshot = snapshot,
                    look = look,
                )
            }
            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }

    fun updateSingle(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        options: Bundle?,
        widgetData: SharedPreferences,
        defaultPreset: PresetLayout,
    ) {
        val snapshot = parseSnapshot(widgetData.getString(SNAPSHOT_KEY, null))
        val look = readLook(context, widgetData)
        val views = buildResponsiveRemoteViews(options) { widthDp, heightDp ->
            buildStandardViews(
                context = context,
                widthDp = widthDp,
                heightDp = heightDp,
                defaultPreset = defaultPreset,
                snapshot = snapshot,
                look = look,
            )
        }
        appWidgetManager.updateAppWidget(appWidgetId, views)
    }

    // -------------------------------------------------------------------------
    // Widget dedicado: Proximas Horas (4x2)
    // -------------------------------------------------------------------------

    fun updateHourlyAll(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        val snapshot = parseSnapshot(widgetData.getString(SNAPSHOT_KEY, null))
        val look = readLook(context, widgetData)
        for (appWidgetId in appWidgetIds) {
            val options = appWidgetManager.getAppWidgetOptions(appWidgetId)
            val views = buildResponsiveRemoteViews(options) { _, heightDp ->
                buildHourlyViews(
                    context = context,
                    heightDp = heightDp,
                    snapshot = snapshot,
                    look = look,
                )
            }
            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }

    fun updateHourlySingle(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        options: Bundle?,
        widgetData: SharedPreferences,
    ) {
        val snapshot = parseSnapshot(widgetData.getString(SNAPSHOT_KEY, null))
        val look = readLook(context, widgetData)
        val views = buildResponsiveRemoteViews(options) { _, heightDp ->
            buildHourlyViews(
                context = context,
                heightDp = heightDp,
                snapshot = snapshot,
                look = look,
            )
        }
        appWidgetManager.updateAppWidget(appWidgetId, views)
    }

    // -------------------------------------------------------------------------
    // Widget dedicado: Mercado Agricola (4x2)
    // -------------------------------------------------------------------------

    fun updateMarketAll(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        val snapshot = parseSnapshot(widgetData.getString(SNAPSHOT_KEY, null))
        val market = parseMarketSnapshot(widgetData.getString(MARKET_SNAPSHOT_KEY, null))
        val look = readLook(context, widgetData)
        for (appWidgetId in appWidgetIds) {
            val options = appWidgetManager.getAppWidgetOptions(appWidgetId)
            val views = buildResponsiveRemoteViews(options) { widthDp, heightDp ->
                buildMarketViews(
                    context = context,
                    widthDp = widthDp,
                    heightDp = heightDp,
                    snapshot = snapshot,
                    market = market,
                    look = look,
                )
            }
            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }

    fun updateMarketSingle(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        options: Bundle?,
        widgetData: SharedPreferences,
    ) {
        val snapshot = parseSnapshot(widgetData.getString(SNAPSHOT_KEY, null))
        val market = parseMarketSnapshot(widgetData.getString(MARKET_SNAPSHOT_KEY, null))
        val look = readLook(context, widgetData)
        val views = buildResponsiveRemoteViews(options) { widthDp, heightDp ->
            buildMarketViews(
                context = context,
                widthDp = widthDp,
                heightDp = heightDp,
                snapshot = snapshot,
                market = market,
                look = look,
            )
        }
        appWidgetManager.updateAppWidget(appWidgetId, views)
    }

    // -------------------------------------------------------------------------
    // Widget Carrossel Interativo (4 paginas com abas 40dp)
    // -------------------------------------------------------------------------

    fun updateCarouselAll(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        val snapshot = parseSnapshot(widgetData.getString(SNAPSHOT_KEY, null))
        val market = parseMarketSnapshot(widgetData.getString(MARKET_SNAPSHOT_KEY, null))
        val look = readLook(context, widgetData)
        for (appWidgetId in appWidgetIds) {
            val page = readCarouselPage(widgetData, appWidgetId)
            val options = appWidgetManager.getAppWidgetOptions(appWidgetId)
            val views = buildResponsiveRemoteViews(options) { widthDp, heightDp ->
                buildCarouselViews(
                    context = context,
                    appWidgetId = appWidgetId,
                    activePage = page,
                    widthDp = widthDp,
                    heightDp = heightDp,
                    snapshot = snapshot,
                    market = market,
                    look = look,
                )
            }
            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }

    fun updateCarouselSingle(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        options: Bundle?,
        widgetData: SharedPreferences,
        forcedPage: Int? = null,
    ) {
        val snapshot = parseSnapshot(widgetData.getString(SNAPSHOT_KEY, null))
        val market = parseMarketSnapshot(widgetData.getString(MARKET_SNAPSHOT_KEY, null))
        val look = readLook(context, widgetData)
        val page = (forcedPage ?: readCarouselPage(widgetData, appWidgetId))
            .coerceIn(0, CAROUSEL_PAGE_COUNT - 1)
        val views = buildResponsiveRemoteViews(options) { widthDp, heightDp ->
            buildCarouselViews(
                context = context,
                appWidgetId = appWidgetId,
                activePage = page,
                widthDp = widthDp,
                heightDp = heightDp,
                snapshot = snapshot,
                market = market,
                look = look,
            )
        }
        appWidgetManager.updateAppWidget(appWidgetId, views)
    }

    fun stepCarouselPage(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        widgetData: SharedPreferences,
        delta: Int,
    ) {
        val current = readCarouselPage(widgetData, appWidgetId)
        val next = ((current + delta) % CAROUSEL_PAGE_COUNT + CAROUSEL_PAGE_COUNT) % CAROUSEL_PAGE_COUNT
        setCarouselPage(
            context = context,
            appWidgetManager = appWidgetManager,
            appWidgetId = appWidgetId,
            widgetData = widgetData,
            targetPage = next,
        )
    }

    fun setCarouselPage(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        widgetData: SharedPreferences,
        targetPage: Int,
    ) {
        val clamped = targetPage.coerceIn(0, CAROUSEL_PAGE_COUNT - 1)
        // commit() sincrono evita condicao de corrida em launchers Xiaomi/MIUI
        widgetData.edit().putInt(carouselPageKey(appWidgetId), clamped).commit()
        val options = appWidgetManager.getAppWidgetOptions(appWidgetId)
        updateCarouselSingle(
            context = context,
            appWidgetManager = appWidgetManager,
            appWidgetId = appWidgetId,
            options = options,
            widgetData = widgetData,
            forcedPage = clamped,
        )
    }

    fun clearCarouselPages(widgetData: SharedPreferences, appWidgetIds: IntArray) {
        val editor = widgetData.edit()
        for (appWidgetId in appWidgetIds) {
            editor.remove(carouselPageKey(appWidgetId))
        }
        editor.apply()
    }

    private fun carouselPageKey(appWidgetId: Int): String = "$CAROUSEL_PAGE_PREFIX$appWidgetId"

    private fun readCarouselPage(widgetData: SharedPreferences, appWidgetId: Int): Int {
        return widgetData.getInt(carouselPageKey(appWidgetId), 0).coerceIn(0, CAROUSEL_PAGE_COUNT - 1)
    }

    // -------------------------------------------------------------------------
    // Suporte API 31+ OPTION_APPWIDGET_SIZES + fallback portatil sem corte
    // -------------------------------------------------------------------------

    private fun buildResponsiveRemoteViews(
        options: Bundle?,
        builder: (widthDp: Float, heightDp: Float) -> RemoteViews,
    ): RemoteViews {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S && options != null) {
            val sizes = extractWidgetSizes(options)
            if (!sizes.isNullOrEmpty()) {
                val uniqueSizes = sizes.distinct().take(8)
                val sizeMap = LinkedHashMap<SizeF, RemoteViews>(uniqueSizes.size)
                for (size in uniqueSizes) {
                    sizeMap[size] = builder(size.width, size.height)
                }
                return RemoteViews(sizeMap)
            }
        }
        val minWidth = options?.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 0) ?: 0
        val minHeight = options?.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT, 0) ?: 0
        val maxHeight = options?.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT, 0) ?: 0
        // Em retrato o launcher utiliza (minWidth, maxHeight); se maxHeight nao vier, cai em minHeight.
        val effectiveHeight = if (maxHeight > 0) maxHeight else minHeight
        return builder(minWidth.toFloat(), effectiveHeight.toFloat())
    }

    @Suppress("DEPRECATION")
    private fun extractWidgetSizes(options: Bundle): List<SizeF>? {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            options.getParcelableArrayList(AppWidgetManager.OPTION_APPWIDGET_SIZES, SizeF::class.java)
        } else {
            options.getParcelableArrayList(AppWidgetManager.OPTION_APPWIDGET_SIZES)
        }
    }

    // -------------------------------------------------------------------------
    // Builders individuais
    // -------------------------------------------------------------------------

    /** Aparencia escolhida nas Preferencias e se o ceu pode se mover agora. */
    private class WidgetLook(val style: String, val animateSky: Boolean, private val fontScale: Float) {
        /** Letra grande ocupa mais lugar: compara os limites com a altura que sobra. */
        fun usableHeight(heightDp: Float, typicalDp: Float): Float =
            (if (heightDp > 0f) heightDp else typicalDp) / (1f + (fontScale - 1f).coerceAtLeast(0f) * 0.5f)

        fun isNarrow(widthDp: Float): Boolean = widthDp > 0f && widthDp / fontScale < 310f
    }

    private fun resolveStandardLayoutRes(
        widthDp: Float,
        heightDp: Float,
        defaultPreset: PresetLayout,
    ): Int {
        if (widthDp <= 0f || heightDp <= 0f) {
            return when (defaultPreset) {
                PresetLayout.COMPACT_2X2 -> R.layout.widget_compact_2x2
                PresetLayout.EXPANDED_4X2 -> R.layout.widget_expanded_4x2
                PresetLayout.WIDE_5X2 -> R.layout.widget_wide_5x2
                PresetLayout.LARGE_4X3 -> R.layout.widget_large_4x3
            }
        }
        return when {
            widthDp < 230f -> R.layout.widget_compact_2x2
            heightDp >= 216f -> R.layout.widget_large_4x3
            // Abaixo disso as quatro medidas nao cabem ao lado da temperatura.
            widthDp >= 560f -> R.layout.widget_wide_5x2
            else -> R.layout.widget_expanded_4x2
        }
    }

    private fun buildStandardViews(
        context: Context,
        widthDp: Float,
        heightDp: Float,
        defaultPreset: PresetLayout,
        snapshot: WidgetSnapshotPayload,
        look: WidgetLook,
    ): RemoteViews {
        val layoutRes = resolveStandardLayoutRes(widthDp, heightDp, defaultPreset)
        val views = RemoteViews(context.packageName, layoutRes)
        val isCompact = layoutRes == R.layout.widget_compact_2x2
        // Altura 0 = o launcher nao informou: usa a tipica de cada tamanho.
        val height = look.usableHeight(
            heightDp,
            typicalDp = if (layoutRes == R.layout.widget_large_4x3) 280f else 180f,
        )

        applyWidgetBackdrop(
            views = views,
            look = look,
            iconKey = snapshot.conditionIcon,
            solarPhase = snapshot.solarPhase,
            scrimRes = if (isCompact) R.drawable.widget_scrim_small else R.drawable.widget_scrim_main,
        )
        views.setTextViewText(R.id.widget_location, snapshot.locationLabel)
        bindReading(views, snapshot)
        val showAlert = if (isCompact) {
            bindCompactDetails(views, widthDp, height, snapshot)
        } else {
            bindClock(views, R.id.widget_updated, snapshot.clockLabel, isFresh = snapshot.isFresh)
            bindStandardDetails(views, layoutRes, look.isNarrow(widthDp), height, snapshot)
            snapshot.activeAlertsCount > 0
        }

        // Alerta oficial clicavel -> /alertas
        views.setViewVisibility(R.id.widget_alert_banner, if (showAlert) View.VISIBLE else View.GONE)
        if (showAlert) {
            views.setTextViewText(
                R.id.widget_alert_text,
                if (isCompact && snapshot.topAlertTitle.isNotEmpty()) snapshot.topAlertTitle else alertLabel(snapshot),
            )
            views.setOnClickPendingIntent(
                R.id.widget_alert_banner,
                launchIntent(context, snapshot.alertDeepLinkUri),
            )
        }

        views.setOnClickPendingIntent(R.id.widget_root, launchIntent(context, snapshot.deepLinkUri))
        views.setOnClickPendingIntent(R.id.widget_refresh_btn, refreshIntent(context))
        return views
    }

    /** Temperatura e condicao. Sem leitura, so a frase que diz o que fazer. */
    private fun bindReading(views: RemoteViews, snapshot: WidgetSnapshotPayload) {
        views.setTextViewText(R.id.widget_temp, bigTemperature(stripUnit(snapshot.tempDisplay)))
        views.setViewVisibility(R.id.widget_temp, if (snapshot.hasReading) View.VISIBLE else View.GONE)
        views.setTextViewText(R.id.widget_condition, snapshot.conditionText)
        views.setInt(R.id.widget_condition, "setMaxLines", if (snapshot.hasReading) 1 else 2)
    }

    /** Widget pequeno: o alerta tem prioridade sobre o lugar e a condicao. */
    private fun bindCompactDetails(
        views: RemoteViews,
        widthDp: Float,
        height: Float,
        snapshot: WidgetSnapshotPayload,
    ): Boolean {
        val showAlert = snapshot.activeAlertsCount > 0
        bindClock(
            views,
            R.id.widget_updated,
            snapshot.clockLabel.removePrefix("Offline · ").removePrefix("Cache · "),
            isFresh = snapshot.isFresh,
            description = snapshot.lastUpdatedLabel,
        )
        views.setTextViewTextSize(
            R.id.widget_updated,
            TypedValue.COMPLEX_UNIT_SP,
            if (widthDp in 1f..149f) 11f else 12f,
        )
        views.setTextViewTextSize(
            R.id.widget_temp,
            TypedValue.COMPLEX_UNIT_SP,
            when {
                height >= (if (showAlert) 154f else 132f) -> 40f
                height >= (if (showAlert) 122f else 110f) -> 32f
                else -> 24f
            },
        )
        val showCondition = !showAlert || height >= 142f
        val showPlace = height >= (if (showAlert) 172f else 128f)
        views.setViewVisibility(R.id.widget_condition, if (showCondition) View.VISIBLE else View.GONE)
        views.setViewVisibility(R.id.widget_location, if (showPlace) View.VISIBLE else View.GONE)
        return showAlert
    }

    /** Medidas, semana, manejo e resumo dos tamanhos largos; o alerta tem prioridade. */
    private fun bindStandardDetails(
        views: RemoteViews,
        layoutRes: Int,
        isNarrow: Boolean,
        height: Float,
        snapshot: WidgetSnapshotPayload,
    ) {
        val isLarge = layoutRes == R.layout.widget_large_4x3
        val hasAlert = snapshot.activeAlertsCount > 0
        val alertSpace = if (hasAlert) 34f else 0f
        bindDetailLine(views, snapshot, isNarrow, withRain = false)
        if (!isLarge) {
            views.setTextViewTextSize(
                R.id.widget_temp,
                TypedValue.COMPLEX_UNIT_SP,
                if (height >= 88f + alertSpace) 32f else 28f,
            )
        }

        views.setTextViewText(R.id.widget_humidity, withSmallUnit(snapshot.humidityDisplay))
        views.setTextViewText(R.id.widget_wind, withSmallUnit(snapshot.windDisplay))
        views.setTextViewText(R.id.widget_rain, withSmallUnit(snapshot.rainDisplay))
        views.setTextViewText(R.id.widget_delta_t, withSmallUnit(snapshot.deltaTDisplay))
        val isWide = layoutRes == R.layout.widget_wide_5x2
        val showMetrics = snapshot.hasReading && (isWide || height >= 124f + alertSpace)
        views.setViewVisibility(R.id.widget_metrics, if (showMetrics) View.VISIBLE else View.GONE)

        views.setTextViewText(R.id.widget_summary, snapshot.managementSummary)
        views.setTextColor(
            R.id.widget_summary,
            when (snapshot.managementTone) {
                "alert" -> COLOR_ALERT
                "caution" -> COLOR_CAUTION
                "good" -> COLOR_GOOD
                else -> COLOR_WHITE
            },
        )

        val showSummary: Boolean
        if (isLarge) {
            bindWeeklyStrip(views, snapshot.weeklyItems, isNarrow, WEEKLY_LARGE)
            views.setTextViewText(R.id.widget_irrigation_text, snapshot.irrigationWindow.ifBlank { "—" })
            views.setTextViewText(R.id.widget_spraying_text, snapshot.sprayingWindow.ifBlank { "—" })
            val showWeekly = snapshot.weeklyItems.isNotEmpty()
            val showManagement = snapshot.hasReading && height >= 268f + alertSpace
            showSummary = !snapshot.hasReading || height >= 296f + alertSpace
            views.setViewVisibility(R.id.widget_weekly_section, if (showWeekly) View.VISIBLE else View.GONE)
            views.setViewVisibility(R.id.widget_management_section, if (showManagement) View.VISIBLE else View.GONE)
        } else {
            showSummary = !snapshot.hasReading || height >= (if (isWide) 112f else 152f) + alertSpace
        }
        views.setViewVisibility(R.id.widget_summary, if (showSummary) View.VISIBLE else View.GONE)
        // Sem leitura, a frase explica o que fazer e precisa aparecer inteira.
        views.setInt(R.id.widget_summary, "setMaxLines", if (snapshot.hasReading) 1 else 2)
    }

    private fun buildHourlyViews(
        context: Context,
        heightDp: Float,
        snapshot: WidgetSnapshotPayload,
        look: WidgetLook,
    ): RemoteViews {
        val views = RemoteViews(context.packageName, R.layout.widget_hourly_4x2)
        applyWidgetBackdrop(
            views = views,
            look = look,
            iconKey = snapshot.conditionIcon,
            solarPhase = snapshot.solarPhase,
            scrimRes = R.drawable.widget_scrim_dim,
        )
        views.setTextViewText(R.id.widget_location, snapshot.locationLabel)
        bindClock(views, R.id.widget_updated, snapshot.clockLabel, isFresh = snapshot.isFresh)
        bindHourlyStrip(
            views = views,
            items = snapshot.hourlyItems,
            showIcons = true,
            showRain = look.usableHeight(heightDp, 180f) >= 136f,
            ids = HOURLY,
        )
        views.setOnClickPendingIntent(R.id.widget_root, launchIntent(context, snapshot.deepLinkUri))
        views.setOnClickPendingIntent(R.id.widget_refresh_btn, refreshIntent(context))
        return views
    }

    private fun buildMarketViews(
        context: Context,
        widthDp: Float,
        heightDp: Float,
        snapshot: WidgetSnapshotPayload,
        market: WidgetMarketPayload,
        look: WidgetLook,
    ): RemoteViews {
        val views = RemoteViews(context.packageName, R.layout.widget_market_4x2)
        applyWidgetBackdrop(
            views = views,
            look = look,
            iconKey = snapshot.conditionIcon,
            solarPhase = snapshot.solarPhase,
            scrimRes = R.drawable.widget_scrim_dim,
        )
        bindClock(views, R.id.m_updated, market.lastUpdatedLabel, isFresh = market.isFresh)
        bindMarketGrid(views, market.items, look.isNarrow(widthDp), MARKET)
        views.setViewVisibility(
            R.id.m_row_1,
            if (look.usableHeight(heightDp, 180f) >= 122f) View.VISIBLE else View.GONE,
        )
        views.setOnClickPendingIntent(R.id.widget_root, launchIntent(context, market.deepLinkUri))
        return views
    }

    private fun buildCarouselViews(
        context: Context,
        appWidgetId: Int,
        activePage: Int,
        widthDp: Float,
        heightDp: Float,
        snapshot: WidgetSnapshotPayload,
        market: WidgetMarketPayload,
        look: WidgetLook,
    ): RemoteViews {
        val views = RemoteViews(context.packageName, R.layout.widget_carousel_4x2)
        val page = activePage.coerceIn(0, CAROUSEL_PAGE_COUNT - 1)
        val height = look.usableHeight(heightDp, typicalDp = 192f)
        val isNarrow = look.isNarrow(widthDp)

        // O ceu continua o mesmo ao trocar de aba, so um pouco mais escuro.
        applyWidgetBackdrop(
            views = views,
            look = look,
            iconKey = snapshot.conditionIcon,
            solarPhase = snapshot.solarPhase,
            scrimRes = if (page == 0) R.drawable.widget_scrim_main else R.drawable.widget_scrim_dim,
        )
        views.setTextViewText(R.id.widget_location, snapshot.locationLabel)
        if (page == 2) {
            bindClock(views, R.id.widget_updated, market.lastUpdatedLabel, isFresh = market.isFresh)
        } else {
            bindClock(views, R.id.widget_updated, snapshot.clockLabel, isFresh = snapshot.isFresh)
        }

        for (i in CAROUSEL_PAGES.indices) {
            views.setViewVisibility(CAROUSEL_PAGES[i], if (i == page) View.VISIBLE else View.GONE)
            views.setInt(
                CAROUSEL_TABS[i],
                "setBackgroundResource",
                if (i == page) R.drawable.widget_tab_active else 0,
            )
            views.setContentDescription(
                CAROUSEL_TABS[i],
                if (i == page) "${CAROUSEL_TITLES[i]}, aba aberta" else "Ver ${CAROUSEL_TITLES[i]}",
            )
            views.setOnClickPendingIntent(
                CAROUSEL_TABS[i],
                buildCarouselSetPageIntent(context, appWidgetId, targetPage = i),
            )
        }

        // Clima
        bindReading(views, snapshot)
        views.setTextViewTextSize(R.id.widget_temp, TypedValue.COMPLEX_UNIT_SP, if (height >= 122f) 32f else 26f)
        bindDetailLine(views, snapshot, isNarrow, withRain = true, hasRoom = height >= 122f)
        bindWeeklyStrip(views, snapshot.weeklyItems, isNarrow, WEEKLY_CAROUSEL, showIcons = height >= 180f)
        views.setViewVisibility(
            R.id.carousel_weekly_row,
            if (snapshot.weeklyItems.isNotEmpty() && height >= 158f) View.VISIBLE else View.GONE,
        )

        // Horas e Mercado
        bindHourlyStrip(
            views = views,
            items = snapshot.hourlyItems,
            showIcons = height >= 154f,
            showRain = height >= 174f,
            ids = HOURLY_CAROUSEL,
        )
        bindMarketGrid(views, market.items, isNarrow, MARKET_CAROUSEL)
        views.setViewVisibility(R.id.cmk_row_1, if (height >= 168f) View.VISIBLE else View.GONE)

        // Widget muito baixo: nas abas Horas e Mercado os numeros valem mais que o topo.
        val showHeader = page == 0 || height >= 122f
        views.setViewVisibility(R.id.carousel_header_open, if (showHeader) View.VISIBLE else View.GONE)

        // So o topo abre o aplicativo, para um toque perto das abas nunca abrir sem querer.
        views.setOnClickPendingIntent(
            R.id.carousel_header_open,
            launchIntent(context, if (page == 2) market.deepLinkUri else snapshot.deepLinkUri),
        )
        return views
    }

    /** Usado so pela `WidgetGalleryActivity` do build de debug. */
    internal fun buildForGallery(
        context: Context,
        kind: String,
        widthDp: Float,
        heightDp: Float,
        page: Int,
        widgetData: SharedPreferences,
    ): RemoteViews {
        val snapshot = parseSnapshot(widgetData.getString(SNAPSHOT_KEY, null))
        val market = parseMarketSnapshot(widgetData.getString(MARKET_SNAPSHOT_KEY, null))
        val look = readLook(context, widgetData)
        return when (kind) {
            "carousel" -> buildCarouselViews(context, 0, page, widthDp, heightDp, snapshot, market, look)
            "hourly" -> buildHourlyViews(context, heightDp, snapshot, look)
            "market" -> buildMarketViews(context, widthDp, heightDp, snapshot, market, look)
            else -> buildStandardViews(context, widthDp, heightDp, PresetLayout.EXPANDED_4X2, snapshot, look)
        }
    }

    private fun launchIntent(context: Context, uri: String): PendingIntent =
        HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java, Uri.parse(uri))

    private fun refreshIntent(context: Context): PendingIntent =
        HomeWidgetBackgroundIntent.getBroadcast(context, Uri.parse(REFRESH_URI))

    private fun buildCarouselSetPageIntent(
        context: Context,
        appWidgetId: Int,
        targetPage: Int,
    ): PendingIntent {
        val intent = Intent(context, ManejoCertoCarouselWidgetProvider::class.java).apply {
            action = ACTION_CAROUSEL_SET_PAGE
            // FLAG_RECEIVER_FOREGROUND garante resposta instantanea em Xiaomi MIUI/HyperOS
            // mesmo com o aplicativo fechado em segundo plano.
            addFlags(Intent.FLAG_RECEIVER_FOREGROUND)
            data = Uri.parse("manejocerto://carousel/$appWidgetId/page/$targetPage")
            putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, appWidgetId)
            putExtra(EXTRA_CAROUSEL_TARGET_PAGE, targetPage)
        }
        return PendingIntent.getBroadcast(
            context,
            appWidgetId * 20 + 10 + targetPage,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }

    // -------------------------------------------------------------------------
    // Helpers de texto e listas
    // -------------------------------------------------------------------------

    private fun stripUnit(value: String): String = value.trim().removeSuffix("C").removeSuffix("F")

    /** Hora da leitura; em amarelo e com o motivo quando os dados nao sao atuais. */
    private fun bindClock(
        views: RemoteViews,
        viewId: Int,
        label: String,
        isFresh: Boolean,
        description: String = label,
    ) {
        val clock = label.removePrefix("Atual. ").replace("Atualizado às ", "").removeSuffix(" BRT")
        views.setTextViewText(viewId, clock)
        views.setTextColor(viewId, if (isFresh) COLOR_WHITE else COLOR_CAUTION)
        views.setContentDescription(viewId, if (isFresh) "Atualizado às $clock" else description)
    }

    private fun alertLabel(snapshot: WidgetSnapshotPayload): String {
        val title = snapshot.topAlertTitle
        val count = snapshot.activeAlertsCount
        return when {
            title.isEmpty() && count == 1 -> "1 alerta ativo"
            title.isEmpty() -> "$count alertas ativos"
            count > 1 -> "$count alertas · $title"
            else -> title
        }
    }

    private fun bindDetailLine(
        views: RemoteViews,
        snapshot: WidgetSnapshotPayload,
        isNarrow: Boolean,
        withRain: Boolean,
        hasRoom: Boolean = true,
    ) {
        val range = snapshot.highLowDisplay.split("/").map(::stripUnit)
        val hasRange = snapshot.hasReading && range.size == 2
        val showRain = withRain && hasRange && snapshot.rainDisplay != "--"
        val text = SpannableStringBuilder()
        if (!snapshot.hasReading) {
            text.append(snapshot.managementSummary)
        } else if (hasRange) {
            text.piece("▲", COLOR_WARM, scale = 0.75f).append(" ${range[1]}")
            text.append("   ").piece("▼", COLOR_COOL, scale = 0.75f).append(" ${range[0]}")
            if (showRain) {
                text.piece(if (isNarrow) "   " else "   Chuva ", COLOR_SOFT).piece(snapshot.rainDisplay, COLOR_COOL)
            }
        }
        // Os tamanhos largos ja mostram a frase no rodape quando nao ha leitura.
        val visible = hasRoom && text.isNotEmpty() && (snapshot.hasReading || withRain)
        views.setTextViewText(R.id.widget_high_low, text)
        views.setContentDescription(
            R.id.widget_high_low,
            when {
                !hasRange -> text.toString()
                showRain -> "Máxima ${range[1]}, mínima ${range[0]}, chuva ${snapshot.rainDisplay}"
                else -> "Máxima ${range[1]}, mínima ${range[0]}"
            },
        )
        views.setInt(R.id.widget_high_low, "setMaxLines", if (snapshot.hasReading) 1 else 2)
        views.setViewVisibility(R.id.widget_high_low, if (visible) View.VISIBLE else View.GONE)
    }

    private fun bindWeeklyStrip(
        views: RemoteViews,
        items: List<WeeklyItemPayload>,
        isNarrow: Boolean,
        ids: StripIds,
        showIcons: Boolean = true,
    ) {
        for (i in ids.labels.indices) {
            val item = items.getOrNull(i)
            views.setTextViewText(ids.labels[i], item?.dayLabel?.ifBlank { null } ?: if (i == 0) "Hoje" else "--")
            views.setTextColor(ids.labels[i], if (i == 0) COLOR_GOOD else COLOR_SOFT)
            views.setTextViewText(ids.temps[i], maxMinText(item?.minMaxDisplay))
            views.setTextViewTextSize(
                ids.temps[i],
                TypedValue.COMPLEX_UNIT_SP,
                if (isNarrow) 11f else 12f,
            )
            views.setImageViewResource(ids.icons[i], resolveWeatherIcon(item?.icon ?: ""))
            views.setViewVisibility(ids.icons[i], if (showIcons) View.VISIBLE else View.GONE)
        }
    }

    /** "20°/30°" vira "30° 20°", com a minima mais clara. */
    private fun maxMinText(minMax: String?): CharSequence {
        val parts = minMax?.split("/")?.map { it.trim() } ?: return "--"
        if (parts.size != 2) return minMax
        return SpannableStringBuilder(parts[1]).piece(" ${parts[0]}", COLOR_SOFT, scale = 0.92f)
    }

    /** Acrescenta um trecho com cor e tamanho proprios. */
    private fun SpannableStringBuilder.piece(
        text: String,
        color: Int,
        scale: Float = 1f,
    ): SpannableStringBuilder {
        val start = length
        append(text)
        setSpan(ForegroundColorSpan(color), start, length, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
        if (scale != 1f) setSpan(RelativeSizeSpan(scale), start, length, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
        return this
    }

    /** Temperatura principal: o grau fica em tom quente. */
    private fun bigTemperature(value: String): CharSequence {
        if (!value.endsWith("°")) return value
        return SpannableStringBuilder(value.dropLast(1)).piece("°", COLOR_WARM)
    }

    /** "12 km/h": o numero manda e a unidade fica pequena ao lado. */
    private fun withSmallUnit(value: String): CharSequence {
        val (number, gap, unit) = VALUE_WITH_UNIT.find(value.trim())?.destructured ?: return value
        return SpannableStringBuilder(number).piece(gap + unit, COLOR_SOFT, scale = 0.82f)
    }

    /** "R$ 138,50": a moeda fica pequena e o preco em destaque. */
    private fun withSmallCurrency(value: String): CharSequence {
        val (currency, price) = PRICE_WITH_CURRENCY.find(value.trim())?.destructured ?: return value
        return SpannableStringBuilder().piece("$currency ", COLOR_SOFT, scale = 0.78f).append(price)
    }

    /** "+0,8%" vira "▲ 0,8%" e "-1,2%" vira "▼ 1,2%". */
    private fun withArrow(change: String): CharSequence {
        val arrow = when (change.firstOrNull()) {
            '+' -> "▲"
            '-', '−' -> "▼"
            else -> return change
        }
        return SpannableStringBuilder(arrow).apply {
            setSpan(RelativeSizeSpan(0.75f), 0, length, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
            append(" ${change.drop(1)}")
        }
    }

    private fun bindHourlyStrip(
        views: RemoteViews,
        items: List<HourlyItemPayload>,
        showIcons: Boolean,
        showRain: Boolean,
        ids: StripIds,
    ) {
        for (i in ids.labels.indices) {
            val item = items.getOrNull(i)
            views.setTextViewText(ids.labels[i], item?.hourLabel?.ifBlank { null } ?: if (i == 0) "Agora" else "--")
            views.setTextColor(ids.labels[i], if (i == 0) COLOR_GOOD else COLOR_SOFT)
            views.setImageViewResource(ids.icons[i], resolveWeatherIcon(item?.icon ?: ""))
            // Sem previsao nao mostra sol nem chuva: o lugar do icone fica vazio.
            views.setViewVisibility(
                ids.icons[i],
                if (!showIcons) View.GONE else if (item == null) View.INVISIBLE else View.VISIBLE,
            )
            views.setTextViewText(ids.temps[i], item?.tempDisplay?.ifBlank { null } ?: "--")
            views.setTextViewText(ids.rains[i], if (item == null) "" else "${item.rainPct ?: "--"}%")
            // Chuva provavel chama mais atencao.
            views.setTextColor(ids.rains[i], if ((item?.rainPct ?: 0) >= 50) COLOR_COOL else COLOR_SOFT)
            views.setContentDescription(
                ids.rains[i],
                item?.rainPct?.let { "$it% de chance de chuva" } ?: "Sem chance de chuva informada",
            )
            views.setViewVisibility(ids.rains[i], if (showRain) View.VISIBLE else View.GONE)
        }
    }

    private fun bindMarketGrid(
        views: RemoteViews,
        items: List<MarketItemPayload>,
        isNarrow: Boolean,
        ids: QuoteIds,
    ) {
        for (i in ids.labels.indices) {
            views.setTextViewTextSize(ids.labels[i], TypedValue.COMPLEX_UNIT_SP, if (isNarrow) 11f else 12f)
            views.setTextViewTextSize(ids.prices[i], TypedValue.COMPLEX_UNIT_SP, if (isNarrow) 13f else 14f)
            views.setTextViewTextSize(ids.changes[i], TypedValue.COMPLEX_UNIT_SP, if (isNarrow) 11f else 12f)
            val item = items.getOrNull(i)
            // "+0,8% · 23/12" ou "Semanal · 23/12": a data fica ao lado do nome.
            val (percent, notes) = item?.changeDisplay.orEmpty().replace("Semanal · ", "sem. ").split(" · ")
                .filter { it.isNotBlank() }
                .partition { it.endsWith("%") }
            val change = percent.firstOrNull().orEmpty()
            views.setTextViewText(
                ids.labels[i],
                SpannableStringBuilder(item?.label ?: DEFAULT_MARKET_LABELS[i])
                    .piece(notes.joinToString("") { "  $it" }, COLOR_SOFT, scale = 0.88f),
            )
            views.setTextViewText(ids.prices[i], withSmallCurrency(item?.priceDisplay ?: "--"))
            views.setTextViewText(ids.changes[i], withArrow(change))
            views.setContentDescription(ids.changes[i], change)
            views.setTextColor(ids.changes[i], if (item?.isDown == true) COLOR_ALERT else COLOR_GOOD)
            views.setViewVisibility(ids.changes[i], if (change.isNotBlank()) View.VISIBLE else View.GONE)
        }
    }

    private fun readLook(context: Context, widgetData: SharedPreferences): WidgetLook {
        val style = when (widgetData.getString(WIDGET_STYLE_KEY, STYLE_ATMOSPHERIC)) {
            STYLE_TRADITIONAL -> STYLE_TRADITIONAL
            STYLE_NEUTRAL -> STYLE_NEUTRAL
            else -> STYLE_ATMOSPHERIC
        }
        return WidgetLook(
            style = style,
            animateSky = style == STYLE_ATMOSPHERIC && isSkyMotionAllowed(context, widgetData),
            fontScale = context.resources.configuration.fontScale,
        )
    }

    /**
     * O ceu troca de imagem sozinho, menos na economia de bateria, com "Estaticas"
     * nas Preferencias ou com as animacoes do Android desligadas (salvo se a
     * pessoa pediu no app para ignorar esse ajuste).
     */
    private fun isSkyMotionAllowed(context: Context, widgetData: SharedPreferences): Boolean {
        val motion = widgetData.getString(WIDGET_MOTION_KEY, MOTION_SYSTEM)
        val power = context.getSystemService(Context.POWER_SERVICE) as? PowerManager
        return when {
            motion == MOTION_OFF || power?.isPowerSaveMode == true -> false
            motion == MOTION_ALWAYS -> true
            else -> Settings.Global.getFloat(
                context.contentResolver,
                Settings.Global.ANIMATOR_DURATION_SCALE,
                1f,
            ) > 0f
        }
    }

    /**
     * Fundo do widget:
     * - `atmospheric` (padrao): o ceu do aplicativo, com tres momentos que se alternam;
     * - `traditional`: degrade simples conforme o clima;
     * - `neutral`: grafite liso.
     */
    private fun applyWidgetBackdrop(
        views: RemoteViews,
        look: WidgetLook,
        iconKey: String,
        solarPhase: String,
        scrimRes: Int,
    ) {
        val isSky = look.style == STYLE_ATMOSPHERIC
        val sky = if (isSky) resolveSkyFrames(iconKey, solarPhase) else NO_FRAMES
        val animate = look.animateSky && sky.size > 1
        views.setImageViewResource(
            R.id.widget_bg_image,
            when (look.style) {
                STYLE_NEUTRAL -> R.drawable.widget_neutral_dark
                STYLE_TRADITIONAL -> resolveTraditionalBackdrop(iconKey, solarPhase)
                else -> sky[0]
            },
        )
        for (i in SKY_FRAMES.indices) {
            views.setImageViewResource(SKY_FRAMES[i], if (animate) sky[i] else 0)
        }
        views.setViewVisibility(R.id.widget_sky_flipper, if (animate) View.VISIBLE else View.GONE)
        views.setInt(R.id.widget_scrim, "setBackgroundResource", if (isSky) scrimRes else 0)
    }

    private fun resolveTraditionalBackdrop(iconKey: String, solarPhase: String): Int {
        val phase = solarPhase.ifBlank {
            if (iconKey == "moon" || iconKey == "cloudMoon") "night" else "day"
        }
        if (iconKey == "storm") {
            return if (phase == "dawn" || phase == "dusk") {
                R.drawable.widget_trad_dusk_storm
            } else {
                R.drawable.widget_trad_storm
            }
        }
        if (iconKey == "rain") return R.drawable.widget_trad_rain
        if (iconKey == "fog") return R.drawable.widget_trad_fog
        if (phase == "night" || iconKey == "moon" || iconKey == "cloudMoon") {
            return if (iconKey == "moon") {
                R.drawable.widget_trad_night
            } else {
                R.drawable.widget_trad_night_cloud
            }
        }
        if (iconKey == "cloud") return R.drawable.widget_trad_cloudy
        if (phase == "dawn") return R.drawable.widget_trad_dawn
        if (phase == "dusk") return R.drawable.widget_trad_dusk
        return when (iconKey) {
            "sun" -> R.drawable.widget_trad_sun
            "cloudSun" -> R.drawable.widget_trad_cloud_sun
            else -> R.drawable.widget_trad_cloud_sun
        }
    }

    /** Momentos do ceu gerados por `tool/generate_widget_backgrounds_test.dart`. */
    private fun resolveSkyFrames(iconKey: String, solarPhase: String): IntArray {
        val isNightIcon = iconKey == "moon" || iconKey == "cloudMoon"
        val phase = solarPhase.ifBlank { if (isNightIcon) "night" else "day" }
        return when {
            iconKey == "storm" && (phase == "dawn" || phase == "dusk") -> intArrayOf(
                R.drawable.widget_sky_dusk_storm_0,
                R.drawable.widget_sky_dusk_storm_1,
                R.drawable.widget_sky_dusk_storm_2,
            )
            iconKey == "storm" -> intArrayOf(
                R.drawable.widget_sky_storm_0,
                R.drawable.widget_sky_storm_1,
                R.drawable.widget_sky_storm_2,
            )
            iconKey == "rain" -> intArrayOf(
                R.drawable.widget_sky_rain_0,
                R.drawable.widget_sky_rain_1,
                R.drawable.widget_sky_rain_2,
            )
            iconKey == "fog" -> intArrayOf(
                R.drawable.widget_sky_fog_0,
                R.drawable.widget_sky_fog_1,
                R.drawable.widget_sky_fog_2,
            )
            iconKey == "moon" -> intArrayOf(
                R.drawable.widget_sky_night_0,
                R.drawable.widget_sky_night_1,
                R.drawable.widget_sky_night_2,
            )
            phase == "night" || isNightIcon -> intArrayOf(
                R.drawable.widget_sky_night_cloud_0,
                R.drawable.widget_sky_night_cloud_1,
                R.drawable.widget_sky_night_cloud_2,
            )
            iconKey == "cloud" -> intArrayOf(
                R.drawable.widget_sky_cloudy_0,
                R.drawable.widget_sky_cloudy_1,
                R.drawable.widget_sky_cloudy_2,
            )
            phase == "dawn" -> intArrayOf(
                R.drawable.widget_sky_dawn_0,
                R.drawable.widget_sky_dawn_1,
                R.drawable.widget_sky_dawn_2,
            )
            phase == "dusk" -> intArrayOf(
                R.drawable.widget_sky_dusk_0,
                R.drawable.widget_sky_dusk_1,
                R.drawable.widget_sky_dusk_2,
            )
            iconKey == "sun" -> intArrayOf(R.drawable.widget_sky_sun_0)
            else -> intArrayOf(
                R.drawable.widget_sky_cloud_sun_0,
                R.drawable.widget_sky_cloud_sun_1,
                R.drawable.widget_sky_cloud_sun_2,
            )
        }
    }

    private fun resolveWeatherIcon(iconKey: String): Int {
        return when (iconKey) {
            "sun" -> R.drawable.ic_widget_sun
            "moon" -> R.drawable.ic_widget_moon
            "cloudMoon" -> R.drawable.ic_widget_cloud_moon
            "cloud" -> R.drawable.ic_widget_cloud
            "fog" -> R.drawable.ic_widget_fog
            "rain" -> R.drawable.ic_widget_rain
            "storm" -> R.drawable.ic_widget_storm
            else -> R.drawable.ic_widget_cloud_sun
        }
    }

    // -------------------------------------------------------------------------
    // Parsing defensivo JSON
    // -------------------------------------------------------------------------

    private fun parseSnapshot(rawJson: String?): WidgetSnapshotPayload {
        if (rawJson.isNullOrBlank()) return WidgetSnapshotPayload.empty()
        return try {
            val json = JSONObject(rawJson)
            if (json.optInt("schemaVersion", -1) != 1) {
                return WidgetSnapshotPayload.empty()
            }
            val hourlyArr = json.optJSONArray("hourlyItems")
            val hourly = ArrayList<HourlyItemPayload>()
            if (hourlyArr != null) {
                for (i in 0 until minOf(hourlyArr.length(), 5)) {
                    val obj = hourlyArr.optJSONObject(i) ?: continue
                    hourly.add(
                        HourlyItemPayload(
                            hourLabel = obj.optString("hourLabel", ""),
                            tempDisplay = obj.optString("tempDisplay", "--"),
                            rainPct = readRainPct(obj),
                            icon = obj.optString("icon", "cloudSun"),
                        ),
                    )
                }
            }
            val weeklyArr = json.optJSONArray("weeklyItems")
            val weekly = ArrayList<WeeklyItemPayload>()
            if (weeklyArr != null) {
                for (i in 0 until minOf(weeklyArr.length(), 5)) {
                    val obj = weeklyArr.optJSONObject(i) ?: continue
                    weekly.add(
                        WeeklyItemPayload(
                            dayLabel = obj.optString("dayLabel", ""),
                            minMaxDisplay = obj.optString("minMaxDisplay", "--"),
                            rainPct = readRainPct(obj),
                            icon = obj.optString("icon", "cloudSun"),
                        ),
                    )
                }
            }
            WidgetSnapshotPayload(
                status = json.optString("status", "empty"),
                locationLabel = json.optString("locationLabel", "Manejo Certo").ifBlank { "Manejo Certo" },
                conditionText = json.optString("conditionText", "Configure seu local"),
                conditionIcon = json.optString("conditionIcon", "cloudSun"),
                solarPhase = json.optString("solarPhase", "day"),
                tempDisplay = json.optString("tempDisplay", "--").ifBlank { "--" },
                highLowDisplay = json.optString("highLowDisplay", ""),
                humidityDisplay = json.optString("humidityDisplay", "--").ifBlank { "--" },
                windDisplay = json.optString("windDisplay", "--").ifBlank { "--" },
                rainDisplay = json.optString("rainDisplay", "--").ifBlank { "--" },
                deltaTDisplay = json.optString("deltaTDisplay", "--").ifBlank { "--" },
                managementSummary = json.optString(
                    "managementSummary",
                    "Toque para selecionar sua propriedade e sincronizar.",
                ),
                managementTone = json.optString("managementTone", "neutral"),
                activeAlertsCount = json.optInt("activeAlertsCount", 0).coerceIn(0, 99),
                topAlertTitle = json.optString("topAlertTitle", ""),
                sourceLabel = json.optString("sourceLabel", ""),
                lastUpdatedLabel = json.optString("lastUpdatedLabel", "Aguardando sincronização"),
                isOffline = json.optBoolean("isOffline", false),
                deepLinkUri = sanitizeWidgetUri(json.optString("deepLinkUri", ""), DEFAULT_HOME_URI),
                alertDeepLinkUri = sanitizeWidgetUri(json.optString("alertDeepLinkUri", ""), DEFAULT_ALERTS_URI),
                irrigationWindow = json.optString("irrigationWindow", ""),
                sprayingWindow = json.optString("sprayingWindow", ""),
                hourlyItems = hourly,
                weeklyItems = weekly,
            )
        } catch (_: Exception) {
            WidgetSnapshotPayload.empty()
        }
    }

    private fun parseMarketSnapshot(rawJson: String?): WidgetMarketPayload {
        if (rawJson.isNullOrBlank()) return WidgetMarketPayload.empty()
        return try {
            val json = JSONObject(rawJson)
            if (json.optInt("schemaVersion", -1) != 1) {
                return WidgetMarketPayload.empty()
            }
            val arr = json.optJSONArray("items")
            val items = ArrayList<MarketItemPayload>()
            if (arr != null) {
                for (i in 0 until minOf(arr.length(), 4)) {
                    val obj = arr.optJSONObject(i) ?: continue
                    val label = obj.optString("label", "").trim()
                    val price = obj.optString("priceDisplay", "").trim()
                    if (label.isEmpty() || price.isEmpty()) continue
                    items.add(
                        MarketItemPayload(
                            label = label,
                            priceDisplay = price,
                            changeDisplay = obj.optString("changeDisplay", ""),
                            isDown = obj.optBoolean("isDown", false),
                        ),
                    )
                }
            }
            WidgetMarketPayload(
                items = items,
                lastUpdatedLabel = json.optString("lastUpdatedLabel", "Abra o Mercado")
                    .ifBlank { "Abra o Mercado" },
                isOffline = json.optBoolean("isOffline", false),
                deepLinkUri = sanitizeWidgetUri(json.optString("deepLinkUri", ""), DEFAULT_MARKET_URI),
            )
        } catch (_: Exception) {
            WidgetMarketPayload.empty()
        }
    }

    private fun sanitizeWidgetUri(candidate: String, fallback: String): String {
        if (candidate.startsWith("manejocerto://widget/")) {
            return candidate
        }
        return fallback
    }

    /** Nulo quando a fonte da previsao nao informa a chance de chuva. */
    private fun readRainPct(obj: JSONObject): Int? =
        if (obj.isNull("rainPct")) null else obj.optInt("rainPct", 0).coerceIn(0, 100)

    private data class HourlyItemPayload(
        val hourLabel: String,
        val tempDisplay: String,
        val rainPct: Int?,
        val icon: String,
    )

    private data class WeeklyItemPayload(
        val dayLabel: String,
        val minMaxDisplay: String,
        val rainPct: Int?,
        val icon: String,
    )

    private data class MarketItemPayload(
        val label: String,
        val priceDisplay: String,
        val changeDisplay: String,
        val isDown: Boolean,
    )

    private data class WidgetMarketPayload(
        val items: List<MarketItemPayload>,
        val lastUpdatedLabel: String,
        val isOffline: Boolean,
        val deepLinkUri: String,
    ) {
        val isFresh: Boolean get() = items.isNotEmpty() && !isOffline

        companion object {
            fun empty() = WidgetMarketPayload(
                items = emptyList(),
                lastUpdatedLabel = "Abra o Mercado",
                isOffline = false,
                deepLinkUri = DEFAULT_MARKET_URI,
            )
        }
    }

    private data class WidgetSnapshotPayload(
        val status: String,
        val locationLabel: String,
        val conditionText: String,
        val conditionIcon: String,
        val solarPhase: String,
        val tempDisplay: String,
        val highLowDisplay: String,
        val humidityDisplay: String,
        val windDisplay: String,
        val rainDisplay: String,
        val deltaTDisplay: String,
        val managementSummary: String,
        val managementTone: String,
        val activeAlertsCount: Int,
        val topAlertTitle: String,
        val sourceLabel: String,
        val lastUpdatedLabel: String,
        val isOffline: Boolean,
        val deepLinkUri: String,
        val alertDeepLinkUri: String,
        val irrigationWindow: String,
        val sprayingWindow: String,
        val hourlyItems: List<HourlyItemPayload>,
        val weeklyItems: List<WeeklyItemPayload>,
    ) {
        val hasReading: Boolean get() = tempDisplay != "--"
        val isFresh: Boolean get() = status == "ready" && !isOffline

        /** Sem leitura nao ha hora: a condicao ja diz o que fazer. */
        val clockLabel: String get() = if (hasReading) lastUpdatedLabel else ""

        companion object {
            fun empty() = WidgetSnapshotPayload(
                status = "empty",
                locationLabel = "Manejo Certo",
                conditionText = "Configure seu local",
                conditionIcon = "cloudSun",
                solarPhase = "day",
                tempDisplay = "--",
                highLowDisplay = "",
                humidityDisplay = "--",
                windDisplay = "--",
                rainDisplay = "--",
                deltaTDisplay = "--",
                managementSummary = "Toque para selecionar sua propriedade e sincronizar.",
                managementTone = "neutral",
                activeAlertsCount = 0,
                topAlertTitle = "",
                sourceLabel = "Sem cache",
                lastUpdatedLabel = "Aguardando sincronização",
                isOffline = false,
                deepLinkUri = DEFAULT_HOME_URI,
                alertDeepLinkUri = DEFAULT_ALERTS_URI,
                irrigationWindow = "",
                sprayingWindow = "",
                hourlyItems = emptyList(),
                weeklyItems = emptyList(),
            )
        }
    }
}
