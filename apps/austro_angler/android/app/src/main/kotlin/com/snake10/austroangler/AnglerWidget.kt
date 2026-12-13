package com.snake10.austroangler

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider

/** Startbildschirm-Widget „Beißzeit heute“: Beißindex und Wetter am Heimatort.
 *  Die Daten schreibt die App (lib/services/hintergrund.dart) beim Start, beim
 *  Laden der Heute-Seite und wenn der Schalter `widget` freigegeben wird. */
class AnglerWidget : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        appWidgetIds.forEach { id ->
            val views = RemoteViews(context.packageName, R.layout.angler_widget).apply {
                setTextViewText(R.id.widget_titel, widgetData.getString("titel", "🎣 Austro Angler"))
                setTextViewText(R.id.widget_text, widgetData.getString("text", "App öffnen, um Beißzeit und Wetter zu laden."))
                setTextViewText(R.id.widget_stand, widgetData.getString("stand", ""))
                setOnClickPendingIntent(
                    R.id.widget_wurzel,
                    HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java),
                )
            }
            appWidgetManager.updateAppWidget(id, views)
        }
    }
}
