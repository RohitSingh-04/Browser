package com.example.secret_browser

import android.app.Activity
import android.content.Intent
import android.net.VpnService
import android.webkit.CookieManager
import android.webkit.WebStorage
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val VPN_CHANNEL = "com.example.secret_browser/vpn"
    private val VPN_REQUEST_CODE = 2026
    private var pendingResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, VPN_CHANNEL).setMethodCallHandler { call, result ->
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
                    val server = call.argument<String>("server") ?: "Zurich, Switzerland"
                    val dns = call.argument<String>("dns") ?: "1.1.1.1"
                    val intent = Intent(this, SecretVpnService::class.java).apply {
                        action = SecretVpnService.ACTION_CONNECT
                        putExtra(SecretVpnService.EXTRA_SERVER, server)
                        putExtra(SecretVpnService.EXTRA_DNS, dns)
                    }
                    startService(intent)
                    result.success(true)
                }
                "stopVpn" -> {
                    val intent = Intent(this, SecretVpnService::class.java).apply {
                        action = SecretVpnService.ACTION_DISCONNECT
                    }
                    startService(intent)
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
                            CookieManager.getInstance().removeAllCookies(null)
                            CookieManager.getInstance().removeSessionCookies(null)
                            CookieManager.getInstance().flush()
                            WebStorage.getInstance().deleteAllData()

                            cacheDir.deleteRecursively()
                            codeCacheDir.deleteRecursively()
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("CLEANUP_ERROR", e.message, null)
                        }
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == VPN_REQUEST_CODE) {
            val granted = (resultCode == Activity.RESULT_OK)
            pendingResult?.success(granted)
            pendingResult = null
        }
    }
}
