package com.dailycounter.app.daily_counter

import android.content.Context
import android.util.Log
import androidx.glance.GlanceId
import androidx.glance.action.ActionParameters
import androidx.glance.appwidget.action.ActionCallback

class CounterWidgetAction : ActionCallback {
    override suspend fun onAction(
        context: Context,
        glanceId: GlanceId,
        parameters: ActionParameters
    ) {
        try {
            WidgetUpdateManager.incrementAndUpdateSync(context.applicationContext ?: context)
        } catch (t: Throwable) {
            Log.e("CounterWidgetAction", "Error processing widget action", t)
        }
    }
}

class CounterWidgetRefreshAction : ActionCallback {
    override suspend fun onAction(
        context: Context,
        glanceId: GlanceId,
        parameters: ActionParameters
    ) {
        try {
            WidgetUpdateManager.refreshAndUpdateSync(context.applicationContext ?: context)
        } catch (t: Throwable) {
            Log.e("CounterWidgetRefreshAction", "Error processing refresh action", t)
        }
    }
}

