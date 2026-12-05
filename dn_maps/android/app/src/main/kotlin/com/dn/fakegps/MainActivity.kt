package com.dn.fakegps

import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import org.json.JSONObject

/**
 * Platform channel untuk mock location.
 *
 * Channel: 'dn_fake_gps/mock_location'
 * Methods lama (perilaku sama seperti sebelumnya):
 *  - setMockLocation({lat, lng, alt?, acc?}) -> bool
 *  - stopMockLocation() -> bool
 *  - isMockLocationEnabled() -> bool
 *  - openDeveloperSettings() -> void
 * Methods baru:
 *  - notify({title, body}) -> void
 *  - startKeepRunning() / stopKeepRunning() -> void
 *  - isOverlayGranted() -> bool
 *  - openOverlaySettings() -> void
 *  - startJoystick() -> bool
 *  - stopJoystick() -> void
 *  - updateWidget({status, label}) -> void
 *  - getLaunchAction() -> {action, lat?, lng?, name?} | null (sekali baca)
 *
 * Seluruh logika mock location tinggal di [MockEngine]; activity ini hanya
 * delegasi + penanganan intent dari widget home screen / notifikasi.
 * Aksi widget (dan aksi "Berhenti" di notifikasi) juga ditangani langsung di
 * sini supaya tetap jalan walau Dart belum sempat memanggil getLaunchAction.
 */
class MainActivity : FlutterActivity() {

    companion object {
        const val CHANNEL = "dn_fake_gps/mock_location"

        /** Aksi intent dari widget home screen / notifikasi. */
        const val ACTION_TELEPORT = "com.dn.fakegps.TELEPORT"
        const val ACTION_STOP = "com.dn.fakegps.STOP"

        /**
         * BinaryMessenger Flutter, disimpan supaya FloatingJoystickService
         * bisa memanggil Dart (method 'joystickMove' / 'joystickEnd').
         * Null bila engine belum siap / sudah dihancurkan.
         */
        var messenger: BinaryMessenger? = null
            private set
    }

