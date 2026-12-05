package com.dn.fakegps

import android.app.AppOpsManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.Context
import android.location.Location
import android.location.LocationManager
import android.location.provider.ProviderProperties
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.Process
import android.os.SystemClock
import com.google.android.gms.location.LocationServices

/**
 * Mesin mock location — dipindah dari MainActivity apa adanya.
 *
 * Cara kerja (meniru contoh DN maps v1.7.0):
 *  1. LocationManager test provider untuk GPS_PROVIDER dan NETWORK_PROVIDER
 *     (addTestProvider + setTestProviderLocation), dikirim ulang tiap 1 detik
 *     supaya lokasi palsu tidak kedaluwarsa.
 *  2. FusedLocationProviderClient.setMockMode(true) + setMockLocation agar
 *     aplikasi yang memakai Fused Location ikut membaca lokasi palsu.
 *
 * Syarat: aplikasi harus dipilih sebagai "mock location app" di
 * Developer Options (izin ACCESS_MOCK_LOCATION).
 *
 * Dipakai oleh MainActivity (via MethodChannel), KeepRunningService
 * (notifikasi persisten) dan widget (teleport dari favorit).
 */
object MockEngine {

    /** Channel notifikasi yang dipakai semua notifikasi DN Maps. */
    const val CHANNEL_ID = "dn_maps"

    private const val UPDATE_INTERVAL_MS = 1000L
    private const val DEFAULT_ALTITUDE = 0.0
    private const val DEFAULT_ACCURACY = 3.0f

    private var appContext: Context? = null
    private var locationManager: LocationManager? = null
    private val handler = Handler(Looper.getMainLooper())

    /** Posisi palsu yang sedang aktif, null bila mock tidak jalan. */
    var currentLat: Double? = null
        private set
    var currentLng: Double? = null
        private set
    private var currentAlt: Double = DEFAULT_ALTITUDE
    private var currentAcc: Float = DEFAULT_ACCURACY

    private var running = false

    /** Apakah mock location sedang berjalan. */
    val isRunning: Boolean
        get() = running

    private val updateRunnable = object : Runnable {
        override fun run() {
            if (!running) return
            val lat = currentLat
            val lng = currentLng
            if (lat != null && lng != null) {
                pushMockLocation(lat, lng)
            }
            handler.postDelayed(this, UPDATE_INTERVAL_MS)
        }
    }

    /** Wajib dipanggil sekali (dari MainActivity) sebelum start(). */
    fun init(context: Context) {
        appContext = context.applicationContext
        locationManager =
            appContext!!.getSystemService(Context.LOCATION_SERVICE) as LocationManager
    }

    /** Cek apakah aplikasi ini sudah dipilih sebagai mock location app. */
    fun isMockLocationEnabled(): Boolean {
        val ctx = appContext ?: return false
        val appOps = ctx.getSystemService(Context.APP_OPS_SERVICE) as AppOpsManager
        return try {
            appOps.checkOpNoThrow(
                AppOpsManager.OPSTR_MOCK_LOCATION,
                Process.myUid(),
                ctx.packageName,
            ) == AppOpsManager.MODE_ALLOWED
        } catch (e: Exception) {
            false
        }
    }

    /**
     * Pasang lokasi palsu. [alt] dan [acc] opsional — default sama seperti
     * perilaku lama MainActivity (altitude 0.0, accuracy 3.0f).
     * Mengembalikan false bila belum dipilih sebagai mock location app.
     */
    fun start(lat: Double, lng: Double, alt: Double = DEFAULT_ALTITUDE, acc: Float = DEFAULT_ACCURACY): Boolean {
        val ctx = appContext ?: return false
        if (locationManager == null) init(ctx)
        if (!isMockLocationEnabled()) return false
        return try {
            currentLat = lat
            currentLng = lng
            currentAlt = alt
            currentAcc = acc
            addTestProvider(LocationManager.GPS_PROVIDER)
            addTestProvider(LocationManager.NETWORK_PROVIDER)
            pushMockLocation(lat, lng)
            if (!running) {
                running = true
                handler.post(updateRunnable)
            }
            true
        } catch (e: SecurityException) {
            false
        } catch (e: Exception) {
            false
        }
    }

    /** Geser posisi palsu yang sedang berjalan (tanpa restart timer). */
    fun updatePosition(lat: Double, lng: Double) {
        if (!running) return
        currentLat = lat
        currentLng = lng
        pushMockLocation(lat, lng)
    }

    /** Hentikan mock location dan kembalikan lokasi asli. */
    fun stop(): Boolean {
        running = false
        handler.removeCallbacks(updateRunnable)
        currentLat = null
        currentLng = null
        currentAlt = DEFAULT_ALTITUDE
        currentAcc = DEFAULT_ACCURACY
        return try {
            removeTestProvider(LocationManager.GPS_PROVIDER)
            removeTestProvider(LocationManager.NETWORK_PROVIDER)
            val ctx = appContext
            if (ctx != null) {
                LocationServices.getFusedLocationProviderClient(ctx).setMockMode(false)
            }
            true
        } catch (e: Exception) {
            false
        }
    }

