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
import android.util.SizeF
import android.view.View
import android.widget.RemoteViews
import androidx.core.content.ContextCompat
import es.antonborri.home_widget.HomeWidgetBackgroundIntent
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import org.json.JSONObject

/**
 * Renderizador compartilhado e responsivo dos widgets Android do Manejo Certo (v2.18).
 *
 * - Cenas climaticas dinamicas em XML (`widget_scene_*`) acompanhando condicao e hora.
 * - Responsividade sem corte ao encolher (`OPTION_APPWIDGET_SIZES` na API 31+ e fallback
 *   usando dimensoes reais em APIs anteriores), ocultando faixas opcionais via `View.GONE`.
 * - Suporte aos presets padrao (2x2, 4x2, 5x2, 4x3) + dedicados (Proximas Horas, Mercado)
 *   + Carrossel interativo com botoes `‹` / `›` persistindo a pagina por `appWidgetId`.
 */
object ManejoCertoWidgetRenderer {
    private const val SNAPSHOT_KEY = "mc_widget_snapshot_v1"
    private const val MARKET_SNAPSHOT_KEY = "mc_widget_market_v1"
    private const val WIDGET_STYLE_KEY = "mc_widget_style_v1"
    private const val CAROUSEL_PAGE_PREFIX = "mc_widget_carousel_page_"

    private const val STYLE_TRADITIONAL = "traditional"
    private const val STYLE_ATMOSPHERIC = "atmospheric"
    private const val STYLE_NEUTRAL = "neutral"

    const val ACTION_CAROUSEL_PREV = "br.app.manejocerto.manejo_certo.ACTION_CAROUSEL_PREV"
    const val ACTION_CAROUSEL_NEXT = "br.app.manejocerto.manejo_certo.ACTION_CAROUSEL_NEXT"
    const val ACTION_CAROUSEL_SET_PAGE = "br.app.manejocerto.manejo_certo.ACTION_CAROUSEL_SET_PAGE"
    const val EXTRA_CAROUSEL_TARGET_PAGE = "mc_carousel_target_page"

    private const val CAROUSEL_PAGE_COUNT = 4
    private const val REFRESH_URI = "manejocerto://widget/refresh"
    private const val DEFAULT_HOME_URI = "manejocerto://widget/hoje"
    private const val DEFAULT_ALERTS_URI = "manejocerto://widget/alertas"
    private const val DEFAULT_MARKET_URI = "manejocerto://widget/mercado"

    private val CAROUSEL_TITLES = arrayOf(
        "Clima e Semana",
        "Próximas horas",
        "Manejo e alertas",
        "Mercado agrícola",
    )

    private val DEFAULT_MARKET_LABELS = arrayOf("Dólar", "Café", "Soja", "Milho")

