package com.semsemachat.semo_room

import androidx.credentials.CredentialManager
import androidx.credentials.ClearCredentialStateRequest
import androidx.credentials.GetCredentialRequest
import androidx.credentials.exceptions.NoCredentialException
import com.google.android.libraries.identity.googleid.GetGoogleIdOption
import com.google.android.libraries.identity.googleid.GetSignInWithGoogleOption
import com.google.android.libraries.identity.googleid.GoogleIdTokenCredential
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.launch
import java.security.MessageDigest
import java.security.SecureRandom
import android.util.Base64
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.content.ContextCompat

class MainActivity : FlutterActivity() {
    companion object {
        private const val CHANNEL = "semo/google_sign_in"
        private const val WEB_GOOGLE_CLIENT_ID =
            "835353482312-2539d82l1tm3fdvlaghikbnmf4mq7r1i.apps.googleusercontent.com"
    }

    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.Main.immediate)
    private lateinit var appUpdateController: AppUpdateController

    override fun onCreate(savedInstanceState: android.os.Bundle?) {
        super.onCreate(savedInstanceState)
        appUpdateController = AppUpdateController(this)
    }

    override fun onResume() {
        super.onResume()
        if (::appUpdateController.isInitialized) appUpdateController.onResume()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "semo/room_audio")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "start" -> {
                        try {
                            val intent = Intent(this, RoomAudioService::class.java)
                                .setAction(RoomAudioService.ACTION_START)
                            ContextCompat.startForegroundService(this, intent)
                            result.success(true)
                        } catch (error: Exception) {
                            result.error("ROOM_AUDIO_START_FAILED", error.message, null)
                        }
                    }
                    "stop" -> {
                        try {
                            stopService(Intent(this, RoomAudioService::class.java))
                            result.success(true)
                        } catch (error: Exception) {
                            result.error("ROOM_AUDIO_STOP_FAILED", error.message, null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "semo/room_bubble")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "show" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M && !Settings.canDrawOverlays(this)) {
                            val settingsIntent = Intent(
                                Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                                Uri.parse("package:$packageName")
                            )
                            startActivity(settingsIntent)
                            result.success(false)
                        } else {
                            val intent = Intent(this, RoomBubbleService::class.java)
                                .setAction(RoomBubbleService.ACTION_SHOW)
                                .putExtra(RoomBubbleService.EXTRA_ROOM_TITLE, call.argument<String>("roomTitle") ?: "SeMo Chat")
                                .putExtra(RoomBubbleService.EXTRA_IMAGE_URL, call.argument<String>("imageUrl") ?: "")
                            try {
                                startService(intent)
                                result.success(true)
                            } catch (error: Exception) {
                                result.error("ROOM_BUBBLE_START_FAILED", error.message, null)
                            }
                        }
                    }
                    "hide" -> {
                        stopService(Intent(this, RoomBubbleService::class.java))
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "start" -> startGoogleSignIn(result)
                    "clearState" -> clearGoogleState(result)
                    else -> result.notImplemented()
                }
            }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        if (intent.getBooleanExtra("semo_restore_room", false)) {
            flutterEngine?.let { engine ->
                MethodChannel(engine.dartExecutor.binaryMessenger, "semo/room_bubble")
                    .invokeMethod("restoreRoom", null)
            }
        }
    }

    private fun startGoogleSignIn(result: MethodChannel.Result) {
        scope.launch {
            try {
                val nonceBytes = ByteArray(32)
                SecureRandom().nextBytes(nonceBytes)
                val rawNonce = Base64.encodeToString(
                    nonceBytes, Base64.URL_SAFE or Base64.NO_WRAP or Base64.NO_PADDING
                )
                val hashedNonce = MessageDigest.getInstance("SHA-256")
                    .digest(rawNonce.toByteArray(Charsets.UTF_8))
                    .joinToString("") { "%02x".format(it) }

                val credentialManager = CredentialManager.create(this@MainActivity)
                val googleOption = GetGoogleIdOption.Builder()
                    .setFilterByAuthorizedAccounts(false)
                    .setAutoSelectEnabled(false)
                    .setServerClientId(WEB_GOOGLE_CLIENT_ID)
                    .setNonce(hashedNonce)
                    .build()
                val request = GetCredentialRequest.Builder()
                    .addCredentialOption(googleOption)
                    .build()

                val credentialResult = try {
                    credentialManager.getCredential(
                        request = request,
                        context = this@MainActivity
                    )
                } catch (error: Exception) {
                    if (error !is NoCredentialException &&
                        error.message?.contains("[16] Account reauth failed") != true) throw error
                    val buttonOption = GetSignInWithGoogleOption.Builder(WEB_GOOGLE_CLIENT_ID)
                        .setNonce(hashedNonce)
                        .build()
                    val buttonRequest = GetCredentialRequest.Builder()
                        .addCredentialOption(buttonOption)
                        .build()
                    credentialManager.getCredential(
                        request = buttonRequest,
                        context = this@MainActivity
                    )
                }

                val googleCredential =
                    GoogleIdTokenCredential.createFrom(credentialResult.credential.data)
                result.success(
                    mapOf(
                        "status" to "success",
                        "idToken" to googleCredential.idToken,
                        "nonce" to rawNonce
                    )
                )
            } catch (error: Exception) {
                result.success(
                    mapOf(
                        "status" to "error",
                        "message" to (error.message ?: "تعذر اختيار حساب Google. حاول مرة أخرى.")
                    )
                )
            }
        }
    }

    private fun clearGoogleState(result: MethodChannel.Result) {
        scope.launch {
            try {
                CredentialManager.create(this@MainActivity)
                    .clearCredentialState(ClearCredentialStateRequest())
            } catch (_: Exception) {
                // Signing out from Supabase should still succeed.
            }
            result.success(true)
        }
    }

    override fun onDestroy() {
        if (::appUpdateController.isInitialized) appUpdateController.destroy()
        scope.cancel()
        super.onDestroy()
    }
}
