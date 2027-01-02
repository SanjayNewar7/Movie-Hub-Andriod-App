package com.sanjaya.moviehub.moviehub

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import android.app.PictureInPictureParams
import android.content.res.Configuration
import android.content.pm.PackageManager
import android.content.pm.ApplicationInfo
import android.os.Build
import android.util.Rational
import android.graphics.Rect
import android.app.PendingIntent
import android.app.RemoteAction
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.graphics.drawable.Icon
import androidx.core.view.WindowCompat
import androidx.core.view.WindowInsetsCompat
import androidx.core.view.WindowInsetsControllerCompat
import androidx.work.Constraints
import androidx.work.ExistingPeriodicWorkPolicy
import androidx.work.NetworkType
import androidx.work.PeriodicWorkRequestBuilder
import androidx.work.WorkManager
import java.util.concurrent.TimeUnit

class MainActivity : FlutterActivity() {
    private var pipChannel: MethodChannel? = null
    private var resolutionChannel: MethodChannel? = null
    private var inboxChannel: MethodChannel? = null
    private var playing = false
    private var fullscreen = false

    private fun updateSystemBars() {
        val controller = WindowCompat.getInsetsController(window, window.decorView)
        controller.systemBarsBehavior = WindowInsetsControllerCompat.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE
        if (fullscreen) controller.hide(WindowInsetsCompat.Type.systemBars())
        else controller.show(WindowInsetsCompat.Type.systemBars())
    }

