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
import android.util.Base64
import android.webkit.URLUtil
import android.content.MutableContextWrapper
import androidx.credentials.CredentialManager
import androidx.credentials.GetCredentialRequest
import androidx.credentials.exceptions.NoCredentialException
import androidx.credentials.ClearCredentialStateRequest
import com.google.android.libraries.identity.googleid.GetGoogleIdOption
import com.google.android.libraries.identity.googleid.GetSignInWithGoogleOption
import com.google.android.libraries.identity.googleid.GoogleIdTokenCredential
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.launch
import org.json.JSONObject
import java.security.MessageDigest
import java.security.SecureRandom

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

 
class NativeGoogleSignInBridge(private val activity: MainActivity) {
    @JavascriptInterface
    fun start() {
        activity.startNativeGoogleSignIn()
    }
    @JavascriptInterface
    fun clearState() {
        activity.clearNativeGoogleCredentialState()
    }
}

class MainActivity : Activity() {
    companion object {
        private const val WEB_GOOGLE_CLIENT_ID = "835353482312-2539d82l1tm3fdvlaghikbnmf4mq7r1i.apps.googleusercontent.com"
    }
    private lateinit var webView: WebView
    private val googleSignInScope = CoroutineScope(SupervisorJob() + Dispatchers.Main.immediate)
    private lateinit var updateController: AppUpdateController
    private var pendingWebPermission: PermissionRequest? = null
    private var pendingWebResources: Array<String> = emptyArray()
    private var fileChooserCallback: ValueCallback<Array<Uri>>? = null
    private val fileChooserRequestCode = 43
    private var edgeBackCallback: OnBackInvokedCallback? = null
    private var backPressCount = 0
    private val backPressHandler = android.os.Handler(android.os.Looper.getMainLooper())
    private val resetBackPress = Runnable { backPressCount = 0 }
    private val appUrl = "https://devmedo58-rgb.github.io/SEMSEM/?app_build=1.2.15-test-38-guest"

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