    /** Aksi launch (widget/notifikasi) yang belum dibaca Dart — sekali baca. */
    private var pendingLaunchAction: Map<String, Any?>? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // configureFlutterEngine sudah jalan di dalam super.onCreate, jadi
        // MockEngine.init sudah terpanggil.
        processLaunchIntent(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        // launchMode singleTop: intent widget yang datang saat aplikasi sudah
        // berjalan masuk lewat sini.
        setIntent(intent)
        processLaunchIntent(intent)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MockEngine.init(this)
        messenger = flutterEngine.dartExecutor.binaryMessenger
        MethodChannel(messenger!!, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "setMockLocation" -> {
                        val lat = call.argument<Double>("lat")
                        val lng = call.argument<Double>("lng")
                        if (lat == null || lng == null) {
                            result.error("BAD_ARGS", "lat/lng wajib diisi", null)
                        } else {
                            val alt = call.argument<Double>("alt") ?: 0.0
                            val acc = (call.argument<Double>("acc") ?: 3.0).toFloat()
                            result.success(MockEngine.start(lat, lng, alt, acc))
                        }
                    }
                    "stopMockLocation" -> result.success(MockEngine.stop())
                    "isMockLocationEnabled" -> result.success(MockEngine.isMockLocationEnabled())
                    "openDeveloperSettings" -> {
                        openDeveloperSettings()
                        result.success(null)
                    }
                    "notify" -> {
                        val title = call.argument<String>("title") ?: "DN Maps"
                        val body = call.argument<String>("body") ?: ""
                        MockEngine.notify(this, title, body)
                        result.success(null)
                    }
                    "startKeepRunning" -> {
                        startKeepRunning()
                        result.success(null)
                    }
                    "stopKeepRunning" -> {
                        stopKeepRunning()
                        result.success(null)
                    }
                    "isOverlayGranted" -> result.success(isOverlayGranted())
                    "openOverlaySettings" -> {
                        openOverlaySettings()
                        result.success(null)
                    }
                    "startJoystick" -> result.success(startJoystick())
                    "stopJoystick" -> {
                        stopJoystick()
                        result.success(null)
                    }
                    "updateWidget" -> {
                        val status = call.argument<String>("status")
                        val label = call.argument<String>("label")
                        updateWidget(status, label)
                        result.success(null)
                    }
                    "getLaunchAction" -> {
                        val action = pendingLaunchAction
                        pendingLaunchAction = null
                        result.success(action)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    // ------------------------------------------------------------------
    // Intent dari widget / notifikasi
    // ------------------------------------------------------------------

    private fun processLaunchIntent(intent: Intent?) {
        if (intent == null) return
        val action = intent.action ?: intent.getStringExtra("action") ?: return
        when (action) {
            ACTION_TELEPORT -> {
                val favorite = readWidgetFavorite()
                if (favorite != null) {
                    pendingLaunchAction = mapOf(
                        "action" to "teleport",
                        "lat" to favorite.lat,
                        "lng" to favorite.lng,
                        "name" to favorite.name,
                    )
                    // Langsung teleport di sisi native juga, supaya jalan
                    // walau Dart belum memanggil getLaunchAction.
                    MockEngine.start(favorite.lat, favorite.lng)
                }
            }
            ACTION_STOP -> {
                pendingLaunchAction = mapOf("action" to "stop")
                MockEngine.stop()
                stopKeepRunning()
            }
        }
    }

    /** Baca favorit widget dari SharedPreferences Flutter.
     *  Format JSON: {"name": ..., "lat": ..., "lng": ...} */
    private fun readWidgetFavorite(): Favorite? {
        return try {
            val prefs = getSharedPreferences(
                DnMapsWidgetProvider.PREFS_NAME,
                Context.MODE_PRIVATE,
            )
            val json = prefs.getString(DnMapsWidgetProvider.KEY_FAVORITE, null)
                ?: return null
            val obj = JSONObject(json)
            Favorite(
                name = obj.optString("name", ""),
                lat = obj.getDouble("lat"),
                lng = obj.getDouble("lng"),
            )
        } catch (e: Exception) {
            null
        }
    }

    private data class Favorite(val name: String, val lat: Double, val lng: Double)

    // ------------------------------------------------------------------
    // Helper: settings, service, overlay, widget
    // ------------------------------------------------------------------

    private fun openDeveloperSettings() {
        val intent = Intent(Settings.ACTION_APPLICATION_DEVELOPMENT_SETTINGS).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK
        }
        startActivity(intent)
    }

    private fun startKeepRunning() {
        val intent = Intent(this, KeepRunningService::class.java)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            startForegroundService(intent)
        } else {
            startService(intent)
        }
    }

    private fun stopKeepRunning() {
        stopService(Intent(this, KeepRunningService::class.java))
    }

    private fun isOverlayGranted(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return true
        return Settings.canDrawOverlays(this)
    }

    private fun openOverlaySettings() {
        val intent = Intent(
            Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
            Uri.parse("package:$packageName"),
        ).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK
        }
        startActivity(intent)
    }

    /** false bila overlay belum diizinkan; bila diizinkan, joystick jalan.
     *  Joystick adalah service biasa (bukan foreground), jadi startService
     *  biasa — dipanggil dari activity yang sedang foreground. */
    private fun startJoystick(): Boolean {
        if (!isOverlayGranted()) return false
        startService(Intent(this, FloatingJoystickService::class.java))
        return true
    }

    private fun stopJoystick() {
        stopService(Intent(this, FloatingJoystickService::class.java))
    }

    /** Update teks widget home screen (status + label favorit). */
    private fun updateWidget(status: String?, label: String?) {
        val views = DnMapsWidgetProvider.buildRemoteViews(
            this,
            status ?: "DN Maps",
            label ?: DnMapsWidgetProvider.readFavoriteName(this)
                ?: "Belum ada favorit",
        )
        val manager = AppWidgetManager.getInstance(this)
        manager.updateAppWidget(
            ComponentName(this, DnMapsWidgetProvider::class.java),
            views,
        )
    }
}
