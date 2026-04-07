package com.example.birthday_reminder

import android.appwidget.AppWidgetManager
import android.content.Context
import android.view.View
import es.antonborri.home_widget.HomeWidgetPlugin
import es.antonborri.home_widget.HomeWidgetProvider

class BirthdayReminderWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        HomeWidgetPlugin.updateWidget(context, appWidgetManager, appWidgetIds, R.layout.home_widget) { views, ctx, _ ->
            val line1 = HomeWidgetPlugin.getData(ctx, "line0", "") as String
            val line2 = HomeWidgetPlugin.getData(ctx, "line1", "") as String
            val line3 = HomeWidgetPlugin.getData(ctx, "line2", "") as String
            val empty = HomeWidgetPlugin.getData(ctx, "empty", "") as String
            val updatedAt = HomeWidgetPlugin.getData(ctx, "updatedAt", "") as String

            views.setTextViewText(R.id.widget_line1, line1)
            views.setTextViewText(R.id.widget_line2, line2)
            views.setTextViewText(R.id.widget_line3, line3)
            views.setTextViewText(R.id.widget_empty, empty)
            views.setTextViewText(R.id.widget_updated, if (updatedAt.isNotEmpty()) "Täzelenen: $updatedAt" else "")

            views.setViewVisibility(R.id.widget_line1, if (line1.isEmpty()) View.GONE else View.VISIBLE)
            views.setViewVisibility(R.id.widget_line2, if (line2.isEmpty()) View.GONE else View.VISIBLE)
            views.setViewVisibility(R.id.widget_line3, if (line3.isEmpty()) View.GONE else View.VISIBLE)
            views.setViewVisibility(R.id.widget_empty, if (empty.isEmpty()) View.GONE else View.VISIBLE)
        }
    }
}
