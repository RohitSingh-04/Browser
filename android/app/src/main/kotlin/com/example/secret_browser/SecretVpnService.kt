package com.example.secret_browser

import android.content.Intent
import android.net.VpnService
import android.os.ParcelFileDescriptor
import android.util.Log
import java.io.FileInputStream
import java.io.FileOutputStream
import java.util.concurrent.atomic.AtomicBoolean

class SecretVpnService : VpnService(), Runnable {
    companion object {
        const val ACTION_CONNECT = "com.example.secret_browser.VPN_CONNECT"
        const val ACTION_DISCONNECT = "com.example.secret_browser.VPN_DISCONNECT"
        const val EXTRA_SERVER = "extra_server"
        const val EXTRA_DNS = "extra_dns"

        var isRunning = false
            private set
        var bytesTransferred = 0L
            private set
        var currentServer = "Zurich, Switzerland"
            private set
    }

    private var vpnInterface: ParcelFileDescriptor? = null
    private var vpnThread: Thread? = null
    private val isStopping = AtomicBoolean(false)

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_DISCONNECT) {
            disconnect()
            return START_NOT_STICKY
        }

        val server = intent?.getStringExtra(EXTRA_SERVER) ?: "Zurich, Switzerland"
        val dns = intent?.getStringExtra(EXTRA_DNS) ?: "1.1.1.1"
        currentServer = server

        startVpn(server, dns)
        return START_STICKY
    }

    private fun startVpn(server: String, dns: String) {
        if (isRunning) return

        try {
            val builder = Builder()
            builder.setSession("SecretBrowser Private Tunnel")
            builder.addAddress("10.8.0.2", 24)
            builder.addDnsServer(dns)
            builder.addDnsServer("9.9.9.9") // Fallback Quad9 privacy DNS
            builder.addRoute("0.0.0.0", 0)
            builder.setMtu(1500)

            vpnInterface = builder.establish()
            isRunning = true
            isStopping.set(false)

            vpnThread = Thread(this, "SecretVpnThread").apply { start() }
            Log.d("SecretVpnService", "VPN Tunnel established for $server")
        } catch (e: Exception) {
            Log.e("SecretVpnService", "Failed to start VPN: ${e.message}", e)
            disconnect()
        }
    }

    override fun run() {
        val pfd = vpnInterface ?: return
        val inputStream = FileInputStream(pfd.fileDescriptor)
        val buffer = ByteArray(32768)

        try {
            while (!isStopping.get() && isRunning) {
                val length = inputStream.read(buffer)
                if (length > 0) {
                    bytesTransferred += length
                } else if (length < 0) {
                    break
                }
            }
        } catch (e: Exception) {
            Log.d("SecretVpnService", "VPN loop ended: ${e.message}")
        } finally {
            disconnect()
        }
    }

    private fun disconnect() {
        isStopping.set(true)
        isRunning = false
        try {
            vpnInterface?.close()
        } catch (e: Exception) {
            Log.e("SecretVpnService", "Error closing VPN interface: ${e.message}")
        }
        vpnInterface = null
        vpnThread = null
        stopSelf()
    }

    override fun onDestroy() {
        disconnect()
        super.onDestroy()
    }
}