    private val COLOR_WHITE = Color.parseColor("#FFFFFF")
    private val COLOR_SOFT_LIGHT = Color.parseColor("#E2E8F0")
    private val COLOR_GOOD = Color.parseColor("#4ADE80")
    private val COLOR_CAUTION = Color.parseColor("#FCD34D")
    private val COLOR_ALERT = Color.parseColor("#FCA5A5")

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
        val visualStyle = readVisualStyle(widgetData)
        for (appWidgetId in appWidgetIds) {
            val options = appWidgetManager.getAppWidgetOptions(appWidgetId)
            val views = buildResponsiveRemoteViews(options) { widthDp, heightDp ->
                buildStandardViews(
                    context = context,
                    widthDp = widthDp,
                    heightDp = heightDp,
                    defaultPreset = defaultPreset,
                    snapshot = snapshot,
                    visualStyle = visualStyle,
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
        val visualStyle = readVisualStyle(widgetData)
        val views = buildResponsiveRemoteViews(options) { widthDp, heightDp ->
            buildStandardViews(
                context = context,
                widthDp = widthDp,
                heightDp = heightDp,
                defaultPreset = defaultPreset,
                snapshot = snapshot,
                visualStyle = visualStyle,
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
        val visualStyle = readVisualStyle(widgetData)
        for (appWidgetId in appWidgetIds) {
            val options = appWidgetManager.getAppWidgetOptions(appWidgetId)
            val views = buildResponsiveRemoteViews(options) { _, heightDp ->
                buildHourlyViews(
                    context = context,
                    heightDp = heightDp,
                    snapshot = snapshot,
                    visualStyle = visualStyle,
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
        val visualStyle = readVisualStyle(widgetData)
        val views = buildResponsiveRemoteViews(options) { _, heightDp ->
            buildHourlyViews(
                context = context,
                heightDp = heightDp,
                snapshot = snapshot,
                visualStyle = visualStyle,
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
        val market = parseMarketSnapshot(widgetData.getString(MARKET_SNAPSHOT_KEY, null))
        val visualStyle = readVisualStyle(widgetData)
        for (appWidgetId in appWidgetIds) {
            val options = appWidgetManager.getAppWidgetOptions(appWidgetId)
            val views = buildResponsiveRemoteViews(options) { _, heightDp ->
                buildMarketViews(
                    context = context,
                    heightDp = heightDp,
                    market = market,
                    visualStyle = visualStyle,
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
        val market = parseMarketSnapshot(widgetData.getString(MARKET_SNAPSHOT_KEY, null))
        val visualStyle = readVisualStyle(widgetData)
        val views = buildResponsiveRemoteViews(options) { _, heightDp ->
            buildMarketViews(
                context = context,
                heightDp = heightDp,
                market = market,
                visualStyle = visualStyle,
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
        val visualStyle = readVisualStyle(widgetData)
        for (appWidgetId in appWidgetIds) {
            val page = readCarouselPage(widgetData, appWidgetId)
            val options = appWidgetManager.getAppWidgetOptions(appWidgetId)
            val views = buildResponsiveRemoteViews(options) { _, heightDp ->
                buildCarouselViews(
                    context = context,
                    appWidgetId = appWidgetId,
                    activePage = page,
                    heightDp = heightDp,
                    snapshot = snapshot,
                    market = market,
                    visualStyle = visualStyle,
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
        val visualStyle = readVisualStyle(widgetData)
        val page = (forcedPage ?: readCarouselPage(widgetData, appWidgetId))
            .coerceIn(0, CAROUSEL_PAGE_COUNT - 1)
        val views = buildResponsiveRemoteViews(options) { _, heightDp ->
            buildCarouselViews(
                context = context,
                appWidgetId = appWidgetId,
                activePage = page,
                heightDp = heightDp,
                snapshot = snapshot,
                market = market,
                visualStyle = visualStyle,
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
            widthDp < 215f || heightDp < 95f -> R.layout.widget_compact_2x2
            heightDp >= 175f && widthDp >= 230f -> R.layout.widget_large_4x3
            widthDp >= 310f -> R.layout.widget_wide_5x2
            else -> R.layout.widget_expanded_4x2
        }
    }

    private fun buildStandardViews(
        context: Context,
        widthDp: Float,
        heightDp: Float,
        defaultPreset: PresetLayout,
        snapshot: WidgetSnapshotPayload,
        visualStyle: String,
    ): RemoteViews {
        val layoutRes = resolveStandardLayoutRes(widthDp, heightDp, defaultPreset)
        val views = RemoteViews(context.packageName, layoutRes)

        val isReady = snapshot.status == "ready"
        val isLoggedOut = snapshot.status == "loggedOut"
        val isStaleOrOffline = snapshot.status == "stale" || snapshot.isOffline
        val constrainedHeight = heightDp > 0f

        applyWidgetBackdrop(
            views = views,
            visualStyle = visualStyle,
            iconKey = snapshot.conditionIcon,
            solarPhase = snapshot.solarPhase,
            isMarket = false,
        )

        // Cabecalho comum a todos os layouts padrao
        views.setTextViewText(R.id.widget_location, snapshot.locationLabel)
        views.setImageViewResource(
            R.id.widget_status_dot,
            if (isReady) R.drawable.widget_dot_active else R.drawable.widget_dot_stale,
        )

        if (layoutRes != R.layout.widget_compact_2x2) {
            val pillText = when {
                isLoggedOut -> "Protegido"
                snapshot.status == "empty" -> "Sem cache"
                snapshot.isOffline -> "Offline"
                isStaleOrOffline -> "Cache"
                else -> snapshot.sourceLabel.ifEmpty { "Atualizado" }
            }
            views.setTextViewText(R.id.widget_source_pill, pillText)
            views.setInt(
                R.id.widget_source_pill,
                "setBackgroundResource",
                if (isReady) R.drawable.widget_pill_brand else R.drawable.widget_pill_stale,
            )
            views.setTextColor(
                R.id.widget_source_pill,
                ContextCompat.getColor(
                    context,
                    if (isReady) R.color.widget_brand_soft_text else R.color.widget_stale_text,
                ),
            )
        }

        // Bloco climatico principal
        views.setImageViewResource(R.id.widget_condition_icon, resolveWeatherIcon(snapshot.conditionIcon))
        views.setTextViewText(R.id.widget_temp, snapshot.tempDisplay)
        views.setTextViewText(R.id.widget_condition, snapshot.conditionText)

        if (layoutRes != R.layout.widget_compact_2x2) {
            val showHighLow = snapshot.highLowDisplay.isNotEmpty() &&
                !(layoutRes == R.layout.widget_expanded_4x2 && constrainedHeight && heightDp < 120f)
            views.setTextViewText(R.id.widget_high_low, snapshot.highLowDisplay)
            views.setViewVisibility(R.id.widget_high_low, if (showHighLow) View.VISIBLE else View.GONE)

            views.setTextViewText(R.id.widget_humidity, snapshot.humidityDisplay)
            views.setTextViewText(R.id.widget_wind, snapshot.windDisplay)
            views.setTextViewText(R.id.widget_rain, snapshot.rainDisplay)
            views.setTextViewText(R.id.widget_delta_t, snapshot.deltaTDisplay)
        }

        // Resumo de manejo e horario real (cores claras sobre cena escura)
        views.setTextViewText(R.id.widget_summary, snapshot.managementSummary)
        views.setTextViewText(R.id.widget_updated, snapshot.lastUpdatedLabel)

        val summaryColor = when (snapshot.managementTone) {
            "alert" -> COLOR_ALERT
            "caution" -> COLOR_CAUTION
            "good" -> COLOR_GOOD
            else -> COLOR_SOFT_LIGHT
        }
        views.setTextColor(R.id.widget_summary, summaryColor)

        // Controle fino de altura para evitar corte ao encolher
        var allowAlertBanner = true
        when (layoutRes) {
            R.layout.widget_compact_2x2 -> {
                val showFooterText = !constrainedHeight || heightDp >= 98f
                views.setViewVisibility(R.id.widget_summary, if (showFooterText) View.VISIBLE else View.GONE)
                allowAlertBanner = !constrainedHeight || heightDp >= 122f
            }

            R.layout.widget_expanded_4x2 -> {
                val showFooterRow = !constrainedHeight || heightDp >= 106f
                views.setViewVisibility(R.id.widget_footer_row, if (showFooterRow) View.VISIBLE else View.GONE)
                allowAlertBanner = !constrainedHeight || heightDp >= 134f
            }

            R.layout.widget_wide_5x2 -> {
                val showSummary = !constrainedHeight || heightDp >= 108f
                views.setViewVisibility(R.id.widget_summary, if (showSummary) View.VISIBLE else View.GONE)
                allowAlertBanner = !constrainedHeight || heightDp >= 108f
            }

            R.layout.widget_large_4x3 -> {
                // Secao semanal (5 dias) + cards de Irrigacao / Pulverizacao
                bindWeeklyStrip(
                    views = views,
                    weeklyItems = snapshot.weeklyItems,
                    labelIds = intArrayOf(
                        R.id.w_day_0_label,
                        R.id.w_day_1_label,
                        R.id.w_day_2_label,
                        R.id.w_day_3_label,
                        R.id.w_day_4_label,
                    ),
                    rainIds = intArrayOf(
                        R.id.w_day_0_rain,
                        R.id.w_day_1_rain,
                        R.id.w_day_2_rain,
                        R.id.w_day_3_rain,
                        R.id.w_day_4_rain,
                    ),
                    tempIds = intArrayOf(
                        R.id.w_day_0_temp,
                        R.id.w_day_1_temp,
                        R.id.w_day_2_temp,
                        R.id.w_day_3_temp,
                        R.id.w_day_4_temp,
                    ),
                )
                val emptyHint = if (snapshot.status == "empty") "Abra o app" else "—"
                views.setTextViewText(
                    R.id.widget_irrigation_text,
                    snapshot.irrigationWindow.ifBlank { emptyHint },
                )
                views.setTextViewText(
                    R.id.widget_spraying_text,
                    snapshot.sprayingWindow.ifBlank { emptyHint },
                )

                val showWeekly = !constrainedHeight || heightDp >= 220f
                val showManagement = !constrainedHeight || heightDp >= 182f
                val showSummary = !constrainedHeight || heightDp >= 265f
                allowAlertBanner = !constrainedHeight || heightDp >= 248f

                views.setViewVisibility(R.id.widget_weekly_section, if (showWeekly) View.VISIBLE else View.GONE)
                views.setViewVisibility(R.id.widget_management_section, if (showManagement) View.VISIBLE else View.GONE)
                views.setViewVisibility(R.id.widget_summary, if (showSummary) View.VISIBLE else View.GONE)
            }
        }

        // Banner de alerta oficial clicavel -> /alertas
        if (snapshot.activeAlertsCount > 0 && allowAlertBanner) {
            val alertLabel = if (snapshot.topAlertTitle.isNotEmpty()) {
                if (snapshot.activeAlertsCount > 1) {
                    "${snapshot.activeAlertsCount} alertas · ${snapshot.topAlertTitle}"
                } else {
                    snapshot.topAlertTitle
                }
            } else {
                "${snapshot.activeAlertsCount} alerta(s) ativo(s)"
            }
            views.setTextViewText(R.id.widget_alert_text, alertLabel)
            views.setViewVisibility(R.id.widget_alert_banner, View.VISIBLE)
            val alertsIntent = HomeWidgetLaunchIntent.getActivity(
                context,
                MainActivity::class.java,
                Uri.parse(snapshot.alertDeepLinkUri),
            )
            views.setOnClickPendingIntent(R.id.widget_alert_banner, alertsIntent)
        } else {
            views.setViewVisibility(R.id.widget_alert_banner, View.GONE)
        }

        // Deep link principal -> /hoje?location=<id>
        val launchIntent = HomeWidgetLaunchIntent.getActivity(
            context,
            MainActivity::class.java,
            Uri.parse(snapshot.deepLinkUri),
        )
        views.setOnClickPendingIntent(R.id.widget_root, launchIntent)

        // Botao atualizar -> callback interativo em background
        val refreshIntent = HomeWidgetBackgroundIntent.getBroadcast(
            context,
            Uri.parse(REFRESH_URI),
        )
        views.setOnClickPendingIntent(R.id.widget_refresh_btn, refreshIntent)

        return views
    }

    private fun buildHourlyViews(
        context: Context,
        heightDp: Float,
        snapshot: WidgetSnapshotPayload,
        visualStyle: String,
    ): RemoteViews {
        val views = RemoteViews(context.packageName, R.layout.widget_hourly_4x2)
        val isReady = snapshot.status == "ready"
        val showRain = heightDp <= 0f || heightDp >= 112f

        applyWidgetBackdrop(
            views = views,
            visualStyle = visualStyle,
            iconKey = snapshot.conditionIcon,
            solarPhase = snapshot.solarPhase,
            isMarket = false,
        )
        views.setImageViewResource(
            R.id.widget_status_dot,
            if (isReady) R.drawable.widget_dot_active else R.drawable.widget_dot_stale,
        )
        views.setTextViewText(
            R.id.widget_location,
            if (snapshot.status == "empty") "Próximas horas" else "${snapshot.locationLabel} · Horas",
        )
        views.setTextViewText(R.id.widget_updated, snapshot.lastUpdatedLabel)

        bindHourlyStrip(
            views = views,
            hourlyItems = snapshot.hourlyItems,
            showRain = showRain,
            labelIds = intArrayOf(
                R.id.h_0_label,
                R.id.h_1_label,
                R.id.h_2_label,
                R.id.h_3_label,
                R.id.h_4_label,
            ),
            iconIds = intArrayOf(
                R.id.h_0_icon,
                R.id.h_1_icon,
                R.id.h_2_icon,
                R.id.h_3_icon,
                R.id.h_4_icon,
            ),
            tempIds = intArrayOf(
                R.id.h_0_temp,
                R.id.h_1_temp,
                R.id.h_2_temp,
                R.id.h_3_temp,
                R.id.h_4_temp,
            ),
            rainIds = intArrayOf(
                R.id.h_0_rain,
                R.id.h_1_rain,
                R.id.h_2_rain,
                R.id.h_3_rain,
                R.id.h_4_rain,
            ),
        )

        val launchIntent = HomeWidgetLaunchIntent.getActivity(
            context,
            MainActivity::class.java,
            Uri.parse(snapshot.deepLinkUri),
        )
        views.setOnClickPendingIntent(R.id.widget_root, launchIntent)

        val refreshIntent = HomeWidgetBackgroundIntent.getBroadcast(
            context,
            Uri.parse(REFRESH_URI),
        )
        views.setOnClickPendingIntent(R.id.widget_refresh_btn, refreshIntent)
        return views
    }

    private fun buildMarketViews(
        context: Context,
        heightDp: Float,
        market: WidgetMarketPayload,
        visualStyle: String,
    ): RemoteViews {
        val views = RemoteViews(context.packageName, R.layout.widget_market_4x2)
        val showChange = heightDp <= 0f || heightDp >= 120f

        applyWidgetBackdrop(
            views = views,
            visualStyle = visualStyle,
            iconKey = "cloudSun",
            solarPhase = "day",
            isMarket = true,
        )

        views.setTextViewText(R.id.m_updated, market.lastUpdatedLabel)
        bindMarketGrid(
            views = views,
            items = market.items,
            showChange = showChange,
            labelIds = intArrayOf(R.id.m_0_label, R.id.m_1_label, R.id.m_2_label, R.id.m_3_label),
            priceIds = intArrayOf(R.id.m_0_price, R.id.m_1_price, R.id.m_2_price, R.id.m_3_price),
            changeIds = intArrayOf(R.id.m_0_change, R.id.m_1_change, R.id.m_2_change, R.id.m_3_change),
        )

        val launchIntent = HomeWidgetLaunchIntent.getActivity(
            context,
            MainActivity::class.java,
            Uri.parse(market.deepLinkUri),
        )
        views.setOnClickPendingIntent(R.id.widget_root, launchIntent)
        return views
    }

    private fun buildCarouselViews(
        context: Context,
        appWidgetId: Int,
        activePage: Int,
        heightDp: Float,
        snapshot: WidgetSnapshotPayload,
        market: WidgetMarketPayload,
        visualStyle: String,
    ): RemoteViews {
        val views = RemoteViews(context.packageName, R.layout.widget_carousel_4x2)
        val page = activePage.coerceIn(0, CAROUSEL_PAGE_COUNT - 1)
        val isReady = snapshot.status == "ready"
        val constrainedHeight = heightDp > 0f

        applyWidgetBackdrop(
            views = views,
            visualStyle = visualStyle,
            iconKey = snapshot.conditionIcon,
            solarPhase = snapshot.solarPhase,
            isMarket = page == 3,
        )

        views.setImageViewResource(
            R.id.widget_status_dot,
            if (page == 3 && !market.isOffline && market.items.isNotEmpty()) {
                R.drawable.widget_dot_active
            } else if (page != 3 && isReady) {
                R.drawable.widget_dot_active
            } else {
                R.drawable.widget_dot_stale
            },
        )
        views.setTextViewText(R.id.carousel_title, CAROUSEL_TITLES[page])

        // Visibilidade das 4 paginas
        val pageIds = intArrayOf(
            R.id.page_weather,
            R.id.page_hourly,
            R.id.page_management,
            R.id.page_market,
        )
        for (i in pageIds.indices) {
            views.setViewVisibility(pageIds[i], if (i == page) View.VISIBLE else View.GONE)
        }

        // 4 abas amplas (40dp) de toque direto na base (Clima | Horas | Manejo | Mercado)
        val tabIds = intArrayOf(
            R.id.carousel_tab_0,
            R.id.carousel_tab_1,
            R.id.carousel_tab_2,
            R.id.carousel_tab_3,
        )
        for (i in tabIds.indices) {
            views.setInt(
                tabIds[i],
                "setBackgroundResource",
                if (i == page) R.drawable.widget_tab_active else R.drawable.widget_tab_inactive,
            )
            views.setTextColor(tabIds[i], if (i == page) COLOR_WHITE else COLOR_SOFT_LIGHT)
            views.setOnClickPendingIntent(
                tabIds[i],
                buildCarouselSetPageIntent(context, appWidgetId, targetPage = i),
            )
        }

        // Pagina 0: Clima Atual + Semana
        views.setImageViewResource(R.id.widget_condition_icon, resolveWeatherIcon(snapshot.conditionIcon))
        views.setTextViewText(R.id.widget_temp, snapshot.tempDisplay)
        views.setTextViewText(R.id.widget_condition, snapshot.conditionText)
        views.setTextViewText(R.id.widget_high_low, snapshot.highLowDisplay)
        views.setViewVisibility(
            R.id.widget_high_low,
            if (snapshot.highLowDisplay.isNotEmpty()) View.VISIBLE else View.GONE,
        )
        views.setTextViewText(R.id.widget_rain, snapshot.rainDisplay)
        bindWeeklyStrip(
            views = views,
            weeklyItems = snapshot.weeklyItems,
            labelIds = intArrayOf(
                R.id.cw_0_label,
                R.id.cw_1_label,
                R.id.cw_2_label,
                R.id.cw_3_label,
                R.id.cw_4_label,
            ),
            rainIds = intArrayOf(
                R.id.cw_0_rain,
                R.id.cw_1_rain,
                R.id.cw_2_rain,
                R.id.cw_3_rain,
                R.id.cw_4_rain,
            ),
            tempIds = intArrayOf(
                R.id.cw_0_temp,
                R.id.cw_1_temp,
                R.id.cw_2_temp,
                R.id.cw_3_temp,
                R.id.cw_4_temp,
            ),
        )
        views.setViewVisibility(
            R.id.carousel_weekly_row,
            if (!constrainedHeight || heightDp >= 146f) View.VISIBLE else View.GONE,
        )

        // Pagina 1: Proximas Horas
        bindHourlyStrip(
            views = views,
            hourlyItems = snapshot.hourlyItems,
            showRain = !constrainedHeight || heightDp >= 132f,
            labelIds = intArrayOf(
                R.id.ch_0_label,
                R.id.ch_1_label,
                R.id.ch_2_label,
                R.id.ch_3_label,
                R.id.ch_4_label,
            ),
            iconIds = intArrayOf(
                R.id.ch_0_icon,
                R.id.ch_1_icon,
                R.id.ch_2_icon,
                R.id.ch_3_icon,
                R.id.ch_4_icon,
            ),
            tempIds = intArrayOf(
                R.id.ch_0_temp,
                R.id.ch_1_temp,
                R.id.ch_2_temp,
                R.id.ch_3_temp,
                R.id.ch_4_temp,
            ),
            rainIds = intArrayOf(
                R.id.ch_0_rain,
                R.id.ch_1_rain,
                R.id.ch_2_rain,
                R.id.ch_3_rain,
                R.id.ch_4_rain,
            ),
        )

        // Pagina 2: Manejo & Alertas
        val emptyHint = if (snapshot.status == "empty") "Abra o app" else "—"
        views.setTextViewText(R.id.cm_irrigation, snapshot.irrigationWindow.ifBlank { emptyHint })
        views.setTextViewText(R.id.cm_spraying, snapshot.sprayingWindow.ifBlank { emptyHint })
        views.setTextViewText(R.id.cm_summary, snapshot.managementSummary)
        views.setViewVisibility(
            R.id.cm_summary,
            if (!constrainedHeight || heightDp >= 142f) View.VISIBLE else View.GONE,
        )

        // Pagina 3: Mercado
        bindMarketGrid(
            views = views,
            items = market.items,
            showChange = !constrainedHeight || heightDp >= 144f,
            labelIds = intArrayOf(R.id.cmk_0_label, R.id.cmk_1_label, R.id.cmk_2_label, R.id.cmk_3_label),
            priceIds = intArrayOf(R.id.cmk_0_price, R.id.cmk_1_price, R.id.cmk_2_price, R.id.cmk_3_price),
            changeIds = intArrayOf(R.id.cmk_0_change, R.id.cmk_1_change, R.id.cmk_2_change, R.id.cmk_3_change),
        )

        // Rodape e deep link contextual (Mercado na pag. 3, Hoje nas demais)
        views.setTextViewText(
            R.id.widget_updated,
            if (page == 3) market.lastUpdatedLabel else snapshot.lastUpdatedLabel,
        )
        // Deep link contextual vinculado APENAS ao cabecalho ("Abrir ↗" e titulo)
        // para que toques nas 4 abas (40dp) ou proximos a elas NUNCA abram o app por engano.
        val deepLink = if (page == 3) market.deepLinkUri else snapshot.deepLinkUri
        val launchIntent = HomeWidgetLaunchIntent.getActivity(
            context,
            MainActivity::class.java,
            Uri.parse(deepLink),
        )
        views.setOnClickPendingIntent(R.id.carousel_open_btn, launchIntent)
        views.setOnClickPendingIntent(R.id.carousel_header_open, launchIntent)

        return views
    }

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
    // Helpers de vinculacao de listas
    // -------------------------------------------------------------------------

    private fun bindWeeklyStrip(
        views: RemoteViews,
        weeklyItems: List<WeeklyItemPayload>,
        labelIds: IntArray,
        rainIds: IntArray,
        tempIds: IntArray,
    ) {
        for (i in labelIds.indices) {
            val item = weeklyItems.getOrNull(i)
            if (item != null) {
                views.setTextViewText(labelIds[i], item.dayLabel.ifBlank { if (i == 0) "Hoje" else "--" })
                views.setTextViewText(rainIds[i], "${item.rainPct}%")
                views.setTextViewText(tempIds[i], item.minMaxDisplay.ifBlank { "--" })
            } else {
                views.setTextViewText(labelIds[i], if (i == 0) "Hoje" else "--")
                views.setTextViewText(rainIds[i], "--%")
                views.setTextViewText(tempIds[i], "--")
            }
        }
    }

    private fun bindHourlyStrip(
        views: RemoteViews,
        hourlyItems: List<HourlyItemPayload>,
        showRain: Boolean,
        labelIds: IntArray,
        iconIds: IntArray,
        tempIds: IntArray,
        rainIds: IntArray,
    ) {
        for (i in labelIds.indices) {
            val item = hourlyItems.getOrNull(i)
            if (item != null) {
                views.setTextViewText(labelIds[i], item.hourLabel.ifBlank { if (i == 0) "Agora" else "--" })
                views.setImageViewResource(iconIds[i], resolveWeatherIcon(item.icon))
                views.setTextViewText(tempIds[i], item.tempDisplay.ifBlank { "--" })
                views.setTextViewText(rainIds[i], "${item.rainPct}%")
            } else {
                views.setTextViewText(labelIds[i], if (i == 0) "Agora" else "--")
                views.setImageViewResource(iconIds[i], R.drawable.ic_widget_cloud_sun)
                views.setTextViewText(tempIds[i], "--")
                views.setTextViewText(rainIds[i], "--%")
            }
            views.setViewVisibility(rainIds[i], if (showRain) View.VISIBLE else View.GONE)
        }
    }

    private fun bindMarketGrid(
        views: RemoteViews,
        items: List<MarketItemPayload>,
        showChange: Boolean,
        labelIds: IntArray,
        priceIds: IntArray,
        changeIds: IntArray,
    ) {
        for (i in labelIds.indices) {
            val item = items.getOrNull(i)
            if (item != null) {
                views.setTextViewText(labelIds[i], item.label)
                views.setTextViewText(priceIds[i], item.priceDisplay)
                val hasChange = showChange && item.changeDisplay.isNotBlank()
                views.setTextViewText(changeIds[i], item.changeDisplay)
                views.setTextColor(changeIds[i], if (item.isDown) COLOR_ALERT else COLOR_GOOD)
                views.setViewVisibility(changeIds[i], if (hasChange) View.VISIBLE else View.GONE)
            } else {
                views.setTextViewText(labelIds[i], DEFAULT_MARKET_LABELS[i])
                views.setTextViewText(priceIds[i], "--")
                views.setTextViewText(changeIds[i], "")
                views.setViewVisibility(changeIds[i], View.GONE)
            }
        }
    }

    private fun readVisualStyle(widgetData: SharedPreferences): String {
        return when (widgetData.getString(WIDGET_STYLE_KEY, STYLE_TRADITIONAL)) {
            STYLE_ATMOSPHERIC -> STYLE_ATMOSPHERIC
            STYLE_NEUTRAL -> STYLE_NEUTRAL
            else -> STYLE_TRADITIONAL
        }
    }

    /**
     * Aplica o estilo visual escolhido nas Preferencias (OS-2026-03):
     * - `traditional` (padrao): gradientes climaticos limpos estilo Apple Weather, contraste AAA;
     * - `atmospheric`: quadros estaticos limpos do motor atmosferico sem costura `atan2`;
     * - `neutral`: cartao grafite minimalista sobrio para qualquer papel de parede.
     */
    private fun applyWidgetBackdrop(
        views: RemoteViews,
        visualStyle: String,
        iconKey: String,
        solarPhase: String,
        isMarket: Boolean,
    ) {
        when (visualStyle) {
            STYLE_NEUTRAL -> {
                views.setInt(R.id.widget_bg_image, "setBackgroundResource", R.drawable.widget_neutral_dark)
                views.setImageViewResource(R.id.widget_bg_image, android.R.color.transparent)
            }
            STYLE_ATMOSPHERIC -> {
                if (isMarket) {
                    views.setInt(R.id.widget_bg_image, "setBackgroundResource", R.drawable.widget_trad_market)
                    views.setImageViewResource(R.id.widget_bg_image, android.R.color.transparent)
                } else {
                    views.setInt(R.id.widget_bg_image, "setBackgroundResource", 0)
                    views.setImageViewResource(
                        R.id.widget_bg_image,
                        resolveAtmosphereBackdrop(iconKey, solarPhase),
                    )
                }
            }
            else -> {
                val gradRes = if (isMarket) {
                    R.drawable.widget_trad_market
                } else {
                    resolveTraditionalBackdrop(iconKey, solarPhase)
                }
                views.setInt(R.id.widget_bg_image, "setBackgroundResource", gradRes)
                views.setImageViewResource(R.id.widget_bg_image, android.R.color.transparent)
            }
        }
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

    /// Resolve o quadro estatico REAL capturado do motor atmosferico OS-2026-02
    /// (`WeatherSkyBackground`), garantindo fundo visual identico ao aplicativo.
    private fun resolveAtmosphereBackdrop(iconKey: String, solarPhase: String): Int {
        val phase = solarPhase.ifBlank {
            if (iconKey == "moon" || iconKey == "cloudMoon") "night" else "day"
        }
        if (iconKey == "storm") {
            return if (phase == "dawn" || phase == "dusk") {
                R.drawable.widget_bg_atmo_dusk_storm
            } else {
                R.drawable.widget_bg_atmo_storm
            }
        }
        if (iconKey == "rain") return R.drawable.widget_bg_atmo_rain
        if (iconKey == "fog") return R.drawable.widget_bg_atmo_fog
        if (phase == "night" || iconKey == "moon" || iconKey == "cloudMoon") {
            return if (iconKey == "moon") {
                R.drawable.widget_bg_atmo_night
            } else {
                R.drawable.widget_bg_atmo_night_cloud
            }
        }
        if (iconKey == "cloud") return R.drawable.widget_bg_atmo_cloudy
        if (phase == "dawn") return R.drawable.widget_bg_atmo_dawn
        if (phase == "dusk") return R.drawable.widget_bg_atmo_dusk
        return when (iconKey) {
            "sun" -> R.drawable.widget_bg_atmo_sun
            "cloudSun" -> R.drawable.widget_bg_atmo_cloud_sun
            else -> R.drawable.widget_bg_atmo_cloud_sun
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
                            rainPct = obj.optInt("rainPct", 0).coerceIn(0, 100),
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
                            rainPct = obj.optInt("rainPct", 0).coerceIn(0, 100),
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

    private data class HourlyItemPayload(
        val hourLabel: String,
        val tempDisplay: String,
        val rainPct: Int,
        val icon: String,
    )

    private data class WeeklyItemPayload(
        val dayLabel: String,
        val minMaxDisplay: String,
        val rainPct: Int,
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
