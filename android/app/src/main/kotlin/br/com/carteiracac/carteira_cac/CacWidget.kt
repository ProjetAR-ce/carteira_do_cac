package br.com.carteiracac.carteira_cac

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetPlugin

class CacWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        for (id in ids) {
            val views = RemoteViews(context.packageName, R.layout.cac_widget_layout)

            val weapons = HomeWidgetPlugin.getData(context).getInt("weapon_count", 0)
            val alerts = HomeWidgetPlugin.getData(context).getInt("alert_count", 0)
            val nextExpiry = HomeWidgetPlugin.getData(context).getString("next_expiry", "") ?: ""

            views.setTextViewText(R.id.widget_weapons_count, "$weapons arma${if (weapons != 1) "s" else ""}")

            if (alerts == 0) {
                views.setTextViewText(R.id.widget_alert_count, "Tudo em dia ✓")
                views.setTextColor(R.id.widget_alert_count, android.graphics.Color.parseColor("#2ECC71"))
            } else {
                views.setTextViewText(R.id.widget_alert_count, "$alerts doc${if (alerts != 1) "s" else ""} vencendo")
                views.setTextColor(R.id.widget_alert_count, android.graphics.Color.parseColor("#E67E22"))
            }

            views.setTextViewText(R.id.widget_next_expiry, nextExpiry)

            val habituality = HomeWidgetPlugin.getData(context).getInt("habituality_count", 0)
            val habitualityYear = HomeWidgetPlugin.getData(context).getInt("habituality_year", 0)
            if (habitualityYear > 0) {
                views.setTextViewText(
                    R.id.widget_habituality,
                    "🎯 $habituality habitualidade${if (habituality != 1) "s" else ""} em $habitualityYear"
                )
            } else {
                views.setTextViewText(R.id.widget_habituality, "")
            }

            manager.updateAppWidget(id, views)
        }
    }
}
