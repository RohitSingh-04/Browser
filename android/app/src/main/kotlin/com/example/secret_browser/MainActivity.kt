package com.example.secret_browser

import android.app.Activity
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.role.RoleManager
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.net.VpnService
import android.os.Build
import android.os.Bundle
import android.provider.Settings
import android.util.Log
import android.webkit.CookieManager
import android.webkit.WebStorage
import androidx.core.app.NotificationManagerCompat
import androidx.webkit.ProxyConfig
import androidx.webkit.ProxyController
import androidx.webkit.WebViewFeature
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val VPN_CHANNEL = "com.example.secret_browser/vpn"
    private val VPN_REQUEST_CODE = 2026
    private val ROLE_BROWSER_REQUEST_CODE = 2027
    private val PERMISSION_REQUEST_CODE = 2028
    private val NOTIF_PERMISSION_REQUEST_CODE = 2029

    private val DL_PROGRESS_CHANNEL_ID = "browser_downloads_progress"
    private val DL_COMPLETE_CHANNEL_ID = "browser_downloads_complete"

    private var pendingResult: MethodChannel.Result? = null
    private var pendingRoleResult: MethodChannel.Result? = null
    private var pendingPermResult: MethodChannel.Result? = null
    private var pendingNotifResult: MethodChannel.Result? = null
    private var methodChannel: MethodChannel? = null
    private var initialUrl: String? = null
    private var openDownloadsOnLaunch: Boolean = false

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        createDownloadNotificationChannels()
        handleIntent(intent)
        checkAndRequestInitialPermissions()
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        handleIntent(intent)
    }

    private fun handleIntent(intent: Intent?) {
        if (intent == null) return
        if (intent.getBooleanExtra("open_downloads", false)) {
            openDownloadsOnLaunch = true
            methodChannel?.invokeMethod("onOpenDownloads", null)
        }
        if (Intent.ACTION_VIEW == intent.action) {
            val url = intent.dataString
            if (!url.isNullOrBlank()) {
                initialUrl = url
                methodChannel?.invokeMethod("onUrlOpened", mapOf("url" to url))
            }
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        try {
            CookieManager.getInstance().setAcceptCookie(true)
        } catch (e: Exception) {
            Log.e("MainActivity", "CookieManager init note: ${e.message}")
        }

        val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, VPN_CHANNEL)
        methodChannel = channel

        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "prepareVpn" -> {
                    val intent = VpnService.prepare(this)
                    if (intent != null) {
                        pendingResult = result
                        startActivityForResult(intent, VPN_REQUEST_CODE)
                    } else {
                        // Already authorized
                        result.success(true)
                    }
                }
                "startVpn" -> {
                    val server = call.argument<String>("server") ?: "Silicon Valley, United States"
                    val proxy = call.argument<String>("proxy") ?: ""
                    val fallbacks = call.argument<List<String>>("fallbacks") ?: emptyList()
                    
                    // 1. Start Android native VpnService with foreground protection
                    val intent = Intent(this, SecretVpnService::class.java).apply {
                        action = SecretVpnService.ACTION_CONNECT
                        putExtra(SecretVpnService.EXTRA_SERVER, server)
                    }
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        startForegroundService(intent)
                    } else {
                        startService(intent)
                    }

                    // 2. Cloak WebView public IP & geographical location via ProxyController
                    if (proxy.isNotBlank()) {
                        try {
                            if (WebViewFeature.isFeatureSupported(WebViewFeature.PROXY_OVERRIDE)) {
                                fun cleanRule(p: String): String {
                                    val t = p.trim()
                                    return if (t.startsWith("socks5://") || t.startsWith("socks://") || t.startsWith("http://") || t.startsWith("https://")) {
                                        t
                                    } else if (t.startsWith("socks4://")) {
                                        "socks://" + t.substring(9)
                                    } else {
                                        "socks5://$t"
                                    }
                                }

                                val normProxy = cleanRule(proxy)
                                val builder = ProxyConfig.Builder()
                                    .addProxyRule(normProxy)
                                for (fb in fallbacks) {
                                    if (fb.isNotBlank()) {
                                        builder.addProxyRule(cleanRule(fb))
                                    }
                                }
                                // Do NOT call builder.addDirect() when VPN is active.
                                // Calling addDirect() allows Chromium to leak requests to the local ISP
                                // whenever there is any transient delay, exposing the user's real Indian IP
                                // and causing ISP-blocked domains like TikTok to immediately fail.
                                val proxyConfig = builder.build()
                                ProxyController.getInstance().setProxyOverride(
                                    proxyConfig,
                                    { it.run() },
                                    {
                                        Log.i("MainActivity", "WebView proxy override applied: $normProxy (fallbacks: ${fallbacks.size})")
                                    }
                                )
                            }
                        } catch (e: Exception) {
                            Log.e("MainActivity", "Proxy override failed: ${e.message}")
                        }
                    } else {
                        clearProxyInternal()
                    }

                    result.success(true)
                }
                "stopVpn" -> {
                    stopVpnInternal()
                    result.success(true)
                }
                "clearProxy" -> {
                    clearProxyInternal()
                    result.success(true)
                }
                "getVpnStatus" -> {
                    val statusMap = mapOf(
                        "isRunning" to SecretVpnService.isRunning,
                        "server" to SecretVpnService.currentServer,
                        "bytes" to SecretVpnService.bytesTransferred
                    )
                    result.success(statusMap)
                }
                "clearZeroTraceData" -> {
                    runOnUiThread {
                        try {
                            // Purge proxy
                            clearProxyInternal()

                            // Purge cookies and DOM storage
                            CookieManager.getInstance().removeAllCookies(null)
                            CookieManager.getInstance().removeSessionCookies(null)
                            CookieManager.getInstance().flush()
                            WebStorage.getInstance().deleteAllData()

                            // Delete local filesystem caches
                            cacheDir.deleteRecursively()
                            codeCacheDir.deleteRecursively()
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("CLEANUP_ERROR", e.message, null)
                        }
                    }
                }
                "openFile" -> {
                    val filePath = call.argument<String>("path") ?: call.argument<String>("filePath")
                    if (filePath != null) {
                        try {
                            val file = java.io.File(filePath)
                            if (file.exists()) {
                                val isApk = file.name.endsWith(".apk", ignoreCase = true)
                                if (isApk && Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
                                    !packageManager.canRequestPackageInstalls()
                                ) {
                                    result.error(
                                        "INSTALL_PERMISSION_REQUIRED",
                                        "Allow 'Install unknown apps' permission for Browser to install APK files.",
                                        null
                                    )
                                    return@setMethodCallHandler
                                }

                                val uri = androidx.core.content.FileProvider.getUriForFile(
                                    applicationContext,
                                    "${applicationContext.packageName}.fileprovider",
                                    file
                                )
                                val extension = file.extension.lowercase()
                                val mimeType = when {
                                    isApk -> "application/vnd.android.package-archive"
                                    extension.isNotBlank() ->
                                        android.webkit.MimeTypeMap.getSingleton().getMimeTypeFromExtension(extension)
                                    else -> null
                                }

                                val intent = Intent(Intent.ACTION_VIEW).apply {
                                    setDataAndType(uri, mimeType ?: "*/*")
                                    addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                                }
                                startActivity(intent)
                                result.success(true)
                            } else {
                                result.error("NOT_FOUND", "File does not exist: $filePath", null)
                            }
                        } catch (e: Exception) {
                            Log.e("MainActivity", "Failed to open file: ${e.message}")
                            result.error("OPEN_FAILED", e.message, null)
                        }
                    } else {
                        result.error("INVALID_ARGS", "Missing path argument", null)
                    }
                }
                "getInitialUrl" -> {
                    val url = initialUrl
                    initialUrl = null
                    result.success(url)
                }
                "consumeOpenDownloadsFlag" -> {
                    val flag = openDownloadsOnLaunch
                    openDownloadsOnLaunch = false
                    result.success(flag)
                }
                "getCookiesForUrl" -> {
                    val targetUrl = call.argument<String>("url")
                    val cookies = try {
                        if (!targetUrl.isNullOrBlank()) {
                            CookieManager.getInstance().getCookie(targetUrl) ?: ""
                        } else ""
                    } catch (_: Exception) {
                        ""
                    }
                    result.success(cookies)
                }
                "showDownloadProgress" -> {
                    val dlId = call.argument<String>("id") ?: "0"
                    val fileName = call.argument<String>("fileName") ?: "Downloading file"
                    val progress = call.argument<Int>("progress") ?: 0
                    val indeterminate = call.argument<Boolean>("indeterminate") ?: true
                    val statusText = call.argument<String>("statusText") ?: "Downloading..."
                    showDownloadProgressNotification(dlId, fileName, progress, indeterminate, statusText)
                    result.success(true)
                }
                "showDownloadComplete" -> {
                    val dlId = call.argument<String>("id") ?: "0"
                    val fileName = call.argument<String>("fileName") ?: "Download"
                    val filePath = call.argument<String>("filePath") ?: ""
                    val success = call.argument<Boolean>("success") ?: true
                    val errorMsg = call.argument<String>("error")
                    showDownloadCompleteNotification(dlId, fileName, filePath, success, errorMsg)
                    result.success(true)
                }
                "cancelDownloadNotification" -> {
                    val dlId = call.argument<String>("id") ?: "0"
                    cancelDownloadNotificationInternal(dlId)
                    result.success(true)
                }
                "isDefaultBrowser" -> {
                    result.success(isDefaultBrowser())
                }
                "setAsDefaultBrowser" -> {
                    setAsDefaultBrowserInternal(result)
                }
                "openDefaultAppSettings" -> {
                    openDefaultAppSettingsInternal()
                    result.success(true)
                }
                "checkPermissionStatus" -> {
                    val status = mapOf(
                        "filesGranted" to isStorageGranted(),
                        "networkActive" to isNetworkAccessAllowed(),
                        "notificationsGranted" to areNotificationsGranted(),
                        "installPackagesGranted" to canInstallPackagesInternal()
                    )
                    result.success(status)
                }
                "requestFilesPermission" -> {
                    val ungranted = getStoragePermissions().filter {
                        it != android.Manifest.permission.POST_NOTIFICATIONS &&
                            checkSelfPermission(it) != PackageManager.PERMISSION_GRANTED
                    }
                    if (ungranted.isNotEmpty()) {
                        pendingPermResult = result
                        requestPermissions(ungranted.toTypedArray(), PERMISSION_REQUEST_CODE)
                    } else {
                        result.success(true)
                    }
                }
                "requestNotificationPermission" -> {
                    requestNotificationPermissionInternal(result)
                }
                "requestInstallPackagesPermission" -> {
                    requestInstallPackagesPermissionInternal()
                    result.success(canInstallPackagesInternal())
                }
                "openNotificationSettings" -> {
                    openNotificationSettingsInternal()
                    result.success(true)
                }
                "openNetworkSettings" -> {
                    openNetworkAccessSettingsInternal()
                    result.success(true)
                }
                "openAppSettings" -> {
                    val intent = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                        data = Uri.fromParts("package", packageName, null)
                        addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    }
                    startActivity(intent)
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun isDefaultBrowser(): Boolean {
        return try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                val roleManager = getSystemService(RoleManager::class.java)
                roleManager?.isRoleHeld(RoleManager.ROLE_BROWSER) == true
            } else {
                val browserIntent = Intent(Intent.ACTION_VIEW, Uri.parse("https://google.com"))
                val resolveInfo = packageManager.resolveActivity(browserIntent, PackageManager.MATCH_DEFAULT_ONLY)
                resolveInfo?.activityInfo?.packageName == packageName
            }
        } catch (e: Exception) {
            Log.e("MainActivity", "Error checking default browser: ${e.message}")
            false
        }
    }

    private fun setAsDefaultBrowserInternal(result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val roleManager = getSystemService(RoleManager::class.java)
            if (roleManager != null && roleManager.isRoleAvailable(RoleManager.ROLE_BROWSER)) {
                if (roleManager.isRoleHeld(RoleManager.ROLE_BROWSER)) {
                    result.success("ALREADY_DEFAULT")
                    return
                }
                val intent = roleManager.createRequestRoleIntent(RoleManager.ROLE_BROWSER)
                pendingRoleResult = result
                startActivityForResult(intent, ROLE_BROWSER_REQUEST_CODE)
                return
            }
        }
        openDefaultAppSettingsInternal()
        result.success("OPENED_SETTINGS")
    }

    private fun openDefaultAppSettingsInternal() {
        var opened = false
        // 1. Try opening App "Open by default" links settings (Android 12+ / S+)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            try {
                val intent = Intent(Settings.ACTION_APP_OPEN_BY_DEFAULT_SETTINGS).apply {
                    data = Uri.parse("package:$packageName")
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                }
                startActivity(intent)
                opened = true
            } catch (e: Exception) {
                Log.d("MainActivity", "ACTION_APP_OPEN_BY_DEFAULT_SETTINGS failed: ${e.message}")
            }
        }
        // 2. Try opening Manage Default Apps Settings (Android 7+ / N+)
        if (!opened && Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            try {
                val intent = Intent(Settings.ACTION_MANAGE_DEFAULT_APPS_SETTINGS).apply {
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                }
                startActivity(intent)
                opened = true
            } catch (e: Exception) {
                Log.d("MainActivity", "ACTION_MANAGE_DEFAULT_APPS_SETTINGS failed: ${e.message}")
            }
        }
        // 3. Fallback to Application details settings
        if (!opened) {
            try {
                val intent = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                    data = Uri.fromParts("package", packageName, null)
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                }
                startActivity(intent)
            } catch (e: Exception) {
                Log.e("MainActivity", "Failed to open settings: ${e.message}")
            }
        }
    }

    private fun clearProxyInternal() {
        try {
            if (WebViewFeature.isFeatureSupported(WebViewFeature.PROXY_OVERRIDE)) {
                ProxyController.getInstance().clearProxyOverride(
                    { it.run() },
                    {
                        Log.d("MainActivity", "WebView proxy override cleared")
                    }
                )
            }
        } catch (e: Exception) {
            Log.e("MainActivity", "Clear proxy override failed: ${e.message}")
        }
    }

    private fun stopVpnInternal() {
        try {
            val intent = Intent(this, SecretVpnService::class.java).apply {
                action = SecretVpnService.ACTION_DISCONNECT
            }
            startService(intent)
        } catch (e: Exception) {
            Log.e("MainActivity", "Error stopping VPN: ${e.message}")
        }
        clearProxyInternal()
    }

    override fun onStop() {
        super.onStop()
        if (isFinishing) {
            stopVpnInternal()
        }
    }

    override fun onDestroy() {
        stopVpnInternal()
        super.onDestroy()
    }

    private fun getStoragePermissions(): Array<String> {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            arrayOf(
                android.Manifest.permission.READ_MEDIA_IMAGES,
                android.Manifest.permission.READ_MEDIA_VIDEO,
                android.Manifest.permission.READ_MEDIA_AUDIO,
                android.Manifest.permission.POST_NOTIFICATIONS
            )
        } else {
            arrayOf(
                android.Manifest.permission.READ_EXTERNAL_STORAGE,
                android.Manifest.permission.WRITE_EXTERNAL_STORAGE
            )
        }
    }

    private fun isStorageGranted(): Boolean {
        for (perm in getStoragePermissions()) {
            if (perm == android.Manifest.permission.POST_NOTIFICATIONS) continue
            if (checkSelfPermission(perm) != PackageManager.PERMISSION_GRANTED) {
                return false
            }
        }
        return true
    }

    private fun checkAndRequestInitialPermissions() {
        val prefs = getSharedPreferences("secret_browser_meta", MODE_PRIVATE)
        val prompted = prefs.getBoolean("has_prompted_initial_perms", false)
        if (!prompted) {
            prefs.edit().putBoolean("has_prompted_initial_perms", true).apply()
            val ungranted = getStoragePermissions().filter {
                checkSelfPermission(it) != PackageManager.PERMISSION_GRANTED
            }
            if (ungranted.isNotEmpty()) {
                requestPermissions(ungranted.toTypedArray(), PERMISSION_REQUEST_CODE)
            }
        }
    }

    private fun isNetworkAccessAllowed(): Boolean {
        return try {
            val cm = getSystemService(android.net.ConnectivityManager::class.java) ?: return true
            val activeNetwork = cm.activeNetwork ?: return false
            val caps = cm.getNetworkCapabilities(activeNetwork) ?: return false
            caps.hasCapability(android.net.NetworkCapabilities.NET_CAPABILITY_INTERNET)
        } catch (e: Exception) {
            true
        }
    }

    private fun canInstallPackagesInternal(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            try {
                packageManager.canRequestPackageInstalls()
            } catch (_: Exception) {
                true
            }
        } else {
            true
        }
    }

    private fun requestInstallPackagesPermissionInternal() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            try {
                val intent = Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES).apply {
                    data = Uri.parse("package:$packageName")
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                }
                startActivity(intent)
                return
            } catch (e: Exception) {
                Log.e("MainActivity", "Failed to open install unknown apps settings: ${e.message}")
            }
        }
        try {
            val fallback = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                data = Uri.fromParts("package", packageName, null)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(fallback)
        } catch (_: Exception) {}
    }

    private fun openNetworkAccessSettingsInternal() {
        var opened = false

        // 1. OxygenOS / ColorOS specific traffic and network permissions activity
        val oemIntents = listOf(
            Intent().setComponent(android.content.ComponentName("com.oplus.trafficmonitor", "com.oplus.trafficmonitor.settings.AppNetworkPermissionActivity")),
            Intent("oppo.intent.action.NETWORK_PERMISSIONS"),
            Intent("com.coloros.safecenter.permission.NetworkPermissionsActivity"),
            Intent("android.settings.WIRELESS_SETTINGS"),
            Intent("android.settings.DATA_USAGE_SETTINGS")
        )

        for (intent in oemIntents) {
            try {
                intent.putExtra("packageName", packageName)
                intent.putExtra("package_name", packageName)
                intent.putExtra("extra_package_name", packageName)
                intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                startActivity(intent)
                opened = true
                break
            } catch (_: Exception) {}
        }

        // 2. Android standard Data usage / app restrictions settings
        if (!opened && Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            try {
                val intent = Intent(Settings.ACTION_IGNORE_BACKGROUND_DATA_RESTRICTIONS_SETTINGS).apply {
                    data = Uri.parse("package:$packageName")
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                }
                startActivity(intent)
                opened = true
            } catch (_: Exception) {}
        }

        // 3. Application details settings (App Info page allows toggling Mobile Data & Wi-Fi)
        if (!opened) {
            try {
                val intent = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                    data = Uri.fromParts("package", packageName, null)
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                }
                startActivity(intent)
            } catch (e: Exception) {
                Log.e("MainActivity", "Failed to open network settings: ${e.message}")
            }
        }
    }

    private fun createDownloadNotificationChannels() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val manager = getSystemService(NotificationManager::class.java) ?: return
            val progressChannel = NotificationChannel(
                DL_PROGRESS_CHANNEL_ID,
                "Active Downloads",
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = "Shows progress for ongoing file downloads"
                setShowBadge(false)
            }
            val completeChannel = NotificationChannel(
                DL_COMPLETE_CHANNEL_ID,
                "Completed Downloads",
                NotificationManager.IMPORTANCE_DEFAULT
            ).apply {
                description = "Notifies when a file download finishes"
            }
            manager.createNotificationChannel(progressChannel)
            manager.createNotificationChannel(completeChannel)
        }
    }

    private fun notificationIdForDownload(dlId: String): Int {
        return (dlId.hashCode() and 0x7FFFF) + 5000
    }

    private fun areNotificationsGranted(): Boolean {
        return try {
            val enabledInSystem = NotificationManagerCompat.from(this).areNotificationsEnabled()
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                checkSelfPermission(android.Manifest.permission.POST_NOTIFICATIONS) == PackageManager.PERMISSION_GRANTED &&
                    enabledInSystem
            } else {
                enabledInSystem
            }
        } catch (_: Exception) {
            true
        }
    }

    private fun requestNotificationPermissionInternal(result: MethodChannel.Result) {
        if (areNotificationsGranted()) {
            result.success(true)
            return
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            if (checkSelfPermission(android.Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) {
                pendingNotifResult = result
                requestPermissions(
                    arrayOf(android.Manifest.permission.POST_NOTIFICATIONS),
                    NOTIF_PERMISSION_REQUEST_CODE
                )
                return
            }
        }
        // System toggle is off (Android <= 12 or disabled in App Info) -> open Notification Settings
        openNotificationSettingsInternal()
        result.success(false)
    }

    private fun openNotificationSettingsInternal() {
        try {
            val intent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).apply {
                    putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
                }
            } else {
                Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                    data = Uri.fromParts("package", packageName, null)
                }
            }
            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            startActivity(intent)
        } catch (e: Exception) {
            Log.e("MainActivity", "Failed to open notification settings: ${e.message}")
        }
    }

    private fun showDownloadProgressNotification(
        dlId: String,
        fileName: String,
        progress: Int,
        indeterminate: Boolean,
        statusText: String
    ) {
        if (!areNotificationsGranted()) return
        try {
            val manager = getSystemService(NotificationManager::class.java) ?: return
            val openAppIntent = Intent(this, MainActivity::class.java).apply {
                putExtra("open_downloads", true)
                flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            val pendingIntent = PendingIntent.getActivity(
                this,
                notificationIdForDownload(dlId),
                openAppIntent,
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
            )

            val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                Notification.Builder(this, DL_PROGRESS_CHANNEL_ID)
            } else {
                Notification.Builder(this)
            }

            val notification = builder
                .setContentTitle(fileName)
                .setContentText(statusText)
                .setSmallIcon(android.R.drawable.stat_sys_download)
                .setOngoing(true)
                .setOnlyAlertOnce(true)
                .setProgress(100, progress.coerceIn(0, 100), indeterminate)
                .setContentIntent(pendingIntent)
                .build()

            manager.notify(notificationIdForDownload(dlId), notification)
        } catch (e: Exception) {
            Log.e("MainActivity", "Failed to show download progress notification: ${e.message}")
        }
    }

    private fun showDownloadCompleteNotification(
        dlId: String,
        fileName: String,
        filePath: String,
        success: Boolean,
        errorMsg: String?
    ) {
        if (!areNotificationsGranted()) return
        try {
            val manager = getSystemService(NotificationManager::class.java) ?: return
            val notifId = notificationIdForDownload(dlId)

            var contentIntent: PendingIntent? = null
            if (success && filePath.isNotBlank()) {
                try {
                    val file = java.io.File(filePath)
                    if (file.exists()) {
                        val uri = androidx.core.content.FileProvider.getUriForFile(
                            applicationContext,
                            "${applicationContext.packageName}.fileprovider",
                            file
                        )
                        val extension = file.extension.lowercase()
                        val mimeType = when {
                            file.name.endsWith(".apk", ignoreCase = true) ->
                                "application/vnd.android.package-archive"
                            extension.isNotBlank() ->
                                android.webkit.MimeTypeMap.getSingleton().getMimeTypeFromExtension(extension)
                            else -> null
                        }

                        val viewIntent = Intent(Intent.ACTION_VIEW).apply {
                            setDataAndType(uri, mimeType ?: "*/*")
                            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        }
                        contentIntent = PendingIntent.getActivity(
                            this,
                            notifId + 100000,
                            viewIntent,
                            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
                        )
                    }
                } catch (_: Exception) {}
            }

            if (contentIntent == null) {
                val openAppIntent = Intent(this, MainActivity::class.java).apply {
                    putExtra("open_downloads", true)
                    flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
                }
                contentIntent = PendingIntent.getActivity(
                    this,
                    notifId + 100000,
                    openAppIntent,
                    PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
                )
            }

            val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                Notification.Builder(this, DL_COMPLETE_CHANNEL_ID)
            } else {
                Notification.Builder(this)
            }

            val notification = builder
                .setContentTitle(if (success) "Download Complete" else "Download Failed")
                .setContentText(
                    if (success) fileName else "$fileName • ${errorMsg ?: "Error"}"
                )
                .setSmallIcon(
                    if (success) android.R.drawable.stat_sys_download_done
                    else android.R.drawable.stat_notify_error
                )
                .setOngoing(false)
                .setAutoCancel(true)
                .setProgress(0, 0, false)
                .setContentIntent(contentIntent)
                .build()

            manager.notify(notifId, notification)
        } catch (e: Exception) {
            Log.e("MainActivity", "Failed to show download complete notification: ${e.message}")
        }
    }

    private fun cancelDownloadNotificationInternal(dlId: String) {
        try {
            val manager = getSystemService(NotificationManager::class.java) ?: return
            manager.cancel(notificationIdForDownload(dlId))
        } catch (_: Exception) {}
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == PERMISSION_REQUEST_CODE) {
            val allGranted = grantResults.isNotEmpty() && grantResults.all { it == PackageManager.PERMISSION_GRANTED }
            pendingPermResult?.success(allGranted)
            pendingPermResult = null
        } else if (requestCode == NOTIF_PERMISSION_REQUEST_CODE) {
            val granted = grantResults.isNotEmpty() && grantResults.all { it == PackageManager.PERMISSION_GRANTED }
            if (!granted && Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                if (!shouldShowRequestPermissionRationale(android.Manifest.permission.POST_NOTIFICATIONS)) {
                    // User previously permanently denied -> open system notification settings directly
                    openNotificationSettingsInternal()
                }
            }
            pendingNotifResult?.success(granted)
            pendingNotifResult = null
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == VPN_REQUEST_CODE) {
            val granted = (resultCode == Activity.RESULT_OK)
            pendingResult?.success(granted)
            pendingResult = null
        } else if (requestCode == ROLE_BROWSER_REQUEST_CODE) {
            val isGranted = (resultCode == Activity.RESULT_OK) || isDefaultBrowser()
            pendingRoleResult?.success(if (isGranted) "GRANTED" else "DENIED")
            pendingRoleResult = null
        }
    }
}
