package com.dn.fakegps

import android.app.Notification
import android.app.PendingIntent
import android.app.Service
import android.content.Intent
import android.os.Build
import android.os.IBinder

/**
 * Foreground service supaya lokasi palsu tetap terkirim walau aplikasi
 * di-background: proses tidak gampang di-kill sistem.
 *
 * Notifikasi persisten (id 1, channel 'dn_maps') dengan aksi "Berhenti"
 * yang membuka MainActivity dengan aksi STOP — MainActivity lalu memanggil
 * MockEngine.stop().
 *
 * onDestroy HANYA melepas foreground; MockEngine TIDAK dihentikan di sini —
 * mock hanya berhenti bila stopMockLocation dipanggil (dari Dart, widget,
 * atau aksi "Berhenti" di notifikasi).
 */
class KeepRunningService : Service() {

    companion object {
        private const val NOTIFICATION_ID = 1
        private const val REQUEST_CODE_STOP = 100
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        // Revisi 13: channel 'dn_maps' HARUS dibuat dulu — startForeground
        // dengan notifikasi yang channel-nya belum ada membuat aplikasi
        // force close ("Bad notification for startForeground: invalid
        // channel"). Crash ini baru muncul setelah perbaikan mock Revisi 8,
        // karena sebelumnya teleport selalu gagal sebelum sampai ke sini.
        MockEngine.ensureNotificationChannel(this)
        startForeground(NOTIFICATION_ID, buildNotification())
        return START_STICKY
    }

    override fun onDestroy() {
        // Lepas foreground saja — JANGAN MockEngine.stop() di sini.
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            stopForeground(STOP_FOREGROUND_REMOVE)
        } else {
            @Suppress("DEPRECATION")
            stopForeground(true)
        }
        super.onDestroy()
    }

    private fun buildNotification(): Notification {
        val lat = MockEngine.currentLat
        val lng = MockEngine.currentLng
        val body = if (lat != null && lng != null) {
            "Lokasi palsu aktif — $lat, $lng"
        } else {
            "Lokasi palsu aktif"
        }

        val stopIntent = Intent(this, MainActivity::class.java).apply {
            action = MainActivity.ACTION_STOP
            putExtra("action", MainActivity.ACTION_STOP)
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
        }
        val stopPendingIntent = PendingIntent.getActivity(
            this,
            REQUEST_CODE_STOP,
            stopIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        val openIntent = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
        }
        val openPendingIntent = PendingIntent.getActivity(
            this,
            0,
            openIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, MockEngine.CHANNEL_ID)
                .setContentTitle("DN Maps — Lokasi palsu aktif")
                .setContentText(body)
                .setSmallIcon(android.R.drawable.ic_menu_mylocation)
                .setContentIntent(openPendingIntent)
                .setOngoing(true)
                .addAction(
                    Notification.Action.Builder(
                        null,
                        "Berhenti",
                        stopPendingIntent,
                    ).build(),
                )
                .build()
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
                .setContentTitle("DN Maps — Lokasi palsu aktif")
                .setContentText(body)
                .setSmallIcon(android.R.drawable.ic_menu_mylocation)
                .setContentIntent(openPendingIntent)
                .setOngoing(true)
                .addAction(
                    android.R.drawable.ic_menu_close_clear_cancel,
                    "Berhenti",
                    stopPendingIntent,
                )
                .build()
        }
    }
}
