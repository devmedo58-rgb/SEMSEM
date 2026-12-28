package com.semsema.chat

import android.Manifest
import android.app.Activity
import android.app.AlertDialog
import android.widget.Toast
import android.content.pm.PackageManager
import android.os.Build
import android.os.Bundle
import android.window.OnBackInvokedCallback
import android.window.OnBackInvokedDispatcher
import android.webkit.PermissionRequest
import android.webkit.WebChromeClient
import android.webkit.WebSettings
import android.webkit.WebView
import android.view.View
import android.view.ViewGroup
import android.widget.FrameLayout
import android.webkit.WebViewClient
import android.webkit.JavascriptInterface
import android.content.Intent
import android.net.Uri
import android.webkit.ValueCallback
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat

class BackgroundAudioBridge(private val activity: Activity) {
    @JavascriptInterface
    fun start() {
        val intent = Intent(activity, RoomAudioService::class.java).setAction(RoomAudioService.ACTION_START)
        androidx.core.content.ContextCompat.startForegroundService(activity, intent)
    }
    @JavascriptInterface
    fun stop() {
        activity.stopService(Intent(activity, RoomAudioService::class.java))
    }
}

class MainActivity : Activity() {
    private lateinit var webView: WebView
    private lateinit var updateController: AppUpdateController
    private var pendingWebPermission: PermissionRequest? = null
    private var pendingWebResources: Array<String> = emptyArray()
    private var fileChooserCallback: ValueCallback<Array<Uri>>? = null
    private val fileChooserRequestCode = 43
    private var edgeBackCallback: OnBackInvokedCallback? = null
    private var backPressCount = 0
    private val backPressHandler = android.os.Handler(android.os.Looper.getMainLooper())
    private val resetBackPress = Runnable { backPressCount = 0 }
    private val appUrl = "https://devmedo58-rgb.github.io/SEMSEM/?app_build=1.2.4-27"

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        webView = WebView(this)
        webView.setLayerType(View.LAYER_TYPE_HARDWARE, null)
        webView.isVerticalScrollBarEnabled = false
        val root = FrameLayout(this)
        root.addView(webView, FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT))
        setContentView(root)
        updateController = AppUpdateController(this, root)

        // Android 13+ routes edge-swipe back through the predictive-back dispatcher.
        // Intercept it and ask the web homepage to minimize the room overlay first.
        if (Build.VERSION.SDK_INT >= 33) {
            edgeBackCallback = OnBackInvokedCallback { handleAppBack() }
            onBackInvokedDispatcher.registerOnBackInvokedCallback(
                OnBackInvokedDispatcher.PRIORITY_OVERLAY,
                edgeBackCallback!!
            )
        }

        webView.addJavascriptInterface(BackgroundAudioBridge(this), "SemsemBackgroundAudio")

        webView.settings.apply {
            javaScriptEnabled = true
            domStorageEnabled = true
            databaseEnabled = true
            mediaPlaybackRequiresUserGesture = false
            cacheMode = WebSettings.LOAD_DEFAULT
            loadsImagesAutomatically = true
            blockNetworkImage = false
            javaScriptCanOpenWindowsAutomatically = true
            setSupportMultipleWindows(false)
        }

        webView.webViewClient = WebViewClient()
        webView.webChromeClient = object : WebChromeClient() {
            override fun onShowFileChooser(
                webView: WebView?,
                filePathCallback: ValueCallback<Array<Uri>>?,
                fileChooserParams: FileChooserParams?
            ): Boolean {
                fileChooserCallback?.onReceiveValue(null)
                fileChooserCallback = filePathCallback
                val chooserIntent = try {
                    fileChooserParams?.createIntent() ?: Intent(Intent.ACTION_GET_CONTENT).apply {
                        type = "image/*"
                        addCategory(Intent.CATEGORY_OPENABLE)
                    }
                } catch (_: Exception) {
                    Intent(Intent.ACTION_GET_CONTENT).apply {
                        type = "image/*"
                        addCategory(Intent.CATEGORY_OPENABLE)
                    }
                }
                return try {
                    startActivityForResult(chooserIntent, fileChooserRequestCode)
                    true
                } catch (_: Exception) {
                    fileChooserCallback?.onReceiveValue(null)
                    fileChooserCallback = null
                    false
                }
            }

            override fun onPermissionRequest(request: PermissionRequest) {
                // Android requires WebView permission decisions to be made on the UI thread.
                runOnUiThread {
                    val origin = request.origin
                    if (origin.scheme != "https" || origin.host != "devmedo58-rgb.github.io") {
                        request.deny()
                        return@runOnUiThread
                    }

                    val wanted = request.resources.filter {
                        it == PermissionRequest.RESOURCE_AUDIO_CAPTURE ||
                        it == PermissionRequest.RESOURCE_VIDEO_CAPTURE
                    }.toTypedArray()

                    if (wanted.isEmpty()) {
                        request.deny()
                        return@runOnUiThread
                    }

                    val missing = mutableListOf<String>()
                    if (wanted.contains(PermissionRequest.RESOURCE_AUDIO_CAPTURE) &&
                        ContextCompat.checkSelfPermission(this@MainActivity, Manifest.permission.RECORD_AUDIO) != PackageManager.PERMISSION_GRANTED) {
                        missing.add(Manifest.permission.RECORD_AUDIO)
                    }
                    if (wanted.contains(PermissionRequest.RESOURCE_VIDEO_CAPTURE) &&
                        ContextCompat.checkSelfPermission(this@MainActivity, Manifest.permission.CAMERA) != PackageManager.PERMISSION_GRANTED) {
                        missing.add(Manifest.permission.CAMERA)
                    }

                    if (missing.isEmpty()) {
                        request.grant(wanted)
                    } else {
                        pendingWebPermission?.deny()
                        pendingWebPermission = request
                        pendingWebResources = wanted
                        ActivityCompat.requestPermissions(this@MainActivity, missing.toTypedArray(), 41)
                    }
                }
            }

            override fun onPermissionRequestCanceled(request: PermissionRequest) {
                runOnUiThread {
                    if (pendingWebPermission === request) {
                        pendingWebPermission = null
                        pendingWebResources = emptyArray()
                    }
                }
            }
        }

        if (savedInstanceState == null) webView.loadUrl(appUrl) else webView.restoreState(savedInstanceState)
        askNotificationPermission()
    }

    private fun askNotificationPermission() {
        if (Build.VERSION.SDK_INT >= 33 &&
            ContextCompat.checkSelfPermission(this, Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) {
            ActivityCompat.requestPermissions(this, arrayOf(Manifest.permission.POST_NOTIFICATIONS), 42)
        }
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == 41) {
            val request = pendingWebPermission
            val resources = pendingWebResources
            pendingWebPermission = null
            pendingWebResources = emptyArray()

            if (request != null) {
                val audioGranted = !resources.contains(PermissionRequest.RESOURCE_AUDIO_CAPTURE) ||
                    ContextCompat.checkSelfPermission(this, Manifest.permission.RECORD_AUDIO) == PackageManager.PERMISSION_GRANTED
                val cameraGranted = !resources.contains(PermissionRequest.RESOURCE_VIDEO_CAPTURE) ||
                    ContextCompat.checkSelfPermission(this, Manifest.permission.CAMERA) == PackageManager.PERMISSION_GRANTED

                if (audioGranted && cameraGranted) request.grant(resources) else request.deny()
            }
        }
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode == fileChooserRequestCode) {
            val callback = fileChooserCallback
            fileChooserCallback = null
            val results = if (resultCode == RESULT_OK) {
                WebChromeClient.FileChooserParams.parseResult(resultCode, data)
            } else null
            callback?.onReceiveValue(results)
            return
        }
        super.onActivityResult(requestCode, resultCode, data)
    }

    override fun onResume() {
        super.onResume()
        if (::updateController.isInitialized) updateController.onResume()
    }

    override fun onSaveInstanceState(outState: Bundle) {
        webView.saveState(outState)
        super.onSaveInstanceState(outState)
    }

    private fun handleAppBack() {
        if (!::webView.isInitialized) {
            finish()
            return
        }
        // Hide the room overlay while keeping its iframe and LiveKit session alive.
        webView.evaluateJavascript(
            "(function(){return !!(window.semsemaHandleAndroidBack && window.semsemaHandleAndroidBack()===true);})()"
        ) { handled ->
            if (handled == "true") return@evaluateJavascript
            backPressCount++
            backPressHandler.removeCallbacks(resetBackPress)
            if (backPressCount == 1) {
                Toast.makeText(this, "اضغط رجوع مرة أخرى لعرض خيارات الخروج", Toast.LENGTH_SHORT).show()
                backPressHandler.postDelayed(resetBackPress, 2200)
            } else {
                backPressCount = 0
                AlertDialog.Builder(this)
                    .setTitle("الخروج من التطبيق")
                    .setMessage("هل تريد الخروج من التطبيق؟")
                    .setNegativeButton("إلغاء") { dialog, _ -> dialog.dismiss() }
                    .setPositiveButton("خروج") { _, _ -> finish() }
                    .show()
            }
        }
    }

    @Deprecated("Deprecated in Java")
    override fun onBackPressed() {
        // Use room minimization for both modern and legacy Android back dispatch.
        handleAppBack()
    }

    override fun onDestroy() {
        if (::updateController.isInitialized) updateController.destroy()
        if (Build.VERSION.SDK_INT >= 33) {
            edgeBackCallback?.let { onBackInvokedDispatcher.unregisterOnBackInvokedCallback(it) }
            edgeBackCallback = null
        }
        pendingWebPermission?.deny()
        pendingWebPermission = null
        pendingWebResources = emptyArray()
        fileChooserCallback?.onReceiveValue(null)
        fileChooserCallback = null
        if (::webView.isInitialized) webView.destroy()
        super.onDestroy()
    }
}
