package com.semsemachat.semo_room

import android.app.Activity
import android.app.AlertDialog
import android.app.DownloadManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.Settings
import android.os.Handler
import android.os.Looper
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL
import java.io.File

class AppUpdateController(private val activity: Activity) {
    companion object {
        private const val MANIFEST_URL = "https://raw.githubusercontent.com/devmedo58-rgb/SEMSEM/flutter-full-integration/update.json"
    }

    private val handler = Handler(Looper.getMainLooper())
    private val downloadManager = activity.getSystemService(Context.DOWNLOAD_SERVICE) as DownloadManager
    private var downloadId = -1L
    private var pendingInstallUri: Uri? = null
    private var receiverRegistered = false
    private var installerOpened = false

    private val downloadReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) {
            if (intent?.getLongExtra(DownloadManager.EXTRA_DOWNLOAD_ID, -2L) == downloadId) {
                handleDownloadFinished()
            }
        }
    }

    init {
        val filter = IntentFilter(DownloadManager.ACTION_DOWNLOAD_COMPLETE)
        if (Build.VERSION.SDK_INT >= 33) {
            activity.registerReceiver(downloadReceiver, filter, Context.RECEIVER_NOT_EXPORTED)
        } else {
            @Suppress("DEPRECATION")
            activity.registerReceiver(downloadReceiver, filter)
        }
        receiverRegistered = true
        checkForUpdate()
    }

    private fun installedVersionCode(): Long {
        val info = activity.packageManager.getPackageInfo(activity.packageName, 0)
        return if (Build.VERSION.SDK_INT >= 28) info.longVersionCode else {
            @Suppress("DEPRECATION")
            info.versionCode.toLong()
        }
    }

    private fun checkForUpdate() {
        Thread {
            var connection: HttpURLConnection? = null
            try {
                connection = (URL(MANIFEST_URL + "?t=" + System.currentTimeMillis()).openConnection() as HttpURLConnection)
                connection.connectTimeout = 10000
                connection.readTimeout = 10000
                connection.setRequestProperty("Cache-Control", "no-cache")
                val data = JSONObject(connection.inputStream.bufferedReader().use { it.readText() })
                val remoteCode = data.optLong("versionCode", 0L)
                val remoteName = data.optString("versionName", "")
                val apkUrl = data.optString("apkUrl", "")
                val notes = data.optString("releaseNotes", "تحسينات وإصلاحات جديدة")
                if (remoteCode > installedVersionCode() && apkUrl.startsWith("https://")) {
                    activity.runOnUiThread { showUpdateDialog(remoteName, notes, apkUrl) }
                }
            } catch (_: Exception) {
                // Update checks are optional; the app remains usable offline.
            } finally {
                connection?.disconnect()
            }
        }.start()
    }

    private fun showUpdateDialog(version: String, notes: String, apkUrl: String) {
        if (activity.isFinishing || (Build.VERSION.SDK_INT >= 17 && activity.isDestroyed)) return
        AlertDialog.Builder(activity)
            .setTitle("✨ تحديث جديد متاح")
            .setMessage("الإصدار $version\n\n$notes")
            .setPositiveButton("تحديث الآن") { _, _ -> startDownload(apkUrl) }
            .setNegativeButton("لاحقًا", null)
            .setCancelable(true)
            .show()
    }

    private fun startDownload(apkUrl: String) {
        try {
            val uri = Uri.parse(apkUrl)
            require(uri.scheme == "https")
            val request = DownloadManager.Request(uri)
                .setTitle("SeMo Chat")
                .setDescription("تحميل تحديث التطبيق")
                .setNotificationVisibility(DownloadManager.Request.VISIBILITY_VISIBLE_NOTIFY_COMPLETED)
                .setAllowedOverRoaming(false)
                .setDestinationInExternalFilesDir(activity, Environment.DIRECTORY_DOWNLOADS, "SeMo-Chat-update.apk")
            downloadId = downloadManager.enqueue(request)
        } catch (_: Exception) {
            AlertDialog.Builder(activity)
                .setMessage("تعذر بدء تحميل التحديث. حاول مرة أخرى.")
                .setPositiveButton("حسنًا", null)
                .show()
        }
    }

    private fun handleDownloadFinished() {
        val query = DownloadManager.Query().setFilterById(downloadId)
        val cursor = downloadManager.query(query) ?: return
        val successful = cursor.use {
            it.moveToFirst() && it.getInt(it.getColumnIndexOrThrow(DownloadManager.COLUMN_STATUS)) == DownloadManager.STATUS_SUCCESSFUL
        }
        if (!successful) {
            AlertDialog.Builder(activity)
                .setMessage("فشل تحميل التحديث. تأكد من اتصال الإنترنت وحاول مرة أخرى.")
                .setPositiveButton("حسنًا", null)
                .show()
            downloadId = -1L
            return
        }
        val uri = downloadManager.getUriForDownloadedFile(downloadId)
        if (uri == null) {
            AlertDialog.Builder(activity).setMessage("لم نتمكن من فتح ملف التحديث.").setPositiveButton("حسنًا", null).show()
            return
        }
        val apkFile = File(activity.cacheDir, "semo-update-check.apk")
        try {
            activity.contentResolver.openInputStream(uri)?.use { input ->
                apkFile.outputStream().use { output -> input.copyTo(output) }
            } ?: throw IllegalStateException("Downloaded APK stream unavailable")
            val archive = activity.packageManager.getPackageArchiveInfo(apkFile.absolutePath, 0)
            val downloadedVersion = if (Build.VERSION.SDK_INT >= 28) archive?.longVersionCode ?: 0L else {
                @Suppress("DEPRECATION")
                archive?.versionCode?.toLong() ?: 0L
            }
            if (archive == null || archive.packageName != activity.packageName || downloadedVersion <= installedVersionCode()) {
                throw IllegalStateException("Downloaded APK is not a newer SeMo Chat package")
            }
        } catch (_: Exception) {
            AlertDialog.Builder(activity)
                .setTitle("تعذر تثبيت التحديث")
                .setMessage("ملف التحميل لا يطابق تطبيق SeMo Chat أو ليس إصدارًا أحدث. لم يتم تثبيت أي شيء.")
                .setPositiveButton("حسنًا", null)
                .show()
            downloadId = -1L
            return
        }
        pendingInstallUri = uri
        openInstallerIfAllowed()
    }

    fun onResume() {
        if (pendingInstallUri != null) openInstallerIfAllowed()
    }

    private fun openInstallerIfAllowed() {
        val uri = pendingInstallUri ?: return
        if (Build.VERSION.SDK_INT >= 26 && !activity.packageManager.canRequestPackageInstalls()) {
            try {
                activity.startActivity(Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES, Uri.parse("package:" + activity.packageName)))
            } catch (_: Exception) {
                AlertDialog.Builder(activity)
                    .setMessage("اسمح للتطبيق بتثبيت التحديث من إعدادات Android ثم ارجع للتطبيق.")
                    .setPositiveButton("حسنًا", null)
                    .show()
            }
            return
        }
        if (installerOpened) return
        try {
            val installIntent = Intent(Intent.ACTION_INSTALL_PACKAGE).apply {
                setDataAndType(uri, "application/vnd.android.package-archive")
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            activity.startActivity(installIntent)
            installerOpened = true
            pendingInstallUri = null
        } catch (_: Exception) {
            AlertDialog.Builder(activity)
                .setMessage("تعذر فتح مثبت Android. افتح إشعار اكتمال التحميل واضغط على ملف SeMo Chat.")
                .setPositiveButton("حسنًا", null)
                .show()
        }
    }

    fun destroy() {
        handler.removeCallbacksAndMessages(null)
        if (receiverRegistered) {
            try { activity.unregisterReceiver(downloadReceiver) } catch (_: Exception) {}
            receiverRegistered = false
        }
    }
}
