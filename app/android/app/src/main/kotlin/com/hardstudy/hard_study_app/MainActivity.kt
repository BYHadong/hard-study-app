package com.hardstudy.hard_study_app

import android.app.AppOpsManager
import android.content.Context
import android.content.Intent
import android.media.MediaPlayer
import android.media.MediaRecorder
import android.net.Uri
import android.net.wifi.WifiManager
import android.os.Build
import android.os.Process
import android.provider.Settings
import android.util.Base64
import java.io.File
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        const val CHANNEL = "com.hardstudy/gate"
        const val EXTRA_GATE_PACKAGE = "extra_gate_package"
    }

    private var pendingGatePackage: String? = null
    private var mediaPlayer: MediaPlayer? = null
    private var mediaRecorder: MediaRecorder? = null
    private var recordedFile: File? = null

    override fun onCreate(savedInstanceState: android.os.Bundle?) {
        super.onCreate(savedInstanceState)
        captureGateIntent(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        captureGateIntent(intent)
    }

    private fun captureGateIntent(intent: Intent?) {
        val pkg = intent?.getStringExtra(EXTRA_GATE_PACKAGE)
        if (!pkg.isNullOrBlank()) {
            pendingGatePackage = pkg
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getCurrentWifiSsid" -> {
                        result.success(readCurrentWifiSsid())
                    }
                    "hasUsageStatsPermission" -> {
                        result.success(checkUsageStatsPermission())
                    }
                    "hasOverlayPermission" -> {
                        result.success(checkOverlayPermission())
                    }
                    "openUsageStatsSettings" -> {
                        startActivity(Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS).apply {
                            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        })
                        result.success(true)
                    }
                    "openOverlaySettings" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                            val intent = Intent(
                                Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                                Uri.parse("package:$packageName")
                            ).apply {
                                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            }
                            startActivity(intent)
                        }
                        result.success(true)
                    }
                    "startWatcher" -> {
                        val homeSsid = call.argument<String>("home_wifi_ssid") ?: ""
                        val packages = call.argument<List<String>>("blocked_packages") ?: emptyList()
                        val serviceIntent = Intent(this, GateWatcherService::class.java).apply {
                            action = GateWatcherService.ACTION_START
                            putExtra(GateWatcherService.EXTRA_HOME_SSID, homeSsid)
                            putStringArrayListExtra(
                                GateWatcherService.EXTRA_BLOCKED_PACKAGES,
                                ArrayList(packages)
                            )
                        }
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                            startForegroundService(serviceIntent)
                        } else {
                            startService(serviceIntent)
                        }
                        result.success(true)
                    }
                    "stopWatcher" -> {
                        stopService(Intent(this, GateWatcherService::class.java))
                        result.success(true)
                    }
                    "isWatcherRunning" -> {
                        result.success(GateWatcherService.isRunning)
                    }
                    "grantTempUnlock" -> {
                        val pkg = call.argument<String>("package_name") ?: ""
                        val minutes = call.argument<Int>("minutes") ?: 15
                        if (pkg.isNotBlank()) {
                            GateWatcherService.grantTempUnlock(pkg, minutes)
                        }
                        result.success(true)
                    }
                    "consumePendingGatePackage" -> {
                        val pkg = pendingGatePackage
                        pendingGatePackage = null
                        result.success(pkg)
                    }
                    "openExternalUrl" -> {
                        val url = call.argument<String>("url") ?: ""
                        val ok = try {
                            val parsed = Uri.parse(url)
                            val scheme = parsed.scheme?.lowercase()
                            if (scheme == "http" || scheme == "https") {
                                val viewIntent = Intent(Intent.ACTION_VIEW, parsed).apply {
                                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                                }
                                startActivity(viewIntent)
                                true
                            } else {
                                false
                            }
                        } catch (_: Exception) {
                            false
                        }
                        result.success(ok)
                    }
                    "playAudioFile" -> {
                        val path = call.argument<String>("path") ?: ""
                        val ok = try {
                            mediaPlayer?.release()
                            mediaPlayer = MediaPlayer().apply {
                                setDataSource(path)
                                prepare()
                                start()
                            }
                            true
                        } catch (_: Exception) {
                            false
                        }
                        result.success(ok)
                    }
                    "stopAudioFile" -> {
                        try {
                            mediaPlayer?.stop()
                            mediaPlayer?.release()
                            mediaPlayer = null
                        } catch (_: Exception) {}
                        result.success(true)
                    }
                    "startMicRecording" -> {
                        val ok = try {
                            val outFile = File(cacheDir, "hard_study_mic.m4a")
                            if (outFile.exists()) outFile.delete()
                            recordedFile = outFile
                            val recorder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                                MediaRecorder(this)
                            } else {
                                @Suppress("DEPRECATION")
                                MediaRecorder()
                            }
                            recorder.apply {
                                setAudioSource(MediaRecorder.AudioSource.MIC)
                                setOutputFormat(MediaRecorder.OutputFormat.MPEG_4)
                                setAudioEncoder(MediaRecorder.AudioEncoder.AAC)
                                setAudioSamplingRate(16000)
                                setAudioEncodingBitRate(64000)
                                setOutputFile(outFile.absolutePath)
                                prepare()
                                start()
                            }
                            mediaRecorder = recorder
                            true
                        } catch (_: Exception) {
                            false
                        }
                        result.success(ok)
                    }
                    "getMicAmplitude" -> {
                        val amp = try {
                            mediaRecorder?.maxAmplitude ?: 0
                        } catch (_: Exception) {
                            0
                        }
                        result.success(amp)
                    }
                    "stopMicRecording" -> {
                        val b64 = try {
                            mediaRecorder?.apply {
                                stop()
                                release()
                            }
                            mediaRecorder = null
                            val f = recordedFile
                            if (f != null && f.exists()) {
                                Base64.encodeToString(f.readBytes(), Base64.NO_WRAP)
                            } else {
                                null
                            }
                        } catch (_: Exception) {
                            mediaRecorder?.release()
                            mediaRecorder = null
                            null
                        }
                        result.success(b64)
                    }
                    else -> result.notImplemented()
                }
            }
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

    private fun checkUsageStatsPermission(): Boolean {
        val appOps = getSystemService(Context.APP_OPS_SERVICE) as AppOpsManager
        val mode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            appOps.unsafeCheckOpNoThrow(
                AppOpsManager.OPSTR_GET_USAGE_STATS,
                Process.myUid(),
                packageName
            )
        } else {
            @Suppress("DEPRECATION")
            appOps.checkOpNoThrow(
                AppOpsManager.OPSTR_GET_USAGE_STATS,
                Process.myUid(),
                packageName
            )
        }
        return mode == AppOpsManager.MODE_ALLOWED
    }

    private fun checkOverlayPermission(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            Settings.canDrawOverlays(this)
        } else {
            true
        }
    }
}
