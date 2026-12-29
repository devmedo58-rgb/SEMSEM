package com.semsema.chat

import android.app.Activity
import android.app.DownloadManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import android.view.Gravity
import android.view.View
import android.widget.Button
import android.widget.LinearLayout
import android.widget.TextView
import android.widget.FrameLayout
import androidx.core.content.FileProvider
import org.json.JSONObject
import java.io.File
import java.net.HttpURLConnection
import java.net.URL

class AppUpdateController(
    private val activity: Activity,
    private val root: FrameLayout
) {
    private val handler = Handler(Looper.getMainLooper())
    private val manager = activity.getSystemService(Context.DOWNLOAD_SERVICE) as DownloadManager
    private var downloadId = -1L
    private var pendingInstallFile: File? = null
    private var banner: LinearLayout? = null
    private var message: TextView? = null
    private var updateButton: Button? = null
    private var receiverRegistered = false
    private var installerOpened = false

    private val receiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) {
            if (intent?.getLongExtra(DownloadManager.EXTRA_DOWNLOAD_ID, -2L) == downloadId) {
                handler.removeCallbacks(progressRunnable)
                installDownloadedApk()
            }
        }
    }

    private val progressRunnable = object : Runnable {
        override fun run() {
            if (downloadId < 0) return
            val cursor = manager.query(DownloadManager.Query().setFilterById(downloadId))
            cursor?.use {
                if (it.moveToFirst()) {
                    val status = it.getInt(it.getColumnIndexOrThrow(DownloadManager.COLUMN_STATUS))
                    val total = it.getLong(it.getColumnIndexOrThrow(DownloadManager.COLUMN_TOTAL_SIZE_BYTES))
                    val done = it.getLong(it.getColumnIndexOrThrow(DownloadManager.COLUMN_BYTES_DOWNLOADED_SO_FAR))
                    if (total > 0) {
                        val percent = ((done * 100) / total).toInt().coerceIn(0, 100)
                        message?.text = "جاري تحميل التحديث… $percent%"
                        updateButton?.isEnabled = false
                    }
                    if (status == DownloadManager.STATUS_FAILED) {
                        message?.text = "فشل التحميل. حاول مرة أخرى."
                        updateButton?.isEnabled = true
                        downloadId = -1L
                        return
                    }
                    if (status == DownloadManager.STATUS_SUCCESSFUL) {
                        handler.removeCallbacks(this)
                        installDownloadedApk()
                        return
                    }
                }
            }
            handler.postDelayed(this, 500)
        }
    }

    init {
        val filter = IntentFilter(DownloadManager.ACTION_DOWNLOAD_COMPLETE)
        if (Build.VERSION.SDK_INT >= 33) {
            activity.registerReceiver(receiver, filter, Context.RECEIVER_NOT_EXPORTED)
        } else {
            @Suppress("DEPRECATION")
            activity.registerReceiver(receiver, filter)
        }
        receiverRegistered = true
        checkForUpdate()
    }

    fun onResume() {
        val file = pendingInstallFile
        if (file != null && file.exists() && (Build.VERSION.SDK_INT < 26 || activity.packageManager.canRequestPackageInstalls())) {
            launchInstaller(file)
        }
    }

    @Suppress("DEPRECATION")
    private fun installedVersionCode(): Long {
        val info = activity.packageManager.getPackageInfo(activity.packageName, 0)
        return if (Build.VERSION.SDK_INT >= 28) info.longVersionCode else info.versionCode.toLong()
    }

    private fun checkForUpdate() {
        Thread {
            try {
                val connection = (URL(BuildConfig.UPDATE_MANIFEST_URL + "?check=" + System.currentTimeMillis()).openConnection() as HttpURLConnection)
                connection.connectTimeout = 10000
                connection.readTimeout = 10000
                connection.setRequestProperty("Cache-Control", "no-cache")
                connection.setRequestProperty("Pragma", "no-cache")
                val json = connection.inputStream.bufferedReader().use { it.readText() }
                connection.disconnect()
                val data = JSONObject(json)
                val remoteCode = data.optInt("versionCode", 0)
                val remoteName = data.optString("versionName", "")
                val apkUrl = data.optString("apkUrl", "")
                val notes = data.optString("releaseNotes", "تحسينات وإصلاحات جديدة")
                if (remoteCode > installedVersionCode() && apkUrl.startsWith("https://")) {
                    activity.runOnUiThread { showBanner(remoteName, notes, apkUrl) }
                }
            } catch (_: Exception) {
                // Update checks are optional; the app continues normally when offline.
            }
        }.start()
    }

    private fun showBanner(version: String, notes: String, apkUrl: String) {
        if (banner != null) return
        val panel = LinearLayout(activity).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(14, 10, 14, 10)
            setBackgroundColor(0xFF24143D.toInt())
            elevation = 12f
        }
        val title = TextView(activity).apply {
            text = "✨ تحديث جديد متاح  $version\n$notes"
            textSize = 13f
            setTextColor(0xFFFFFFFF.toInt())
        }
        val actions = LinearLayout(activity).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.END
        }
        val later = Button(activity).apply {
            text = "لاحقًا"
            setOnClickListener { root.removeView(panel); banner = null }
        }
        val update = Button(activity).apply {
            text = "تحديث التطبيق"
            setOnClickListener { startDownload(apkUrl) }
        }
        actions.addView(later)
        actions.addView(update)
        panel.addView(title)
        panel.addView(actions)
        root.addView(panel, FrameLayout.LayoutParams(
            FrameLayout.LayoutParams.MATCH_PARENT,
            FrameLayout.LayoutParams.WRAP_CONTENT,
            Gravity.TOP
        ))
        banner = panel
        message = title
        updateButton = update
    }

    private fun startDownload(apkUrl: String) {
        try {
            val uri = Uri.parse(apkUrl)
            if (uri.scheme != "https") throw IllegalArgumentException("HTTPS required")
            val request = DownloadManager.Request(uri)
                .setTitle("SemsemA Chat")
                .setDescription("تحميل تحديث التطبيق")
                .setNotificationVisibility(DownloadManager.Request.VISIBILITY_VISIBLE_NOTIFY_COMPLETED)
                .setAllowedOverRoaming(false)
                .setDestinationInExternalFilesDir(activity, Environment.DIRECTORY_DOWNLOADS, "SemsemA-Chat-update.apk")
            if (Build.VERSION.SDK_INT >= 24) request.setAllowedOverMetered(true)
            downloadId = manager.enqueue(request)
            message?.text = "جاري تجهيز تحميل التحديث…"
            updateButton?.isEnabled = false
            handler.post(progressRunnable)
        } catch (_: Exception) {
            message?.text = "رابط التحديث غير صالح. حاول لاحقًا."
            updateButton?.isEnabled = true
        }
    }

    private fun installDownloadedApk() {
        if (downloadId < 0 || installerOpened) return
        val cursor = manager.query(DownloadManager.Query().setFilterById(downloadId))
        val localUri = cursor?.use {
            if (it.moveToFirst()) it.getString(it.getColumnIndexOrThrow(DownloadManager.COLUMN_LOCAL_URI)) else null
        }
        val downloadedUri = try { Uri.parse(localUri ?: "") } catch (_: Exception) { null }
        val file = try {
            if (downloadedUri == null) null else {
                val target = File(activity.cacheDir, "SemsemA-Chat-update.apk")
                activity.contentResolver.openInputStream(downloadedUri)?.use { input ->
                    target.outputStream().use { output -> input.copyTo(output) }
                }
                target
            }
        } catch (_: Exception) { null }
        if (file == null || !file.exists() || file.length() < 100_000L) {
            message?.text = "ملف التحديث لم يكتمل بشكل صحيح."
            updateButton?.isEnabled = true
            downloadId = -1L
            return
        }
        val archive = activity.packageManager.getPackageArchiveInfo(file.absolutePath, 0)
        val archiveVersion = if (Build.VERSION.SDK_INT >= 28) archive?.longVersionCode ?: 0L else archive?.versionCode?.toLong() ?: 0L
        if (archive == null || archive.packageName != activity.packageName || archiveVersion <= installedVersionCode()) {
            message?.text = "الملف المحمّل مش تحديث صالح للتطبيق. راجع رابط APK المباشر."
            updateButton?.isEnabled = true
            downloadId = -1L
            return
        }
        pendingInstallFile = file
        if (Build.VERSION.SDK_INT >= 26 && !activity.packageManager.canRequestPackageInstalls()) {
            message?.text = "اسمح للتطبيق بتثبيت التحديث من إعدادات Android ثم ارجع هنا."
            try {
                activity.startActivity(Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES, Uri.parse("package:" + activity.packageName)))
            } catch (_: Exception) {
                message?.text = "افتح إعداد تثبيت التطبيقات غير المعروفة لهذا التطبيق."
            }
            return
        }
        launchInstaller(file)
    }

    private fun launchInstaller(file: File) {
        if (installerOpened) return
        try {
            val contentUri = FileProvider.getUriForFile(activity, activity.packageName + ".fileprovider", file)
            val intent = Intent(Intent.ACTION_VIEW).apply {
                setDataAndType(contentUri, "application/vnd.android.package-archive")
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            activity.startActivity(intent)
            installerOpened = true
            pendingInstallFile = null
        } catch (_: Exception) {
            message?.text = "تعذر فتح مثبت Android. جرّب فتح ملف التحديث من التنزيلات."
        }
    }

    fun destroy() {
        handler.removeCallbacks(progressRunnable)
        if (receiverRegistered) {
            try { activity.unregisterReceiver(receiver) } catch (_: Exception) {}
            receiverRegistered = false
        }
    }
}