        webView.webViewClient = object : WebViewClient() {
            override fun shouldOverrideUrlLoading(view: WebView?, request: android.webkit.WebResourceRequest?): Boolean {
                val target = request?.url ?: return false
                if (target.scheme == "https" &&
                    target.host == "devmedo58-rgb.github.io" &&
                    target.path == "/SEMSEM/room.html") {
                    val previewUrl = Uri.parse("https://raw.githubusercontent.com/devmedo58-rgb/SEMSEM/android-test-apk-v2/room-preview-test.html")
                        .buildUpon()
                        .encodedQuery(target.encodedQuery)
                        .fragment(target.fragment)
                        .build()
                    view?.loadUrl(previewUrl.toString())
                    return true
                }
                return false
            }

            override fun onPageFinished(view: WebView?, url: String?) {
                super.onPageFinished(view, url)
                val page = Uri.parse(url ?: "")
                if (page.scheme == "https" && page.host == "devmedo58-rgb.github.io" &&
                    (page.path == "/SEMSEM/" || page.path == "/SEMSEM")) {
                    view?.evaluateJavascript("""
                        (function(){
                          var attempts=0;
                          function hideAccountScreen(){
                            var box=document.getElementById('authBox');
                            if(box){box.style.setProperty('display','none','important');box.setAttribute('aria-hidden','true');}
                            var style=document.getElementById('semsema-test-guest-mode');
                            if(!style){style=document.createElement('style');style.id='semsema-test-guest-mode';style.textContent='#authBox{display:none!important}';document.head.appendChild(style);}
                            window.openAuth=function(){hideAccountScreen();};
                            window.closeAuth=async function(){hideAccountScreen();};
                          }
                          async function startGuestMode(){
                            hideAccountScreen();
                            var client=(typeof supabaseClient!=='undefined'?supabaseClient:window.supabaseClient);
                            if(!client || !client.auth){
                              if(++attempts<40){setTimeout(startGuestMode,500);}
                              else console.error('SeMo guest mode: Supabase client did not initialize.');
                              return;
                            }
                            try{
                              var current=await client.auth.getSession();
                              if(current.data && current.data.session && !current.data.session.user.is_anonymous){
                                await client.auth.signOut();
                              }
                              var latest=await client.auth.getSession();
                              if(!latest.data || !latest.data.session){
                                var guest=await client.auth.signInAnonymously();
                                if(guest.error)throw guest.error;
                              }
                              hideAccountScreen();
                              console.log('SeMo test guest mode active.');
                              // The homepage initially requests rooms before anonymous auth is ready.
                              // Refresh the room list only after the guest session is established.
                              if(typeof window.loadPublicRoomsNow==='function'){
                                await window.loadPublicRoomsNow();
                              }else if(typeof window.loadPublicRooms==='function'){
                                window.loadPublicRooms();
                              }
                            }catch(error){
                              console.error('SeMo test guest mode could not start:',error);
                              hideAccountScreen();
                            }
                          }
                          startGuestMode();
                        })();
                    """.trimIndent(), null)
                }
            }
        }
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
                    if (origin.scheme != "https" || (origin.host != "devmedo58-rgb.github.io" && origin.host != "raw.githubusercontent.com")) {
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


    fun startNativeGoogleSignIn() {
        runOnUiThread {
            if (!::webView.isInitialized) return@runOnUiThread
            val page = Uri.parse(webView.url ?: "")
            if (page.scheme != "https" || page.host != "devmedo58-rgb.github.io" ||
                (page.path != "/SEMSEM/" && page.path != "/SEMSEM")) {
                sendNativeGoogleResult(JSONObject().put("status", "error").put("message", "صفحة تسجيل الدخول غير موثوقة."))
                return@runOnUiThread
            }

            googleSignInScope.launch {
                try {
                    val rawNonceBytes = ByteArray(32)
                    SecureRandom().nextBytes(rawNonceBytes)
                    val rawNonce = Base64.encodeToString(
                        rawNonceBytes,
                        Base64.URL_SAFE or Base64.NO_WRAP or Base64.NO_PADDING
                    )
                    val hashedBytes = MessageDigest.getInstance("SHA-256")
                        .digest(rawNonce.toByteArray(Charsets.UTF_8))
                    val hashedNonce = hashedBytes.joinToString("") { "%02x".format(it) }

                    val googleOption = GetGoogleIdOption.Builder()
                        .setFilterByAuthorizedAccounts(false)
                        .setAutoSelectEnabled(false)
                        .setServerClientId(WEB_GOOGLE_CLIENT_ID)
                        .setNonce(hashedNonce)
                        .build()

                    val request = GetCredentialRequest.Builder()
                        .addCredentialOption(googleOption)
                        .build()

                    val credentialManager = CredentialManager.create(this@MainActivity)
                    val result = try {
                        credentialManager.getCredential(
                            request = request,
                            context = MutableContextWrapper(this@MainActivity)
                        )
                    } catch (error: Exception) {
                        // Retry only when no credential exists or Google reports its known
                        // account reauthentication failure; do not retry a normal user cancel.
                        if (error !is NoCredentialException &&
                            error.message?.contains("[16] Account reauth failed") != true) throw error
                        // Retry with Google's explicit Sign in with Google button flow.
                        val buttonOption = GetSignInWithGoogleOption.Builder(WEB_GOOGLE_CLIENT_ID)
                            .setNonce(hashedNonce)
                            .build()
                        val buttonRequest = GetCredentialRequest.Builder()
                            .addCredentialOption(buttonOption)
                            .build()
                        credentialManager.getCredential(
                            request = buttonRequest,
                            context = MutableContextWrapper(this@MainActivity)
                        )
                    }
                    val googleCredential = GoogleIdTokenCredential.createFrom(result.credential.data)
                    sendNativeGoogleResult(
                        JSONObject()
                            .put("status", "success")
                            .put("idToken", googleCredential.idToken)
                            .put("nonce", rawNonce)
                    )
                } catch (error: Exception) {
                    val message = error.message?.take(240) ?: "لم نتمكن من اختيار حساب Google. حاول مرة أخرى."
                    sendNativeGoogleResult(JSONObject().put("status", "error").put("message", message))
                }
            }
        }
    }

    fun clearNativeGoogleCredentialState() {
        googleSignInScope.launch {
            try {
                CredentialManager.create(this@MainActivity)
                    .clearCredentialState(ClearCredentialStateRequest())
            } catch (_: Exception) {
                // Supabase sign-out should still complete if Google state cannot be cleared.
            }
        }
    }

    private fun sendNativeGoogleResult(payload: JSONObject) {
        if (!::webView.isInitialized) return
        val encoded = JSONObject.quote(payload.toString())
        webView.evaluateJavascript(
            "window.onNativeGoogleSignIn && window.onNativeGoogleSignIn($encoded);",
            null
        )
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
            backPressCount++
            backPressHandler.removeCallbacks(resetBackPress)
            if (backPressCount == 1) {
                Toast.makeText(this, "اضغط رجوع مرة أخرى لعرض خيارات الخروج", Toast.LENGTH_SHORT).show()
                backPressHandler.postDelayed(resetBackPress, 2200)
                return@evaluateJavascript
            }
            backPressCount = 0
            AlertDialog.Builder(this)
                .setTitle("الخروج من التطبيق")
                .setMessage("هل تريد الخروج من التطبيق؟")
                .setNegativeButton("إلغاء") { dialog, _ -> dialog.dismiss() }
                .setPositiveButton("خروج") { _, _ -> finish() }
                .show()
        }
    }

    @Deprecated("Deprecated in Java")
    override fun onBackPressed() {
        // Use room minimization for both modern and legacy Android back dispatch.
        handleAppBack()
    }

    override fun onDestroy() {
        googleSignInScope.cancel()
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
