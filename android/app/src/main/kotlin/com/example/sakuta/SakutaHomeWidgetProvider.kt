package com.example.sakuta

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.graphics.Color
import android.net.Uri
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
                val spentCaption = widgetData.getString("spent_caption", "Terpakai Rp0 dari Rp35.000")
                    ?: "Terpakai Rp0 dari Rp35.000"
                val statusText = widgetData.getString("status_text", "Jatah harian aman")
                    ?: "Jatah harian aman"
                val daysText = widgetData.getString("days_text", "") ?: ""
                val progressPercent = widgetData.getInt("progress_percent", 0).coerceIn(0, 100)
                val isLow = widgetData.getBoolean("is_low", false)
                val isNegative = widgetData.getBoolean("is_negative", false)
                val showCash = widgetData.getBoolean("show_cash_button", true)
                val showMascot = widgetData.getBoolean("show_mascot", true)

                setTextViewText(R.id.widget_amount, remainingText)
                setTextColor(
                    R.id.widget_amount,
                    Color.parseColor(if (isNegative) "#C94A4A" else "#1C1C1E"),
                )
                setTextViewText(R.id.widget_spent_caption, spentCaption)
                setTextViewText(R.id.widget_status_text, statusText)
                setTextViewText(R.id.widget_days_text, daysText)
                setViewVisibility(
                    R.id.widget_days_text,
                    if (daysText.isNotEmpty()) View.VISIBLE else View.GONE,
                )

                // Swap warna progress bar & status dot (Sage Green vs Soft Coral).
                setProgressBar(R.id.widget_progress_safe, 100, progressPercent, false)
                setProgressBar(R.id.widget_progress_low, 100, progressPercent, false)
                setViewVisibility(R.id.widget_progress_safe, if (isLow) View.GONE else View.VISIBLE)
                setViewVisibility(R.id.widget_progress_low, if (isLow) View.VISIBLE else View.GONE)
                setImageViewResource(
                    R.id.widget_status_dot,
                    if (isLow) R.drawable.sakuta_status_dot_low else R.drawable.sakuta_status_dot_safe,
                )

                // Swap ekspresi maskot SakuTA.
                setViewVisibility(R.id.widget_mascot_icon, if (showMascot) View.VISIBLE else View.GONE)
                setImageViewResource(
                    R.id.widget_mascot_icon,
                    if (isLow) R.drawable.sakuta_mascot_worried else R.drawable.sakuta_mascot_happy,
                )

                // Tombol + Cash membuka bottom sheet Catat Tunai Cepat secara langsung.
                setViewVisibility(R.id.widget_add_cash, if (showCash) View.VISIBLE else View.GONE)

                val homeIntent = HomeWidgetLaunchIntent.getActivity(
                    context,
                    MainActivity::class.java,
                    Uri.parse("sakuta://home"),
                )
                val quickCashIntent = HomeWidgetLaunchIntent.getActivity(
                    context,
                    MainActivity::class.java,
                    Uri.parse("sakuta://quick-cash"),
                )
                setOnClickPendingIntent(R.id.widget_root, homeIntent)
                setOnClickPendingIntent(R.id.widget_add_cash, quickCashIntent)
            }
            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}