    // ------------------------------------------------------------------
    // Notifikasi
    // ------------------------------------------------------------------

    /** Buat channel 'dn_maps' bila belum ada (no-op di bawah Android 8). */
    fun ensureNotificationChannel(context: Context) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager =
            context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (manager.getNotificationChannel(CHANNEL_ID) != null) return
        val channel = NotificationChannel(
            CHANNEL_ID,
            "DN Maps",
            NotificationManager.IMPORTANCE_DEFAULT,
        ).apply {
            description = "Notifikasi lokasi palsu DN Maps"
        }
        manager.createNotificationChannel(channel)
    }

    /** Tampilkan satu notifikasi biasa (id 2, supaya tidak bentrok dengan
     *  notifikasi persisten KeepRunningService yang memakai id 1). */
    fun notify(context: Context, title: String, body: String) {
        ensureNotificationChannel(context)
        val notification = buildNotification(context, title, body)
        val manager =
            context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        manager.notify(2, notification)
    }

    /** Bangun objek Notification untuk channel 'dn_maps'. */
    fun buildNotification(context: Context, title: String, body: String): Notification {
        ensureNotificationChannel(context)
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(context, CHANNEL_ID)
                .setContentTitle(title)
                .setContentText(body)
                .setSmallIcon(android.R.drawable.ic_menu_mylocation)
                .build()
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(context)
                .setContentTitle(title)
                .setContentText(body)
                .setSmallIcon(android.R.drawable.ic_menu_mylocation)
                .build()
        }
    }

    // ------------------------------------------------------------------
    // Internal: test provider + pengiriman lokasi
    // ------------------------------------------------------------------

    /**
     * Pasang test provider tanpa syarat (Revisi 8).
     *
     * Penjaga lama `if (lm.getProvider(provider) == null)` SALAH: di HP
     * asli provider GPS/Network selalu ada (yang asli), jadi
     * addTestProvider TIDAK PERNAH dipanggil dan setTestProviderEnabled
     * pada provider asli gagal → start() mengembalikan false.
     * Bila provider sudah ada sebagai test provider (mis. start()
     * sebelumnya yang tidak sempat di-stop), addTestProvider melempar
     * IllegalArgumentException — hapus dulu lalu pasang lagi.
     */
    private fun addTestProvider(provider: String) {
        val lm = locationManager ?: return
        try {
            addTestProviderRaw(lm, provider)
        } catch (e: IllegalArgumentException) {
            removeTestProvider(provider)
            addTestProviderRaw(lm, provider)
        }
        lm.setTestProviderEnabled(provider, true)
    }

    private fun addTestProviderRaw(lm: LocationManager, provider: String) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            lm.addTestProvider(
                provider,
                false, // requiresNetwork
                false, // requiresSatellite
                false, // requiresCell
                false, // hasMonetaryCost
                true,  // supportsAltitude
                true,  // supportsSpeed
                true,  // supportsBearing
                ProviderProperties.POWER_USAGE_LOW,
                ProviderProperties.ACCURACY_FINE,
            )
        } else {
            @Suppress("DEPRECATION")
            lm.addTestProvider(
                provider,
                false, // requiresNetwork
                false, // requiresSatellite
                false, // requiresCell
                false, // hasMonetaryCost
                true,  // supportsAltitude
                true,  // supportsSpeed
                true,  // supportsBearing
                0,     // powerRequirement
                1,     // accuracy
            )
        }
    }

    private fun removeTestProvider(provider: String) {
        val lm = locationManager ?: return
        try {
            if (lm.getProvider(provider) != null) {
                lm.setTestProviderEnabled(provider, false)
                lm.removeTestProvider(provider)
            }
        } catch (e: Exception) {
            // Provider sudah tidak ada / bukan test provider — abaikan.
        }
    }

    /** Kirim satu lokasi palsu ke test provider GPS+Network dan Fused. */
    private fun pushMockLocation(lat: Double, lng: Double) {
        val lm = locationManager ?: return
        val now = System.currentTimeMillis()
        val elapsed = SystemClock.elapsedRealtimeNanos()
        for (provider in listOf(
            LocationManager.GPS_PROVIDER,
            LocationManager.NETWORK_PROVIDER,
        )) {
            val loc = Location(provider).apply {
                latitude = lat
                longitude = lng
                altitude = currentAlt
                accuracy = currentAcc
                time = now
                elapsedRealtimeNanos = elapsed
            }
            try {
                lm.setTestProviderLocation(provider, loc)
            } catch (e: Exception) {
                // Provider belum siap — percobaan berikutnya akan mengulang.
            }
        }
        try {
            val fusedLoc = Location(LocationManager.GPS_PROVIDER).apply {
                latitude = lat
                longitude = lng
                altitude = currentAlt
                accuracy = currentAcc
                time = now
                elapsedRealtimeNanos = elapsed
            }
            val ctx = appContext ?: return
            val fused = LocationServices.getFusedLocationProviderClient(ctx)
            fused.setMockMode(true)
            fused.setMockLocation(fusedLoc)
        } catch (e: Exception) {
            // Fused mock gagal (mis. Play Services tidak tersedia) — test
            // provider di atas tetap jalan.
        }
    }
}
