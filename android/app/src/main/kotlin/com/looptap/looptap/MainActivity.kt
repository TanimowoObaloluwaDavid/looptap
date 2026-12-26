package com.looptap.looptap

import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val methodChannelName = "looptap/native"
    private val eventChannelName = "looptap/events"

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        NativeBridge.mainHandler = Handler(Looper.getMainLooper())
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        NativeBridge.mainHandler = Handler(Looper.getMainLooper())

        val methodChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, methodChannelName)
        methodChannel.setMethodCallHandler { call, result ->
            val service = AutoClickerService.instance
            try {
                when (call.method) {
                    "getStatus" -> result.success(service?.statusMap() ?: AutoClickerService.idleStatus(false))
                    "isEngineEnabled" -> result.success(service != null)
                    "getScreenInfo" -> result.success(screenInfo())
                    "startRecording" -> {
                        val countdown = (call.argument<Int>("countdownMs") ?: 4000).coerceIn(0, 10000)
                        val manualStart = call.argument<Boolean>("manualStart") ?: false
                        result.success(service?.startRecording(countdown, manualStart) ?: false)
                    }
                    "stopRecording" -> {
                        service?.stopRecording()
                        result.success(true)
                    }
                    "startPlayback" -> {
                        val macro = call.argument<String>("macro")
                        val options = call.argument<String>("options")
                        if (macro == null || options == null) {
                            result.success(false)
                        } else {
                            result.success(service?.startPlayback(macro, options) ?: false)
                        }
                    }
                    "stopPlayback" -> {
                        service?.stopPlayback()
                        result.success(true)
                    }
                    "getLastRecording" -> result.success(service?.lastRecordingJson)
                    "openAccessibilitySettings" -> {
                        val intent = Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS)
                            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        startActivity(intent)
                        result.success(true)
                    }
                    "openAppDetails" -> {
                        val intent = Intent(
                            Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                            Uri.parse("package:$packageName")
                        ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        startActivity(intent)
                        result.success(true)
                    }
                    "minimizeApp" -> {
                        moveTaskToBack(true)
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            } catch (error: Exception) {
                result.error("native_error", error.message, null)
            }
        }

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, eventChannelName).setStreamHandler(
            object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    NativeBridge.events = events
                    val status = AutoClickerService.instance?.statusMap()
                        ?: AutoClickerService.idleStatus(false)
                    events?.success(status)
                }

                override fun onCancel(arguments: Any?) {
                    NativeBridge.events = null
                }
            }
        )
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        NativeBridge.events = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    private fun screenInfo(): Map<String, Any> {
        val windowManager = getSystemService(WINDOW_SERVICE) as WindowManager
        val width: Int
        val height: Int
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            val bounds = windowManager.currentWindowMetrics.bounds
            width = bounds.width()
            height = bounds.height()
        } else {
            val size = android.graphics.Point()
            @Suppress("DEPRECATION")
            windowManager.defaultDisplay.getRealSize(size)
            width = size.x
            height = size.y
        }
        return mapOf(
            "width" to width,
            "height" to height,
            "density" to resources.displayMetrics.density.toDouble()
        )
    }
}
