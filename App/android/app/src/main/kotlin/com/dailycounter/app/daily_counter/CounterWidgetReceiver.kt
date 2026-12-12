package com.dailycounter.app.daily_counter

import android.content.Context
import android.content.Intent
import android.util.Log
import androidx.glance.appwidget.GlanceAppWidget
import androidx.glance.appwidget.GlanceAppWidgetReceiver
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.launch

class CounterWidgetReceiver : GlanceAppWidgetReceiver() {
    companion object {
        const val ACTION_INCREMENT = "com.dailycounter.app.daily_counter.ACTION_WIDGET_INCREMENT"
        const val ACTION_REFRESH = "com.dailycounter.app.daily_counter.ACTION_WIDGET_REFRESH"
        private val receiverScope = CoroutineScope(SupervisorJob() + Dispatchers.IO)
    }

    override val glanceAppWidget: GlanceAppWidget = CounterWidget()

    override fun onReceive(context: Context, intent: Intent) {
        val action = intent.action
        if (action == ACTION_INCREMENT || action == ACTION_REFRESH) {
            val pendingResult = goAsync()
            val appContext = context.applicationContext ?: context
            receiverScope.launch {
                try {
                    if (action == ACTION_INCREMENT) {
                        WidgetUpdateManager.incrementAndUpdateSync(appContext)
                    } else {
                        WidgetUpdateManager.refreshAndUpdateSync(appContext)
                    }
                } catch (t: Throwable) {
                    Log.e("CounterWidgetReceiver", "Error handling $action", t)
                } finally {
                    pendingResult.finish()
                }
            }
            return
        }

        super.onReceive(context, intent)
        try {
            if (action == Intent.ACTION_DATE_CHANGED ||
                action == Intent.ACTION_TIME_CHANGED ||
                action == Intent.ACTION_TIMEZONE_CHANGED ||
                action == Intent.ACTION_BOOT_COMPLETED
            ) {
                WidgetUpdateManager.updateAll(context)
            }
        } catch (t: Throwable) {
            t.printStackTrace()
        }
    }
}
