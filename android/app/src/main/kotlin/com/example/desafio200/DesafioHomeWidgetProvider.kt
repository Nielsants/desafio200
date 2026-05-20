package com.example.desafio200

import android.appwidget.AppWidgetManager
import android.content.Context
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider

class DesafioHomeWidgetProvider : HomeWidgetProvider() {
	override fun onUpdate(
		context: Context,
		appWidgetManager: AppWidgetManager,
		appWidgetIds: IntArray,
		widgetData: android.content.SharedPreferences,
	) {
		appWidgetIds.forEach { widgetId ->
			val views = RemoteViews(context.packageName, R.layout.desafio_home_widget)

			val nome = widgetData.getString("nome_desafio", "Desafio 200") ?: "Desafio 200"
			val progresso = widgetData.getString("progresso", "0/200") ?: "0/200"
			val valor = widgetData.getString("valor_total", "R$ 0,00") ?: "R$ 0,00"
			val percentual = widgetData.getString("percentual", "0%") ?: "0%"

			views.setTextViewText(R.id.tv_title, nome)
			views.setTextViewText(R.id.tv_progresso, "Progresso: $progresso")
			views.setTextViewText(R.id.tv_valor, "Total: $valor")
			views.setTextViewText(R.id.tv_percentual, percentual)

			appWidgetManager.updateAppWidget(widgetId, views)
		}
	}
}
