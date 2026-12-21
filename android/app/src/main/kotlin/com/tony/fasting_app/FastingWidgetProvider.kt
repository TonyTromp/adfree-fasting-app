package com.tony.fasting_app

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.os.SystemClock
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider

/**
 * Home-screen widget. Data is written from Dart via home_widget:
 *  - startMillis: epoch ms when the active fast started ("0" when idle)
 *  - goalHours:   goal length in hours
 *  - phaseStarts: comma-separated phase start hours, e.g. "0,4,8,12,16,24,48"
 *  - phaseTitles: "|"-separated phase titles, same order
 * The timer uses a native Chronometer, so it ticks without the app running.
 */
class FastingWidgetProvider : HomeWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences
    ) {
        val startMs = widgetData.getString("startMillis", "0")?.toLongOrNull() ?: 0L
        val goalHours = widgetData.getString("goalHours", "16")?.toIntOrNull() ?: 16
        val starts = (widgetData.getString("phaseStarts", "0,4,8,12,16,24,48") ?: "")
            .split(",").mapNotNull { it.trim().toDoubleOrNull() }
        val titles = (widgetData.getString("phaseTitles", "") ?: "").split("|")

        for (id in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.fasting_widget)
            val active = startMs > 0L

            if (active) {
                val elapsedMs = System.currentTimeMillis() - startMs
                val hours = elapsedMs / 3_600_000.0
                views.setViewVisibility(R.id.timer, View.VISIBLE)
                views.setViewVisibility(R.id.idle, View.GONE)
                views.setChronometer(
                    R.id.timer,
                    SystemClock.elapsedRealtime() - elapsedMs,
                    null,
                    true
                )

                var idx = 0
                for (i in starts.indices) if (hours >= starts[i]) idx = i
                val phase = titles.getOrNull(idx) ?: "Fasting"
                views.setTextViewText(R.id.phase, phase)

                val remainingH = goalHours - hours
                val sub = if (remainingH > 0)
                    "Goal ${goalHours}h · ${String.format("%.1f", remainingH)}h left"
                else
                    "Goal reached 🎉"
                views.setTextViewText(R.id.subtitle, sub)
            } else {
                views.setViewVisibility(R.id.timer, View.GONE)
                views.setViewVisibility(R.id.idle, View.VISIBLE)
                views.setTextViewText(R.id.phase, "No fast running")
                views.setTextViewText(R.id.subtitle, "Tap to start a ${goalHours}h fast")
            }

            val launch = context.packageManager.getLaunchIntentForPackage(context.packageName)
            if (launch != null) {
                val pi = PendingIntent.getActivity(
                    context, 0, launch,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                )
                views.setOnClickPendingIntent(R.id.root, pi)
            }

            appWidgetManager.updateAppWidget(id, views)
        }
    }
}
