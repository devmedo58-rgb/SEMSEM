package com.semsemachat.semo_room

import android.app.Activity
import android.app.AlertDialog
import android.app.DownloadManager
import android.app.ProgressDialog
import android.content.BroadcastReceiver
import android.content.Context
import android.content.DialogInterface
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
    private var handlingDownload = false
    private var progressDialog: ProgressDialog? = null

    private val downloadReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) {
            if (intent?.getLongExtra(DownloadManager.EXTRA_DOWNLOAD_ID, -2L) == downloadId) {
                handler.removeCallbacks(progressRunnable)
                handleDownloadFinished()
            }
        }
    }

    private val progressRunnable = object : Runnable {
        override fun run() {
            if (downloadId < 0L || handlingDownload) return
            val cursor = downloadManager.query(DownloadManager.Query().setFilterById(downloadId))
            cursor?.use {
                if (it.moveToFirst()) {
                    val status = it.getInt(it.getColumnIndexOrThrow(DownloadManager.COLUMN_STATUS))
                    val total = it.getLong(it.getColumnIndexOrThrow(DownloadManager.COLUMN_TOTAL_SIZE_BYTES))
                    val done = it.getLong(it.getColumnIndexOrThrow(DownloadManager.COLUMN_BYTES_DOWNLOADED_SO_FAR))
                    when (status) {
                        DownloadManager.STATUS_FAILED -> {
                            val reason = it.getInt(it.getColumnIndexOrThrow(DownloadManager.COLUMN_REASON))
                            handler.removeCallbacks(this)
                            dismissProgress()
                            downloadId = -1L
                            handlingDownload = false
                            showMessage("فشل تحميل التحديث (رمز $reason). افحص الإنترنت وحاول مرة أخرى.")
                            return
                        }
                        DownloadManager.STATUS_SUCCESSFUL -> {
                            handler.removeCallbacks(this)
                            handleDownloadFinished()
                            return
                        }
                        DownloadManager.STATUS_RUNNING -> {
                            if (total > 0L) {
                                val percent = ((done * 100L) / total).toInt().coerceIn(0, 100)
                                val doneMb = done / (1024L * 1024L)
                                val totalMb = total / (1024L * 1024L)
                                progressDialog?.isIndeterminate = false
                                progressDialog?.progress = percent
                                progressDialog?.setMessage("جاري تحميل التحديث… $percent%  ($doneMb من $totalMb ميجابايت)")
                            } else {
                                progressDialog?.isIndeterminate = true
                                progressDialog?.setMessage("جاري الاتصال بخادم التحميل…")
                            }
                        }
                        DownloadManager.STATUS_PENDING, DownloadManager.STATUS_PAUSED -> {
                            progressDialog?.isIndeterminate = true
                            progressDialog?.setMessage("جاري تجهيز الاتصال وتحميل التحديث…")
                        }
                    }
                }
            }
            handler.postDelayed(this, 500L)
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

    @Suppress("DEPRECATION")
    private fun showProgress() {
        val dialog = ProgressDialog(activity)
        dialog.setTitle("SeMo Chat")
        dialog.setMessage("جاري الاتصال بخادم التحميل…")
        dialog.setProgressStyle(ProgressDialog.STYLE_HORIZONTAL)
        dialog.max = 100
        dialog.progress = 0
        dialog.setCancelable(false)
        dialog.setButton(DialogInterface.BUTTON_NEGATIVE, "إلغاء") { _, _ ->
            if (downloadId >= 0L) downloadManager.remove(downloadId)
            handler.removeCallbacks(progressRunnable)
            downloadId = -1L
            handlingDownload = false
            progressDialog = null
        }
        progressDialog = dialog
        dialog.show()
        dialog.progress = 0
    }

    private fun dismissProgress() {
        try { progressDialog?.dismiss() } catch (_: Exception) {}
        progressDialog = null
    }

    private fun showMessage(message: String) {
        if (activity.isFinishing || (Build.VERSION.SDK_INT >= 17 && activity.isDestroyed)) return
        AlertDialog.Builder(activity)
            .setMessage(message)
            .setPositiveButton("حسنًا", null)
            .show()
    }

    private fun startDownload(apkUrl: String) {
        try {
            val uri = Uri.parse(apkUrl)
            require(uri.scheme == "https")
            if (downloadId >= 0L) downloadManager.remove(downloadId)
            handlingDownload = false
            installerOpened = false
            val request = DownloadManager.Request(uri)
                .setTitle("SeMo Chat")
                .setDescription("تحميل تحديث التطبيق")
                .setNotificationVisibility(DownloadManager.Request.VISIBILITY_VISIBLE_NOTIFY_COMPLETED)
                .setAllowedOverRoaming(false)
                .setAllowedOverMetered(true)
                .setDestinationInExternalFilesDir(activity, Environment.DIRECTORY_DOWNLOADS, "SeMo-Chat-update.apk")
            downloadId = downloadManager.enqueue(request)
            showProgress()
            handler.removeCallbacks(progressRunnable)
            handler.post(progressRunnable)
        } catch (_: Exception) {
            dismissProgress()
            showMessage("تعذر بدء تحميل التحديث. حاول مرة أخرى.")
        }
    }

    private fun handleDownloadFinished() {
        if (downloadId < 0L || handlingDownload) return
        handlingDownload = true
        handler.removeCallbacks(progressRunnable)
        dismissProgress()
        val query = DownloadManager.Query().setFilterById(downloadId)
        val cursor = downloadManager.query(query)
        val successful = cursor?.use {
            it.moveToFirst() && it.getInt(it.getColumnIndexOrThrow(DownloadManager.COLUMN_STATUS)) == DownloadManager.STATUS_SUCCESSFUL
        } ?: false
        if (!successful) {
            handlingDownload = false
            showMessage("فشل تحميل التحديث. تأكد من اتصال الإنترنت وحاول مرة أخرى.")
            downloadId = -1L
            return
        }
        val uri = downloadManager.getUriForDownloadedFile(downloadId)
        if (uri == null) {
            handlingDownload = false
            showMessage("لم نتمكن من فتح ملف التحديث.")
            downloadId = -1L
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
            handlingDownload = false
            showMessage("ملف التحميل لا يطابق تطبيق SeMo Chat أو ليس إصدارًا أحدث. لم يتم تثبيت أي شيء.")
            downloadId = -1L
            return
        }
        pendingInstallUri = uri
        handlingDownload = false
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
                showMessage("اسمح للتطبيق بتثبيت التحديث من إعدادات Android ثم ارجع للتطبيق.")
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
            showMessage("تعذر فتح مثبت Android. افتح إشعار اكتمال التحميل واضغط على ملف SeMo Chat.")
        }
    }

    fun destroy() {
        handler.removeCallbacksAndMessages(null)
        dismissProgress()
        if (receiverRegistered) {
            try { activity.unregisterReceiver(downloadReceiver) } catch (_: Exception) {}
            receiverRegistered = false
        }
    }
}
