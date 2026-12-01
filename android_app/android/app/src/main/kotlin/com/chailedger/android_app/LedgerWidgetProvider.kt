package com.chailedger.android_app

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.view.View
import android.widget.RemoteViews

class LedgerWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        for (appWidgetId in appWidgetIds) {
            updateAppWidget(context, appWidgetManager, appWidgetId)
        }
    }

    companion object {
        const val PREFS_NAME = "ledger_home_widget_prefs"
        const val EXTRA_WIDGET_ACTION = "widget_action"

        fun updateAllWidgets(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val componentName = ComponentName(context, LedgerWidgetProvider::class.java)
            val ids = manager.getAppWidgetIds(componentName)
            for (id in ids) {
                updateAppWidget(context, manager, id)
            }
        }

        private fun buildActionIntent(
            context: Context,
            requestCode: Int,
            action: String
        ): PendingIntent {
            val intent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
                putExtra(EXTRA_WIDGET_ACTION, action)
            }
            return PendingIntent.getActivity(
                context,
                requestCode,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
        }

        private fun updateAppWidget(
            context: Context,
            appWidgetManager: AppWidgetManager,
            appWidgetId: Int
        ) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val title = prefs.getString("title", "Ledger") ?: "Ledger"
            val subtitle = prefs.getString("subtitle", "Personal Khata") ?: "Personal Khata"
            val youllGet = prefs.getString("youllGet", "₹0.00") ?: "₹0.00"
            val youllGive = prefs.getString("youllGive", "₹0.00") ?: "₹0.00"
            val overdueCount = prefs.getInt("overdueCount", 0)
            val youllGetLabel = prefs.getString("youllGetLabel", "You'll get") ?: "You'll get"
            val youllGiveLabel = prefs.getString("youllGiveLabel", "Advance (Jama)") ?: "Advance (Jama)"
            val overdueLabel = prefs.getString("overdueLabel", "Overdue") ?: "Overdue"

            val views = RemoteViews(context.packageName, R.layout.ledger_widget)
            views.setTextViewText(R.id.widget_title, title)
            views.setTextViewText(R.id.widget_subtitle, subtitle)
            views.setTextViewText(R.id.widget_get_label, youllGetLabel)
            views.setTextViewText(R.id.widget_get_value, youllGet)
            views.setTextViewText(R.id.widget_give_label, youllGiveLabel)
            views.setTextViewText(R.id.widget_give_value, youllGive)

            if (overdueCount > 0) {
                views.setViewVisibility(R.id.widget_overdue, View.VISIBLE)
                views.setTextViewText(R.id.widget_overdue, "$overdueCount $overdueLabel")
            } else {
                views.setViewVisibility(R.id.widget_overdue, View.GONE)
            }

            views.setOnClickPendingIntent(R.id.widget_root, buildActionIntent(context, 0, "dashboard"))
            views.setOnClickPendingIntent(R.id.widget_btn_entry, buildActionIntent(context, 1, "add_entry"))
            views.setOnClickPendingIntent(R.id.widget_btn_voice, buildActionIntent(context, 2, "voice"))
            views.setOnClickPendingIntent(R.id.widget_btn_people, buildActionIntent(context, 3, "people"))

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}
