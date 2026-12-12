package com.tripku.travel_planner

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews

class CountdownWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        for (widgetId in appWidgetIds) {
            renderWidget(context, appWidgetManager, widgetId)
        }
    }

    companion object {
        fun updateAll(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(
                ComponentName(context, CountdownWidgetProvider::class.java)
            )
            for (id in ids) {
                renderWidget(context, manager, id)
            }
        }

        private fun renderWidget(
            context: Context,
            manager: AppWidgetManager,
            widgetId: Int
        ) {
            val prefs = context.getSharedPreferences(
                "FlutterSharedPreferences",
                Context.MODE_PRIVATE
            )
            val title = prefs.getString("flutter.next_trip_title", null)
            val dest = prefs.getString("flutter.next_trip_dest", null)
            val days = prefs.getLong("flutter.next_trip_days", -1L)

            val views = RemoteViews(context.packageName, R.layout.countdown_widget)
            if (title.isNullOrEmpty()) {
                views.setTextViewText(R.id.widget_title, "TripKu")
                views.setTextViewText(R.id.widget_subtitle, "Belum ada jadwal trip")
                views.setTextViewText(R.id.widget_days, "✈️")
            } else {
                views.setTextViewText(R.id.widget_title, title)
                views.setTextViewText(R.id.widget_subtitle, dest ?: "")
                val badge = when {
                    days <= 0L -> "Hari ini!"
                    else -> "H-$days"
                }
                views.setTextViewText(R.id.widget_days, badge)
            }

            val launchIntent = Intent(context, MainActivity::class.java)
            val pendingIntent = PendingIntent.getActivity(
                context,
                0,
                launchIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            views.setOnClickPendingIntent(R.id.widget_root, pendingIntent)
            manager.updateAppWidget(widgetId, views)
        }
    }
}
