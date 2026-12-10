package uz.tartibchim.tartibchim

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider

/** Bosh ekran vidjeti: keyingi namoz, bugungi natija, streak. */
class TodayWidget : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        val now = System.currentTimeMillis()
        val today = java.text.SimpleDateFormat("yyyy-MM-dd", java.util.Locale.US).format(java.util.Date(now))
        val fresh = widgetData.getString("day", null) == today
        var next: String? = null
        for (e in (widgetData.getString("times", "") ?: "").split(";")) {
            val parts = e.split("=")
            if (parts.size != 2) continue
            val t = parts[1].toLongOrNull() ?: continue
            if (t > now) {
                val hm = java.text.SimpleDateFormat("HH:mm", java.util.Locale.US).format(java.util.Date(t))
                next = "${parts[0]} · $hm"
                break
            }
        }
        for (id in appWidgetIds) {
            val v = RemoteViews(context.packageName, R.layout.widget_today).apply {
                setTextViewText(R.id.w_next_label, widgetData.getString("next_label", "Keyingi namoz"))
                setTextViewText(R.id.w_next, next ?: "Ilovani oching")
                setTextViewText(R.id.w_score, if (fresh) widgetData.getString("score", "0%") else "0%")
                setTextViewText(R.id.w_line, if (fresh) widgetData.getString("line", "") else "Bugun hali boshlanmadi. Bismillah!")
                setOnClickPendingIntent(
                    R.id.w_root,
                    HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java),
                )
            }
            appWidgetManager.updateAppWidget(id, v)
        }
    }
}
