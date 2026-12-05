package com.dn.fakegps

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews
import org.json.JSONObject

/**
 * Widget home screen DN Maps (manual, tanpa package).
 *
 * Menampilkan status + nama favorit, dengan 2 tombol:
 *  - "Teleport": buka MainActivity dengan aksi TELEPORT — MainActivity
 *    membaca favorit dari SharedPreferences dan memasang lokasi palsu.
 *  - "Berhenti": buka MainActivity dengan aksi STOP — mock dihentikan.
 *
 * updatePeriodMillis = 0: widget tidak di-update berkala oleh sistem;
 * teksnya di-update dari Dart via MainActivity.updateWidget().
 */
class DnMapsWidgetProvider : AppWidgetProvider() {

    companion object {
        /** File SharedPreferences yang dipakai plugin shared_preferences. */
        const val PREFS_NAME = "FlutterSharedPreferences"

        /** Key favorit widget — JSON {"name": ..., "lat": ..., "lng": ...}. */
        const val KEY_FAVORITE = "flutter.widget_favorite"

        private const val REQUEST_CODE_TELEPORT = 200
        private const val REQUEST_CODE_STOP = 201

        /** Nama favorit saja (untuk teks widget). Null bila belum ada. */
        fun readFavoriteName(context: Context): String? {
            return try {
                val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                val json = prefs.getString(KEY_FAVORITE, null) ?: return null
                val name = JSONObject(json).optString("name", "")
                if (name.isBlank()) null else name
            } catch (e: Exception) {
                null
            }
        }

        private fun launchPendingIntent(
            context: Context,
            action: String,
            requestCode: Int,
        ): PendingIntent {
            val intent = Intent(context, MainActivity::class.java).apply {
                this.action = action
                putExtra("action", action)
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
            }
            return PendingIntent.getActivity(
                context,
                requestCode,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
        }

        /** Bangun tampilan widget; dipakai onUpdate dan MainActivity.updateWidget. */
        fun buildRemoteViews(
            context: Context,
            status: String,
            favoriteName: String,
        ): RemoteViews {
            return RemoteViews(context.packageName, R.layout.widget_dn_maps).apply {
                setTextViewText(R.id.widget_status, status)
                setTextViewText(R.id.widget_favorite, favoriteName)
                setOnClickPendingIntent(
                    R.id.widget_btn_teleport,
                    launchPendingIntent(context, MainActivity.ACTION_TELEPORT, REQUEST_CODE_TELEPORT),
                )
                setOnClickPendingIntent(
                    R.id.widget_btn_stop,
                    launchPendingIntent(context, MainActivity.ACTION_STOP, REQUEST_CODE_STOP),
                )
            }
        }

        /** Update semua instance widget sekaligus. */
        fun updateAllWidgets(context: Context, status: String, favoriteName: String) {
            val manager = AppWidgetManager.getInstance(context)
            manager.updateAppWidget(
                ComponentName(context, DnMapsWidgetProvider::class.java),
                buildRemoteViews(context, status, favoriteName),
            )
        }
    }

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
    ) {
        val favoriteName = readFavoriteName(context) ?: "Belum ada favorit"
        for (appWidgetId in appWidgetIds) {
            appWidgetManager.updateAppWidget(
                appWidgetId,
                buildRemoteViews(context, "DN Maps", favoriteName),
            )
        }
    }
}
