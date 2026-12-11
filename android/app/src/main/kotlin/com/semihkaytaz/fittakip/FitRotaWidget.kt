package com.semihkaytaz.fittakip

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.net.Uri
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetBackgroundIntent
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale

/** Ana ekran widget'ı: bugünkü kalori, su ve sıradaki antrenman. Veriyi uygulama yazar (lib/ana_ekran.dart). */
class FitRotaWidget : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        fun str(k: String): String? = widgetData.getString(k, null)
        fun num(k: String): Int = str(k)?.toIntOrNull() ?: 0
        val tr = Locale("tr", "TR")
        fun fmt(n: Int) = String.format(tr, "%,d", n)

        val today = SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Date())
        // Uygulama bugün hiç açılmadıysa dünkü sayılar yerine sıfırdan başla
        val fresh = str("w_date") == today
        val weekday = (Calendar.getInstance().get(Calendar.DAY_OF_WEEK) + 5) % 7 + 1 // 1 = Pazartesi

        for (id in appWidgetIds) {
            val v = RemoteViews(context.packageName, R.layout.fitrota_widget)
            v.setOnClickPendingIntent(R.id.widget_root, HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java))

            if (str("w_ok") != "1") {
                v.setTextViewText(R.id.widget_kcal, "FitRota'yı aç")
                v.setTextViewText(R.id.widget_kcal_sub, "Profilini oluşturunca günün özeti burada görünür")
                v.setViewVisibility(R.id.widget_water, View.GONE)
                v.setViewVisibility(R.id.widget_bar, View.GONE)
                v.setViewVisibility(R.id.widget_bar_over, View.GONE)
                v.setViewVisibility(R.id.widget_water_text, View.GONE)
                v.setViewVisibility(R.id.widget_next, View.GONE)
                appWidgetManager.updateAppWidget(id, v)
                continue
            }

            val kcal = if (fresh) num("w_kcal") else 0
            val goal = if (fresh) num("w_goal") else num("w_base")
            val su = if (fresh) num("w_su") else 0
            val suGoal = num("w_su_goal")
            val next = (if (fresh) str("w_next") else str("w_next_$weekday")) ?: ""
            val left = goal - kcal
            val gain = str("w_amac") == "al" // kilo alan için hedefi aşmak sorun değil
            val over = if (gain) kcal > goal * 1.25 else left < 0

            v.setViewVisibility(R.id.widget_water, View.VISIBLE)
            v.setViewVisibility(R.id.widget_water_text, View.VISIBLE)
            v.setViewVisibility(R.id.widget_next, if (next.isEmpty()) View.GONE else View.VISIBLE)
            v.setTextViewText(
                R.id.widget_kcal,
                when {
                    over -> "${fmt(-left)} kcal fazla"
                    gain && left <= 0 -> "Kalori hedefi tamam"
                    gain -> "${fmt(left)} kcal daha ye"
                    else -> "${fmt(left)} kcal kaldı"
                },
            )
            v.setTextViewText(R.id.widget_kcal_sub, "${fmt(kcal)} / ${fmt(goal)} kcal yendi")
            v.setViewVisibility(R.id.widget_bar, if (over) View.GONE else View.VISIBLE)
            v.setViewVisibility(R.id.widget_bar_over, if (over) View.VISIBLE else View.GONE)
            v.setProgressBar(R.id.widget_bar, 100, if (goal > 0) (kcal * 100 / goal).coerceIn(0, 100) else 0, false)
            v.setTextViewText(R.id.widget_water_text, "💧 $su / $suGoal bardak su" + if (suGoal in 1..su) " ✓" else "")
            v.setTextViewText(R.id.widget_next, "🏋️ $next")
            v.setOnClickPendingIntent(R.id.widget_water, HomeWidgetBackgroundIntent.getBroadcast(context, Uri.parse("fitrota://su")))
            appWidgetManager.updateAppWidget(id, v)
        }
    }
}
