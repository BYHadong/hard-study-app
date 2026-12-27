package com.hardstudy.hard_study_app

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.Service
import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager
import android.content.Context
import android.content.Intent
import android.net.wifi.WifiManager
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import java.util.concurrent.ConcurrentHashMap

/**
 * Foreground watcher that ONLY activates gate quiz redirects when connected
 * to the configured home Wi-Fi SSID.
 */
class GateWatcherService : Service() {
    companion object {
        const val ACTION_START = "com.hardstudy.hard_study_app.START_WATCHER"
        const val EXTRA_HOME_SSID = "home_wifi_ssid"
        const val EXTRA_BLOCKED_PACKAGES = "blocked_packages"
        private const val CHANNEL_ID = "hard_study_gate_channel"
        private const val NOTIFICATION_ID = 8765
        private const val POLL_INTERVAL_MS = 2500L

        @Volatile
        var isRunning: Boolean = false
            private set

        private val tempUnlocks = ConcurrentHashMap<String, Long>()

        fun grantTempUnlock(packageName: String, minutes: Int) {
            val expiresAt = System.currentTimeMillis() + (minutes * 60_000L)
            tempUnlocks[packageName] = expiresAt
        }
    }

    private val handler = Handler(Looper.getMainLooper())
    private var homeSsid: String = ""
    private var blockedPackages: Set<String> = emptySet()
    private var lastPromptAtMs: Long = 0L

    private val pollRunnable = object : Runnable {
        override fun run() {
            if (!isRunning) return
            try {
                checkForegroundApp()
            } catch (_: Exception) {
                // Keep watcher alive on transient OS errors.
            }
            handler.postDelayed(this, POLL_INTERVAL_MS)
        }
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        homeSsid = intent?.getStringExtra(EXTRA_HOME_SSID)?.trim() ?: ""
        val list = intent?.getStringArrayListExtra(EXTRA_BLOCKED_PACKAGES)
        if (list != null) {
            blockedPackages = list.map { it.trim() }.filter { it.isNotEmpty() }.toSet()
        }

        ensureNotificationChannel()
        startForeground(NOTIFICATION_ID, buildNotification())
        if (!isRunning) {
            isRunning = true
            handler.post(pollRunnable)
        }
        return START_STICKY
    }

    override fun onDestroy() {
        isRunning = false
        handler.removeCallbacks(pollRunnable)
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null

    private fun checkForegroundApp() {
        if (homeSsid.isEmpty() || blockedPackages.isEmpty()) return
        val currentSsid = readCurrentWifiSsid() ?: return
        if (!currentSsid.equals(homeSsid, ignoreCase = true)) return

        val fgPackage = detectForegroundPackage() ?: return
        if (fgPackage == packageName) return
        if (!blockedPackages.contains(fgPackage)) return

        val now = System.currentTimeMillis()
        val unlockedUntil = tempUnlocks[fgPackage] ?: 0L
        if (now < unlockedUntil) return
        if (now - lastPromptAtMs < 5_000L) return

        lastPromptAtMs = now
        val launchIntent = Intent(this, MainActivity::class.java).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP)
            putExtra(MainActivity.EXTRA_GATE_PACKAGE, fgPackage)
        }
        startActivity(launchIntent)
    }

    @Suppress("DEPRECATION")
    private fun readCurrentWifiSsid(): String? {
        return try {
            val wifiManager = applicationContext.getSystemService(Context.WIFI_SERVICE) as WifiManager
            val raw = wifiManager.connectionInfo?.ssid ?: return null
            val cleaned = raw.trim().removePrefix("\"").removeSuffix("\"")
            if (cleaned.isBlank() || cleaned == "<unknown ssid>") null else cleaned
        } catch (_: Exception) {
            null
        }
    }

    private fun detectForegroundPackage(): String? {
        val usm = getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
        val end = System.currentTimeMillis()
        val start = end - 10_000L
        val events = usm.queryEvents(start, end)
        val event = UsageEvents.Event()
        var lastPkg: String? = null
        while (events.hasNextEvent()) {
            events.getNextEvent(event)
            if (event.eventType == UsageEvents.Event.ACTIVITY_RESUMED ||
                @Suppress("DEPRECATION")
                event.eventType == UsageEvents.Event.MOVE_TO_FOREGROUND
            ) {
                lastPkg = event.packageName
            }
        }
        return lastPkg
    }

    private fun ensureNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "Hard Study Gate Watcher",
                NotificationManager.IMPORTANCE_LOW
            )
            val nm = getSystemService(NotificationManager::class.java)
            nm.createNotificationChannel(channel)
        }
    }

    private fun buildNotification(): Notification {
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }
        return builder
            .setContentTitle("Hard Study 집 Wi-Fi 게이트 동작 중")
            .setContentText("설정된 집 Wi-Fi에서만 차단 앱을 확인합니다.")
            .setSmallIcon(android.R.drawable.ic_lock_idle_lock)
            .setOngoing(true)
            .build()
    }
}
