package com.semsemachat.semo_room

import android.app.Service
import android.content.Intent
import android.graphics.BitmapFactory
import android.graphics.Color
import android.graphics.Outline
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.view.Gravity
import android.view.MotionEvent
import android.view.View
import android.view.ViewOutlineProvider
import android.view.WindowManager
import android.widget.ImageView
import java.net.HttpURLConnection
import java.net.URL
import kotlin.concurrent.thread
import kotlin.math.abs

class RoomBubbleService : Service() {
    companion object {
        const val ACTION_SHOW = "com.semsemachat.semo_room.action.SHOW_ROOM_BUBBLE"
        const val EXTRA_ROOM_TITLE = "room_title"
        const val EXTRA_IMAGE_URL = "image_url"
    }

    private var windowManager: WindowManager? = null
    private var bubble: ImageView? = null
    private var layoutParams: WindowManager.LayoutParams? = null
    private val mainHandler = Handler(Looper.getMainLooper())
    private var roomTitle = "SeMo Chat"
    private var imageUrl = ""

    override fun onCreate() {
        super.onCreate()
        windowManager = getSystemService(WINDOW_SERVICE) as WindowManager
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action != ACTION_SHOW) {
            removeBubble()
            stopSelf()
            return START_NOT_STICKY
        }
        roomTitle = intent.getStringExtra(EXTRA_ROOM_TITLE) ?: "SeMo Chat"
        imageUrl = intent.getStringExtra(EXTRA_IMAGE_URL) ?: ""
        showBubble()
        return START_STICKY
    }

    private fun showBubble() {
        if (bubble != null) {
            loadRoomImage()
            return
        }
        val size = (64 * resources.displayMetrics.density).toInt()
        val image = ImageView(this).apply {
            contentDescription = roomTitle
            scaleType = ImageView.ScaleType.CENTER_CROP
            background = GradientDrawable().apply {
                shape = GradientDrawable.OVAL
                setColor(Color.rgb(45, 27, 69))
                setStroke((2 * resources.displayMetrics.density).toInt(), Color.rgb(184, 135, 255))
            }
            clipToOutline = true
            outlineProvider = object : ViewOutlineProvider() {
                override fun getOutline(view: View, outline: Outline) {
                    outline.setOval(0, 0, view.width, view.height)
                }
            }
            setImageResource(android.R.drawable.ic_btn_speak_now)
            setColorFilter(Color.WHITE)
            elevation = 12f
        }
        @Suppress("DEPRECATION")
        val legacyType = WindowManager.LayoutParams.TYPE_PHONE
        val type = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
        } else {
            legacyType
        }
        val params = WindowManager.LayoutParams(
            size, size, type,
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
                WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN or
                WindowManager.LayoutParams.FLAG_LAYOUT_NO_LIMITS,
            android.graphics.PixelFormat.TRANSLUCENT
        ).apply {
            gravity = Gravity.TOP or Gravity.START
            x = (14 * resources.displayMetrics.density).toInt()
            y = (190 * resources.displayMetrics.density).toInt()
        }
        image.setOnTouchListener(object : View.OnTouchListener {
            private var startX = 0
            private var startY = 0
            private var downRawX = 0f
            private var downRawY = 0f
            private var moved = false

            override fun onTouch(view: View, event: MotionEvent): Boolean {
                when (event.action) {
                    MotionEvent.ACTION_DOWN -> {
                        startX = params.x
                        startY = params.y
                        downRawX = event.rawX
                        downRawY = event.rawY
                        moved = false
                        return true
                    }
                    MotionEvent.ACTION_MOVE -> {
                        val dx = (event.rawX - downRawX).toInt()
                        val dy = (event.rawY - downRawY).toInt()
                        if (abs(dx) > 5 || abs(dy) > 5) moved = true
                        params.x = (startX + dx).coerceAtLeast(0)
                        params.y = (startY + dy).coerceAtLeast(0)
                        try { windowManager?.updateViewLayout(view, params) } catch (_: Exception) {}
                        return true
                    }
                    MotionEvent.ACTION_UP -> {
                        if (!moved) restoreRoom()
                        return true
                    }
                }
                return true
            }
        })
        try {
            windowManager?.addView(image, params)
            bubble = image
            layoutParams = params
            loadRoomImage()
        } catch (_: Exception) {
            stopSelf()
        }
    }

    private fun loadRoomImage() {
        if (imageUrl.isBlank() || !(imageUrl.startsWith("https://") || imageUrl.startsWith("http://"))) return
        thread(name = "semo-room-bubble-image") {
            var connection: HttpURLConnection? = null
            try {
                connection = (URL(imageUrl).openConnection() as HttpURLConnection).apply {
                    connectTimeout = 5000
                    readTimeout = 5000
                    instanceFollowRedirects = true
                }
                connection.inputStream.use { input ->
                    val bitmap = BitmapFactory.decodeStream(input)
                    if (bitmap != null) mainHandler.post {
                        bubble?.let { view ->
                            view.setImageBitmap(bitmap)
                            view.clearColorFilter()
                        }
                    }
                }
            } catch (_: Exception) {
            } finally {
                connection?.disconnect()
            }
        }
    }

    private fun restoreRoom() {
        val launch = Intent(this, MainActivity::class.java).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP)
            putExtra("semo_restore_room", true)
        }
        removeBubble()
        try { startActivity(launch) } catch (_: Exception) {}
        stopSelf()
    }

    private fun removeBubble() {
        val current = bubble ?: return
        try { windowManager?.removeView(current) } catch (_: Exception) {}
        bubble = null
        layoutParams = null
    }

    override fun onDestroy() {
        removeBubble()
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null
}
