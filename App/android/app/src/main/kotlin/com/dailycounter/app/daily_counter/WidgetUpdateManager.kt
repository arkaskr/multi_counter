package com.dailycounter.app.daily_counter

import android.content.Context
import android.util.Log
import androidx.glance.appwidget.updateAll
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.launch
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock
import java.util.concurrent.atomic.AtomicBoolean

object WidgetUpdateManager {
    private const val TAG = "WidgetUpdateManager"
    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.IO)
    private val dbMutex = Mutex()
    private val isUpdating = AtomicBoolean(false)
    private val needsAnotherUpdate = AtomicBoolean(false)

    suspend fun incrementAndUpdateSync(context: Context) {
        val appContext = context.applicationContext ?: context
        val updated = dbMutex.withLock {
            CounterDatabaseHelper.getInstance(appContext).incrementToday()
        }
        if (updated) {
            MainActivity.notifyFlutterWidgetUpdated()
        }
        coalescedUpdateAll(appContext)
    }

    suspend fun refreshAndUpdateSync(context: Context) {
        val appContext = context.applicationContext ?: context
        coalescedUpdateAll(appContext)
        MainActivity.notifyFlutterWidgetRefreshed()
    }

    fun updateAll(context: Context?) {
        if (context == null) return
        val appContext = context.applicationContext ?: context
        scope.launch {
            coalescedUpdateAll(appContext)
        }
    }

    private suspend fun coalescedUpdateAll(appContext: Context) {
        needsAnotherUpdate.set(true)
        if (!isUpdating.compareAndSet(false, true)) {
            return
        }
        try {
            while (needsAnotherUpdate.getAndSet(false)) {
                try {
                    CounterWidget().updateAll(appContext)
                } catch (t: Throwable) {
                    Log.w(TAG, "Failed to update widget: ${t.message}")
                }
            }
        } finally {
            isUpdating.set(false)
            // Guard against a race right before isUpdating.set(false)
            if (needsAnotherUpdate.get() && isUpdating.compareAndSet(false, true)) {
                try {
                    while (needsAnotherUpdate.getAndSet(false)) {
                        try {
                            CounterWidget().updateAll(appContext)
                        } catch (t: Throwable) {
                            Log.w(TAG, "Failed to update widget: ${t.message}")
                        }
                    }
                } finally {
                    isUpdating.set(false)
                }
            }
        }
    }
}
