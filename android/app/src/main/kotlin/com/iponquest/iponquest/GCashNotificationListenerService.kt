package com.iponquest.iponquest

import android.app.Notification
import android.content.Context
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import org.json.JSONArray
import org.json.JSONObject

/**
 * Privacy-first on-device notification listener.
 * Strictly ignores every app except GCash (com.globe.gcash.android)
 * and only records raw notifications when the user has explicitly opted in.
 */
class GCashNotificationListenerService : NotificationListenerService() {

    companion object {
        const val PREFS_NAME = "iponquest_gcash_capture_prefs"
        const val KEY_ENABLED = "capture_enabled"
        const val KEY_QUEUE = "pending_raw_notifications"
        const val GCASH_PACKAGE = "com.globe.gcash.android"
        private const val MAX_QUEUE_SIZE = 100

        private val lock = Any()

        fun isCaptureEnabled(context: Context): Boolean {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            return prefs.getBoolean(KEY_ENABLED, false)
        }

        fun setCaptureEnabled(context: Context, enabled: Boolean) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            prefs.edit().putBoolean(KEY_ENABLED, enabled).apply()
        }

        fun drainCapturedNotifications(context: Context): List<Map<String, Any?>> {
            synchronized(lock) {
                val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                val raw = prefs.getString(KEY_QUEUE, null) ?: return emptyList()
                prefs.edit().remove(KEY_QUEUE).apply()

                val results = mutableListOf<Map<String, Any?>>()
                try {
                    val array = JSONArray(raw)
                    for (i in 0 until array.length()) {
                        val obj = array.optJSONObject(i) ?: continue
                        results.add(
                            mapOf(
                                "packageName" to obj.optString("packageName", ""),
                                "title" to obj.optString("title", ""),
                                "text" to obj.optString("text", ""),
                                "postTime" to obj.optLong("postTime", 0L),
                            )
                        )
                    }
                } catch (_: Exception) {
                    return emptyList()
                }
                return results
            }
        }
    }

    override fun onNotificationPosted(sbn: StatusBarNotification?) {
        if (sbn == null) return
        // Read ONLY GCash notifications; ignore all other apps immediately.
        if (sbn.packageName != GCASH_PACKAGE) return
        if (!isCaptureEnabled(applicationContext)) return

        val extras = sbn.notification?.extras ?: return
        val title = extras.getCharSequence(Notification.EXTRA_TITLE)?.toString()?.trim() ?: ""
        val bigText = extras.getCharSequence(Notification.EXTRA_BIG_TEXT)?.toString()?.trim()
        val normalText = extras.getCharSequence(Notification.EXTRA_TEXT)?.toString()?.trim()
        val body = if (!bigText.isNullOrEmpty()) bigText else (normalText ?: "")
        if (body.isEmpty()) return

        enqueueNotification(
            packageName = sbn.packageName,
            title = title,
            text = body,
            postTime = sbn.postTime,
        )
    }

    private fun enqueueNotification(
        packageName: String,
        title: String,
        text: String,
        postTime: Long,
    ) {
        synchronized(lock) {
            val prefs = applicationContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val existingRaw = prefs.getString(KEY_QUEUE, null)
            val array = try {
                if (existingRaw.isNullOrEmpty()) JSONArray() else JSONArray(existingRaw)
            } catch (_: Exception) {
                JSONArray()
            }

            val item = JSONObject().apply {
                put("packageName", packageName)
                put("title", title)
                put("text", text)
                put("postTime", postTime)
            }
            array.put(item)

            // Cap buffer size cleanly
            val trimmed = JSONArray()
            val start = (array.length() - MAX_QUEUE_SIZE).coerceAtLeast(0)
            for (i in start until array.length()) {
                trimmed.put(array.get(i))
            }

            prefs.edit().putString(KEY_QUEUE, trimmed.toString()).apply()
        }
    }
}