    override fun onWindowFocusChanged(hasFocus: Boolean) {
        super.onWindowFocusChanged(hasFocus)
        if (hasFocus && fullscreen) updateSystemBars()
    }
    private val toggleAction = "com.sanjaya.moviehub.PIP_TOGGLE"
    private val pipReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) {
            if (intent.action == toggleAction) pipChannel?.invokeMethod("togglePlayback", null)
        }
    }
    private var receiverRegistered = false

    private fun scheduleBackgroundChecks() {
        val work = PeriodicWorkRequestBuilder<ResolutionWorker>(15, TimeUnit.MINUTES)
            .setConstraints(Constraints.Builder()
                .setRequiredNetworkType(NetworkType.CONNECTED).build()).build()
        WorkManager.getInstance(applicationContext).enqueueUniquePeriodicWork(
            "moviehub_report_resolutions", ExistingPeriodicWorkPolicy.KEEP, work)
    }

    private fun supportsPip(): Boolean = Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
        packageManager.hasSystemFeature(PackageManager.FEATURE_PICTURE_IN_PICTURE)

    private fun pipParams(): PictureInPictureParams {
        val builder = PictureInPictureParams.Builder().setAspectRatio(Rational(16, 9))
        val toggle = PendingIntent.getBroadcast(this, 0,
            Intent(toggleAction).setPackage(packageName),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        builder.setActions(listOf(RemoteAction(
            Icon.createWithResource(this, if (playing) android.R.drawable.ic_media_pause else android.R.drawable.ic_media_play),
            if (playing) "Pause" else "Play", "Toggle movie playback", toggle)))
        val view = window.decorView
        if (view.width > 0 && view.height > 0) {
            val height = minOf(view.height, view.width * 9 / 16)
            val width = minOf(view.width, height * 16 / 9)
            val left = (view.width - width) / 2
            val top = (view.height - height) / 2
            builder.setSourceRectHint(Rect(left, top, left + width, top + height))
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            builder.setAutoEnterEnabled(playing).setSeamlessResizeEnabled(true)
        }
        return builder.build()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        if (!receiverRegistered) {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                registerReceiver(pipReceiver, IntentFilter(toggleAction), Context.RECEIVER_NOT_EXPORTED)
            } else {
                @Suppress("DEPRECATION")
                registerReceiver(pipReceiver, IntentFilter(toggleAction))
            }
            receiverRegistered = true
        }
        pipChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "moviehub/pip")
        resolutionChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "moviehub/resolutions")
        inboxChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "moviehub/inbox")
        inboxChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "version" -> {
                    val info = packageManager.getPackageInfo(packageName, 0)
                    val build = if (Build.VERSION.SDK_INT >= 28) info.longVersionCode else {
                        @Suppress("DEPRECATION")
                        info.versionCode.toLong()
                    }
                    result.success(mapOf("versionName" to (info.versionName ?: "1.0"), "buildNumber" to build.toInt(),
                        "distribution" to if (applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE != 0) "debug" else "release"))
                }
                "configure" -> {
                    val args = call.arguments as? Map<*, *>
                    val id = args?.get("installationId") as? String
                    val token = args?.get("token") as? String
                    val apiBaseUrl = args?.get("apiBaseUrl") as? String
                    if (id?.matches(Regex("[A-Za-z0-9_-]{16,80}")) == true &&
                        token?.matches(Regex("[a-f0-9]{64}")) == true &&
                        apiBaseUrl in listOf("https://moviehub2026.netlify.app/api", "https://deploy-preview-1--moviehub2026.netlify.app/api")) {
                        getSharedPreferences("moviehub_inbox", MODE_PRIVATE).edit()
                            .putString("installationId", id).putString("token", token)
                            .putString("apiBaseUrl", apiBaseUrl).apply()
                        scheduleBackgroundChecks()
                        result.success(null)
                    } else result.error("INVALID_INBOX", "Invalid device registration", null)
                }
                "initialAction" -> {
                    result.success(intent?.getStringExtra("inboxAction"))
                    intent?.removeExtra("inboxAction")
                }
                else -> result.notImplemented()
            }
        }
        resolutionChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "initialMovie" -> {
                    result.success(intent?.getStringExtra("resolutionMovieId"))
                    intent?.removeExtra("resolutionMovieId")
                }
                "registerReceipt" -> {
                    val args = call.arguments as? Map<*, *>
                    val id = args?.get("id") as? String
                    val receipt = args?.get("receipt") as? String
                    if (id?.matches(Regex("report_[a-zA-Z0-9_-]{1,120}")) == true &&
                        receipt?.matches(Regex("[a-f0-9]{64}")) == true) {
                        getSharedPreferences("moviehub_report_receipts", MODE_PRIVATE)
                            .edit().putString(id, receipt).apply()
                        scheduleBackgroundChecks()
                        result.success(null)
                    } else result.error("INVALID_RECEIPT", "Invalid report receipt", null)
                }
                else -> result.notImplemented()
            }
        }
        window.decorView.addOnLayoutChangeListener { _, _, _, _, _, _, _, _, _ ->
            if (playing && supportsPip() && !isInPictureInPictureMode) {
                setPictureInPictureParams(pipParams())
            }
        }
        pipChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "setFullscreen" -> {
                    fullscreen = call.arguments as? Boolean ?: false
                    updateSystemBars()
                    result.success(null)
                }
                "supported" -> result.success(supportsPip())
                "setPlaying" -> {
                    playing = call.arguments as? Boolean ?: false
                    if (supportsPip()) setPictureInPictureParams(pipParams())
                    result.success(null)
                }
                "enter" -> {
                    if (supportsPip()) {
                        try { result.success(enterPictureInPictureMode(pipParams())) }
                        catch (_: IllegalStateException) { result.success(false) }
                    } else result.success(false)
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun onUserLeaveHint() {
        super.onUserLeaveHint()
        if (playing && supportsPip() && Build.VERSION.SDK_INT < Build.VERSION_CODES.S) {
            enterPictureInPictureMode(pipParams())
        }
    }

    override fun onPictureInPictureModeChanged(inPip: Boolean, newConfig: Configuration) {
        super.onPictureInPictureModeChanged(inPip, newConfig)
        if (!inPip && fullscreen) window.decorView.post { updateSystemBars() }
        pipChannel?.invokeMethod("modeChanged", inPip)
    }

    override fun onDestroy() {
        if (receiverRegistered) unregisterReceiver(pipReceiver)
        pipChannel?.setMethodCallHandler(null)
        resolutionChannel?.setMethodCallHandler(null)
        inboxChannel?.setMethodCallHandler(null)
        super.onDestroy()
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        intent.getStringExtra("resolutionMovieId")?.let { movieId ->
            resolutionChannel?.invokeMethod("resolvedMovie", movieId)
            intent.removeExtra("resolutionMovieId")
        }
        intent.getStringExtra("inboxAction")?.let { action ->
            inboxChannel?.invokeMethod("openAction", action)
            intent.removeExtra("inboxAction")
        }
    }
}
