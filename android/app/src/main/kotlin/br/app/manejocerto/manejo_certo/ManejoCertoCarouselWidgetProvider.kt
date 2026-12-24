package br.app.manejocerto.manejo_certo

import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.os.Bundle
import es.antonborri.home_widget.HomeWidgetPlugin
import es.antonborri.home_widget.HomeWidgetProvider

class ManejoCertoCarouselWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        ManejoCertoWidgetRenderer.updateCarouselAll(
            context = context,
            appWidgetManager = appWidgetManager,
            appWidgetIds = appWidgetIds,
            widgetData = widgetData,
        )
    }

    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle,
    ) {
        super.onAppWidgetOptionsChanged(context, appWidgetManager, appWidgetId, newOptions)
        ManejoCertoWidgetRenderer.updateCarouselSingle(
            context = context,
            appWidgetManager = appWidgetManager,
            appWidgetId = appWidgetId,
            options = newOptions,
            widgetData = HomeWidgetPlugin.getData(context),
        )
    }

    override fun onReceive(context: Context, intent: Intent) {
        val action = intent.action
        if (action == ManejoCertoWidgetRenderer.ACTION_CAROUSEL_PREV ||
            action == ManejoCertoWidgetRenderer.ACTION_CAROUSEL_NEXT
        ) {
            val appWidgetId = intent.getIntExtra(
                AppWidgetManager.EXTRA_APPWIDGET_ID,
                AppWidgetManager.INVALID_APPWIDGET_ID,
            )
            if (appWidgetId != AppWidgetManager.INVALID_APPWIDGET_ID) {
                val manager = AppWidgetManager.getInstance(context)
                val validIds = manager.getAppWidgetIds(
                    ComponentName(context, ManejoCertoCarouselWidgetProvider::class.java),
                )
                if (validIds.contains(appWidgetId)) {
                    val delta = if (action == ManejoCertoWidgetRenderer.ACTION_CAROUSEL_NEXT) 1 else -1
                    ManejoCertoWidgetRenderer.stepCarouselPage(
                        context = context,
                        appWidgetManager = manager,
                        appWidgetId = appWidgetId,
                        widgetData = HomeWidgetPlugin.getData(context),
                        delta = delta,
                    )
                }
            }
            return
        }
        super.onReceive(context, intent)
    }

    override fun onDeleted(context: Context, appWidgetIds: IntArray) {
        super.onDeleted(context, appWidgetIds)
        ManejoCertoWidgetRenderer.clearCarouselPages(
            widgetData = HomeWidgetPlugin.getData(context),
            appWidgetIds = appWidgetIds,
        )
    }
}
