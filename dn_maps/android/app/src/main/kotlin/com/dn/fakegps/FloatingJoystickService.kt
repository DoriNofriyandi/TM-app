package com.dn.fakegps

import android.app.Service
import android.content.Context
import android.content.Intent
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.os.Build
import android.os.IBinder
import android.util.TypedValue
import android.view.Gravity
import android.view.MotionEvent
import android.view.View
import android.view.WindowManager
import android.widget.LinearLayout
import android.widget.TextView
import io.flutter.plugin.common.MethodChannel
import kotlin.math.hypot
import kotlin.math.min

/**
 * Overlay joystick mengambang (WindowManager TYPE_APPLICATION_OVERLAY).
 *
 * Semua View dibuat programatik (Canvas/Paint), tanpa XML.
 * - Pad bundar: jari di dalam pad menggerakkan knob; dx,dy ternormalisasi
 *   ke [-1, 1] dikirim ke Dart via MethodChannel 'dn_fake_gps/mock_location'
 *   method 'joystickMove' {dx, dy}. dx positif = ke kanan (timur),
 *   dy positif = ke bawah (selatan, layar). Jari dilepas -> 'joystickEnd'.
 * - Baris atas: gagang seret (geser overlay ke mana saja) + tombol tutup
 *   kecil (X) untuk menghentikan service.
 *
 * Dihentikan dari MainActivity.stopJoystick() (atau tombol X).
 * Butuh izin overlay (Settings.canDrawOverlays) — dicek di MainActivity
 * sebelum service di-start.
 */
class FloatingJoystickService : Service() {

    private lateinit var windowManager: WindowManager
    private var overlayView: View? = null
    private var layoutParams: WindowManager.LayoutParams? = null

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        windowManager = getSystemService(Context.WINDOW_SERVICE) as WindowManager
        buildOverlay()
    }

    override fun onDestroy() {
        overlayView?.let { view ->
            try {
                windowManager.removeView(view)
            } catch (e: Exception) {
                // View sudah dilepas — abaikan.
            }
        }
        overlayView = null
        super.onDestroy()
    }

    // ------------------------------------------------------------------
    // Overlay
    // ------------------------------------------------------------------

    private fun buildOverlay() {
        val density = resources.displayMetrics.density
        val padSize = (160 * density).toInt()

        // --- Baris atas: gagang seret + tombol tutup.
        val handleBar = View(this).apply {
            layoutParams = LinearLayout.LayoutParams((64 * density).toInt(), (10 * density).toInt())
            setBackgroundColor(Color.parseColor("#FF00E5C0"))
        }
        val closeButton = TextView(this).apply {
            text = "✕"
            setTextColor(Color.WHITE)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 18f)
            gravity = Gravity.CENTER
            setBackgroundColor(Color.parseColor("#CC111111"))
            val size = (32 * density).toInt()
            layoutParams = LinearLayout.LayoutParams(size, size)
            setOnClickListener { stopSelf() }
        }
        val topRow = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            addView(handleBar)
            val spacer = View(this@FloatingJoystickService).apply {
                layoutParams = LinearLayout.LayoutParams(0, 1, 1f)
            }
            addView(spacer)
            addView(closeButton)
            setPadding(0, 0, 0, (6 * density).toInt())
        }

        // --- Pad joystick.
        val joystickView = JoystickView(this).apply {
            layoutParams = LinearLayout.LayoutParams(padSize, padSize)
        }

        val root = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER_HORIZONTAL
            setBackgroundColor(Color.TRANSPARENT)
            addView(topRow)
            addView(joystickView)
        }

        // --- Seret overlay lewat gagang.
        var dragStartX = 0f
        var dragStartY = 0f
        var paramsStartX = 0
        var paramsStartY = 0
        handleBar.setOnTouchListener { _, event ->
            val params = layoutParams ?: return@setOnTouchListener false
            when (event.action) {
                MotionEvent.ACTION_DOWN -> {
                    dragStartX = event.rawX
                    dragStartY = event.rawY
                    paramsStartX = params.x
                    paramsStartY = params.y
                    true
                }
                MotionEvent.ACTION_MOVE -> {
                    params.x = paramsStartX + (event.rawX - dragStartX).toInt()
                    params.y = paramsStartY + (event.rawY - dragStartY).toInt()
                    windowManager.updateViewLayout(root, params)
                    true
                }
                else -> false
            }
        }

        val type = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
        } else {
            @Suppress("DEPRECATION")
            WindowManager.LayoutParams.TYPE_PHONE
        }
        layoutParams = WindowManager.LayoutParams(
            WindowManager.LayoutParams.WRAP_CONTENT,
            WindowManager.LayoutParams.WRAP_CONTENT,
            type,
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE,
            android.graphics.PixelFormat.TRANSLUCENT,
        ).apply {
            gravity = Gravity.TOP or Gravity.START
            x = 100
            y = 300
        }

        overlayView = root
        windowManager.addView(root, layoutParams)
    }

    // ------------------------------------------------------------------
    // Kirim ke Dart
    // ------------------------------------------------------------------

    private fun sendToDart(method: String, args: Map<String, Any?>? = null) {
        val messenger = MainActivity.messenger ?: return
        try {
            MethodChannel(messenger, MainActivity.CHANNEL).invokeMethod(method, args)
        } catch (e: Exception) {
            // Engine tidak siap — abaikan, joystick tetap tampil.
        }
    }

    // ------------------------------------------------------------------
    // Pad joystick (gambar programatik)
    // ------------------------------------------------------------------

    private inner class JoystickView(context: Context) : View(context) {
        private val outerPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            style = Paint.Style.FILL
            color = Color.parseColor("#CC0B1220")
        }
        private val ringPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            style = Paint.Style.STROKE
            strokeWidth = 4f * resources.displayMetrics.density
            color = Color.parseColor("#FF00E5C0")
        }
        private val knobPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            style = Paint.Style.FILL
            color = Color.parseColor("#FF00E5C0")
        }

        private var knobDx = 0f
        private var knobDy = 0f

        override fun onDraw(canvas: Canvas) {
            val cx = width / 2f
            val cy = height / 2f
            val outerR = min(width, height) / 2f - ringPaint.strokeWidth
            val knobR = outerR / 3f
            canvas.drawCircle(cx, cy, outerR, outerPaint)
            canvas.drawCircle(cx, cy, outerR, ringPaint)
            canvas.drawCircle(cx + knobDx * outerR, cy + knobDy * outerR, knobR, knobPaint)
        }

        override fun onTouchEvent(event: MotionEvent): Boolean {
            val cx = width / 2f
            val cy = height / 2f
            val radius = min(width, height) / 2f
            when (event.action) {
                MotionEvent.ACTION_DOWN, MotionEvent.ACTION_MOVE -> {
                    var dx = (event.x - cx) / radius
                    var dy = (event.y - cy) / radius
                    val len = hypot(dx, dy)
                    if (len > 1f) {
                        dx /= len
                        dy /= len
                    }
                    knobDx = dx
                    knobDy = dy
                    invalidate()
                    sendToDart("joystickMove", mapOf("dx" to dx.toDouble(), "dy" to dy.toDouble()))
                    return true
                }
                MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> {
                    knobDx = 0f
                    knobDy = 0f
                    invalidate()
                    sendToDart("joystickEnd")
                    return true
                }
            }
            return super.onTouchEvent(event)
        }
    }
}
