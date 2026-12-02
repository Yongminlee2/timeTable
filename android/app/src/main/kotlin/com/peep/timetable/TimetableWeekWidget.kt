package com.peep.timetable

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.graphics.BitmapFactory
import android.widget.RemoteViews
import android.net.Uri
import es.antonborri.home_widget.HomeWidgetBackgroundIntent
import es.antonborri.home_widget.HomeWidgetProvider

class TimetableWeekWidget : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context, appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray, widgetData: SharedPreferences
    ) {
        // 마지막으로 그린 지 10분이 넘었으면 앱 코드를 깨워 새로 그리게 한다 (앱을 안 열어도 시간 따라 바뀜)
        val last = widgetData.getString("stamp", "0")?.toLongOrNull() ?: 0L
        if (System.currentTimeMillis() - last > 10 * 60 * 1000) {
            HomeWidgetBackgroundIntent.getBroadcast(context, Uri.parse("timetable://refresh")).send()
        }
        for (id in appWidgetIds) {
            val v = RemoteViews(context.packageName, R.layout.timetable_widget)
            // 앱이 그려 둔 카드 그림을 그대로 보여준다
            widgetData.getString("week", null)?.let { path ->
                BitmapFactory.decodeFile(path)?.let { v.setImageViewBitmap(R.id.w_card, it) }
            }
            val open = PendingIntent.getActivity(
                context, 0, Intent(context, MainActivity::class.java),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            v.setOnClickPendingIntent(R.id.w_root, open)
            appWidgetManager.updateAppWidget(id, v)
        }
    }
}