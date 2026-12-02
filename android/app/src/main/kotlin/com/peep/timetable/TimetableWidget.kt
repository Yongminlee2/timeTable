package com.peep.timetable

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider

class TimetableWidget : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context, appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray, widgetData: SharedPreferences
    ) {
        for (id in appWidgetIds) {
            val v = RemoteViews(context.packageName, R.layout.timetable_widget)
            v.setTextViewText(R.id.w_head, widgetData.getString("head", "우리 시간표"))
            v.setTextViewText(R.id.w_msg, widgetData.getString("msg", ""))
            v.setTextViewText(R.id.w_lines, widgetData.getString("lines", "앱을 열어 일정을 넣어요"))
            val res = context.resources.getIdentifier("w_avatar" + widgetData.getInt("avatar", 0), "drawable", context.packageName)
            if (res != 0) v.setImageViewResource(R.id.w_img, res)
            val open = PendingIntent.getActivity(
                context, 0, Intent(context, MainActivity::class.java),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            v.setOnClickPendingIntent(R.id.w_root, open)
            appWidgetManager.updateAppWidget(id, v)
        }
    }
}