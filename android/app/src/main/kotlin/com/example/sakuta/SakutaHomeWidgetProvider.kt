package com.example.sakuta

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider

class SakutaHomeWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        for (appWidgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.sakuta_home_widget).apply {
                val remainingText = widgetData.getString("remaining_text", "Rp35.000") ?: "Rp35.000"
                val progressPercent = widgetData.getInt("progress_percent", 0)
                val showCash = widgetData.getBoolean("show_cash_button", true)
                val showMascot = widgetData.getBoolean("show_mascot", true)

                setTextViewText(R.id.widget_amount, remainingText)
                setProgressBar(R.id.widget_progress, 100, progressPercent, false)
                setViewVisibility(R.id.widget_add_cash, if (showCash) View.VISIBLE else View.GONE)
                setViewVisibility(R.id.widget_mascot_badge, if (showMascot) View.VISIBLE else View.GONE)

                val launchIntent = HomeWidgetLaunchIntent.getActivity(
                    context,
                    MainActivity::class.java,
                )
                setOnClickPendingIntent(R.id.widget_root, launchIntent)
                setOnClickPendingIntent(R.id.widget_add_cash, launchIntent)
            }
            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}
