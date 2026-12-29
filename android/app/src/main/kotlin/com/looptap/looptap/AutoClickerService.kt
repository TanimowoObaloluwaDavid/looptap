package com.looptap.looptap

import android.accessibilityservice.AccessibilityService
import android.accessibilityservice.GestureDescription
import android.content.Context
import android.content.Intent
import android.content.res.Configuration
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Path
import android.graphics.PixelFormat
import android.graphics.Point
import android.graphics.PointF
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.util.TypedValue
import android.view.Gravity
import android.view.MotionEvent
import android.view.View
import android.view.WindowManager
import android.view.accessibility.AccessibilityEvent
import android.widget.LinearLayout
import android.widget.TextView
import org.json.JSONArray
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.TimeZone
import java.util.UUID
import kotlin.math.abs
import kotlin.math.ceil
import kotlin.math.hypot
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt

/**
 * The gesture engine behind LoopTap.
 *
 * Recording: a transparent accessibility overlay receives touches, stores them as timed strokes,
 * and forwards each stroke to the app underneath with dispatchGesture().
 * Playback: recorded strokes are re-dispatched on their original timeline, optionally looped,
 * sped up, delayed, or stopped after a loop count / time limit.
 */
class AutoClickerService : AccessibilityService() {

    companion object {
        @Volatile
        var instance: AutoClickerService? = null
            private set

        private const val MIN_TOUCH_MS = 24L
        private const val FORWARD_GATE_MS = 34L
        private const val FORWARD_WATCHDOG_MS = 350L
        private const val MAX_POINTS_PER_STROKE = 4000

        private const val COLOR_INK = 0xFF15171C.toInt()
        private const val COLOR_PANEL = 0xF515171C.toInt()
        private const val COLOR_TEXT = 0xFFF5F1E8.toInt()
        private const val COLOR_MUTED = 0xFF9A9FAB.toInt()
        private const val COLOR_ACCENT = 0xFFFF6B3D.toInt()
        private const val COLOR_REC = 0xFFFF4D3D.toInt()
        private const val COLOR_MINT = 0xFF9EE7C0.toInt()

        fun idleStatus(engine: Boolean): Map<String, Any?> = linkedMapOf(
            "engine" to engine,
            "state" to "idle",
            "mode" to null,
            "loop" to 0,
            "loops" to -1,
            "strokeCount" to 0,
            "secondsLeft" to 0
        )
    }

    private enum class EngineState { IDLE, COUNTDOWN_RECORD, RECORDING, COUNTDOWN_PLAY, PLAYING }

    private data class RecordedPoint(val x: Float, val y: Float, val t: Long)

    private data class RawStroke(
        val downUptime: Long,
        val endUptime: Long,
        val points: List<RecordedPoint>
    )

    private data class RecordedStroke(
        val startMs: Long,
        val durationMs: Long,
        val points: List<RecordedPoint>
    )

    private data class PlaybackStroke(
        val startMs: Long,
        val durationMs: Long,
        val path: Path
    )

    private data class PlaybackMacro(
        val name: String,
        val strokes: List<PlaybackStroke>,
        val cycleDurationMs: Long
    )

    private data class PlaybackOptions(
        val mode: String,
        val loopCount: Int,
        val durationMs: Long,
        val speed: Double,
        val repeatDelayMs: Long,
        val countdownMs: Int,
        val manualStart: Boolean = false
    )

    private var handler: Handler? = null
    private var windowManager: WindowManager? = null

    private var screenWidthPx = 1080
    private var screenHeightPx = 2400

    private var state = EngineState.IDLE
    private var mode: String? = null
    private var sessionToken = 0L
    private var sessionEndsAt = 0L
    private var lastCountdownNumber = -1
    /** True while a manual session is parked on the pill waiting for START. */
    private var manualWaiting = false

    // --- Recording ---
    private var captureView: CaptureView? = null
    private var captureParams: WindowManager.LayoutParams? = null
    private var captureTouchable = false
    private var acceptingTouches = false
    private var recordingStrokes = ArrayList<RecordedStroke>()
    private var recordBaseUptime = 0L
    private var forwardSeq = 0L

    // --- Playback ---
    private var activePlayback: PlaybackMacro? = null
    private var activeOptions: PlaybackOptions? = null
    private var currentLoop = 0
    private var playbackDeadlineUptime = 0L

    // --- Overlay pill ---
    private var pill: FloatingPill? = null
    private var pillParams: WindowManager.LayoutParams? = null
    private var dragOriginX = 0
    private var dragOriginY = 0
    private var dragDownRawX = 0f
    private var dragDownRawY = 0f

    /** Latest finished recording. Kept in memory so Flutter can recover it after resuming. */
    @Volatile
    var lastRecordingJson: String? = null
        private set

    override fun onServiceConnected() {
        super.onServiceConnected()
        instance = this
        handler = Handler(Looper.getMainLooper())
        windowManager = getSystemService(WINDOW_SERVICE) as WindowManager
        readScreenSize()
        emitStatus()
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) = Unit

    override fun onInterrupt() = Unit

    override fun onConfigurationChanged(newConfig: Configuration) {
        super.onConfigurationChanged(newConfig)
        readScreenSize()
    }

    override fun onUnbind(intent: Intent?): Boolean {
        shutdown()
        return super.onUnbind(intent)
    }

    override fun onDestroy() {
        shutdown()
        super.onDestroy()
    }

    private fun shutdown() {
        handler?.removeCallbacksAndMessages(null)
        sessionToken++
        state = EngineState.IDLE
        mode = null
        manualWaiting = false
        removeOverlays()
        clearPlayback()
        if (instance === this) {
            instance = null
        }
        NativeBridge.emit(idleStatus(false))
    }

    // ---------------------------------------------------------------------------------------------
    // Public entry points (called from MainActivity on the main thread)
    // ---------------------------------------------------------------------------------------------

    fun statusMap(): Map<String, Any?> {
        val map = linkedMapOf<String, Any?>(
            "engine" to true,
            "state" to stateName(),
            "mode" to mode,
            "loop" to currentLoop,
            "loops" to (activeOptions?.takeIf { it.mode == "count" }?.loopCount ?: -1),
            "strokeCount" to when (state) {
                EngineState.RECORDING, EngineState.COUNTDOWN_RECORD -> recordingStrokes.size
                EngineState.PLAYING, EngineState.COUNTDOWN_PLAY ->
                    activePlayback?.strokes?.size ?: 0
                EngineState.IDLE -> 0
            },
            "secondsLeft" to when (state) {
                EngineState.COUNTDOWN_RECORD, EngineState.COUNTDOWN_PLAY -> {
                    if (manualWaiting) 0
                    else ceil(max(0L, sessionEndsAt - SystemClock.uptimeMillis()) / 1000.0).toInt()
                }
                EngineState.PLAYING -> if (activeOptions?.mode == "duration") {
                    ceil(max(0L, playbackDeadlineUptime - SystemClock.uptimeMillis()) / 1000.0).toInt()
                } else 0
                EngineState.IDLE, EngineState.RECORDING -> 0
            }
        )
        return map
    }

    fun startRecording(countdownMs: Int, manualStart: Boolean = false): Boolean {
        if (state != EngineState.IDLE) return false
        val h = handler ?: return false
        val wm = windowManager ?: return false

        sessionToken++
        val token = sessionToken
        manualWaiting = false
        readScreenSize()
        mode = "record"
        recordingStrokes = ArrayList()
        currentLoop = 0
        clearPlayback()

        // Capture layer goes in first so the pill sits above it.
        val params = buildCaptureParams()
        val view = CaptureView(this) { raw -> onRawStroke(raw) }
        view.accepting = false
        view.visibility = View.INVISIBLE
        try {
            wm.addView(view, params)
        } catch (_: Exception) {
            mode = null
            return false
        }
        captureView = view
        captureParams = params
        captureTouchable = false
        acceptingTouches = false

        addPill()
        if (manualStart) {
            // Wait for the user to open the target app and tap START on the
            // pill. No timer runs, so the window never expires on its own.
            state = EngineState.COUNTDOWN_RECORD
            manualWaiting = true
            sessionEndsAt = 0L
            lastCountdownNumber = -1
            showReadyPill("record")
            emitStatus()
        } else if (countdownMs <= 0) {
            beginRecordingCapture(token)
        } else {
            state = EngineState.COUNTDOWN_RECORD
            sessionEndsAt = SystemClock.uptimeMillis() + countdownMs
            lastCountdownNumber = -1
            tickRecordCountdown(token)
            emitStatus()
        }
        h.postDelayed({
            // Re-assert after the WindowManager round trip; harmless when already correct.
            if (token == sessionToken && state == EngineState.COUNTDOWN_RECORD) {
                applyCaptureTouchable(false)
            }
        }, 20)
        return true
    }

    fun stopRecording() {
        when (state) {
            EngineState.COUNTDOWN_RECORD, EngineState.RECORDING -> finishRecording()
            else -> Unit
        }
    }

    fun startPlayback(macroJson: String, optionsJson: String): Boolean {
        if (state != EngineState.IDLE) return false
        handler ?: return false
        val parsed = parsePlayback(macroJson, optionsJson) ?: return false

        sessionToken++
        val token = sessionToken
        val (macro, options) = parsed
        activePlayback = macro
        activeOptions = options
        mode = "play"
        currentLoop = 0
        playbackDeadlineUptime = 0L
        manualWaiting = false

        addPill()
        if (options.manualStart) {
            state = EngineState.COUNTDOWN_PLAY
            manualWaiting = true
            sessionEndsAt = 0L
            lastCountdownNumber = -1
            showReadyPill("play")
            emitStatus()
        } else if (options.countdownMs <= 0) {
            beginPlayback(token)
        } else {
            state = EngineState.COUNTDOWN_PLAY
            sessionEndsAt = SystemClock.uptimeMillis() + options.countdownMs
            lastCountdownNumber = -1
            tickPlayCountdown(token)
            emitStatus()
        }
        return true
    }

    fun stopPlayback() {
        when (state) {
            EngineState.COUNTDOWN_PLAY, EngineState.PLAYING -> finishPlayback("stopped")
            else -> Unit
        }
    }

    private fun stopActive() {
        when (state) {
            EngineState.COUNTDOWN_RECORD, EngineState.RECORDING -> finishRecording()
            EngineState.COUNTDOWN_PLAY, EngineState.PLAYING -> finishPlayback("stopped")
            EngineState.IDLE -> Unit
        }
    }

    /** START button on the pill; only fires while parked waiting for manual START. */
    private fun handlePillStart() {
        when (state) {
            EngineState.COUNTDOWN_RECORD -> {
                if (manualWaiting) {
                    manualWaiting = false
                    beginRecordingCapture(sessionToken)
                }
            }
            EngineState.COUNTDOWN_PLAY -> {
                if (manualWaiting) {
                    manualWaiting = false
                    beginPlayback(sessionToken)
                }
            }
            else -> Unit
        }
    }

    /**
     * STOP button on the pill. Recording finishes and closes; playback stops but
     * keeps the macro loaded on the pill so START can replay it without reopening the app.
     */
    private fun handlePillStop() {
        when (state) {
            EngineState.COUNTDOWN_RECORD, EngineState.RECORDING -> finishRecording()
            EngineState.COUNTDOWN_PLAY, EngineState.PLAYING -> parkPlayback("stopped")
            EngineState.IDLE -> Unit
        }
    }

    /** Close button on the pill: stop everything and remove the overlay. */
    private fun handlePillDismiss() {
        when (state) {
            EngineState.COUNTDOWN_RECORD, EngineState.RECORDING -> finishRecording()
            EngineState.COUNTDOWN_PLAY, EngineState.PLAYING -> finishPlayback("dismissed")
            EngineState.IDLE -> {
                removeOverlays()
                clearPlayback()
                emitStatus()
            }
        }
    }

    private fun showReadyPill(sessionMode: String) {
        if (sessionMode == "record") {
            pill?.setContent(
                title = "READY TO RECORD",
                subtitle = "Open target app · tap START",
                dotColor = COLOR_ACCENT,
                startEnabled = true,
                stopEnabled = false
            )
        } else {
            val name = activePlayback?.name ?: "Take"
            val speed = activeOptions?.let { speedLabel(it.speed) } ?: "1×"
            pill?.setContent(
                title = "READY TO PLAY",
                subtitle = "$name · $speed · tap START",
                dotColor = COLOR_MINT,
                startEnabled = true,
                stopEnabled = false
            )
        }
    }

    // ---------------------------------------------------------------------------------------------
    // Recording
    // ---------------------------------------------------------------------------------------------

    private fun tickRecordCountdown(token: Long) {
        val h = handler ?: return
        if (token != sessionToken || state != EngineState.COUNTDOWN_RECORD) return
        val remaining = sessionEndsAt - SystemClock.uptimeMillis()
        if (remaining <= 0) {
            beginRecordingCapture(token)
            return
        }
        val seconds = ceil(remaining / 1000.0).toInt().coerceAtLeast(1)
        if (seconds != lastCountdownNumber) {
            lastCountdownNumber = seconds
            pill?.setContent(
                title = "GET READY",
                subtitle = "${seconds}s · open your target app",
                dotColor = COLOR_ACCENT,
                startEnabled = false,
                stopEnabled = true
            )
        }
        h.postDelayed({ tickRecordCountdown(token) }, 100)
    }

    private fun beginRecordingCapture(token: Long) {
        if (token != sessionToken) return
        readScreenSize()
        recordingStrokes = ArrayList()
        recordBaseUptime = SystemClock.uptimeMillis()
        state = EngineState.RECORDING
        mode = "record"
        currentLoop = 0
        acceptingTouches = true
        applyCaptureTouchable(true)
        updateRecordingPill()
        emitStatus()
    }

    private fun onRawStroke(raw: RawStroke) {
        val h = handler ?: return
        if (state != EngineState.RECORDING) return
        val token = sessionToken
        val startMs = max(0L, raw.downUptime - recordBaseUptime)
        val durationMs = max(0L, raw.endUptime - raw.downUptime)
        val points = raw.points
        if (points.isEmpty()) return
        recordingStrokes.add(RecordedStroke(startMs, durationMs, points))
        updateRecordingPill()

        // Let the injected copy of this stroke pass through the capture layer to the app below.
        acceptingTouches = false
        applyCaptureTouchable(false)
        h.postDelayed({
            if (token != sessionToken || state != EngineState.RECORDING) return@postDelayed
            dispatchForwardAfterRelayout(raw, token)
        }, FORWARD_GATE_MS)
    }

    /**
     * WindowManager applies FLAG_NOT_TOUCHABLE asynchronously. Waiting two
     * animation frames before injecting the live stroke keeps the DOWN from
     * landing on our own now-invisible touch gate instead of the target app.
     */
    private fun dispatchForwardAfterRelayout(raw: RawStroke, token: Long) {
        if (token != sessionToken || state != EngineState.RECORDING) return
        val view = captureView
        if (view == null || !view.isAttachedToWindow) {
            forwardLiveStroke(raw, token)
            return
        }
        view.postOnAnimation {
            if (token != sessionToken || state != EngineState.RECORDING) return@postOnAnimation
            view.postOnAnimation {
                if (token == sessionToken && state == EngineState.RECORDING) {
                    forwardLiveStroke(raw, token)
                }
            }
        }
    }

    private fun forwardLiveStroke(raw: RawStroke, token: Long) {
        val h = handler ?: return
        if (token != sessionToken || state != EngineState.RECORDING) return
        val path = buildPath(raw.points)
        val duration = max(MIN_TOUCH_MS, raw.endUptime - raw.downUptime).coerceAtMost(30000L)
        val gesture = GestureDescription.Builder()
            .addStroke(GestureDescription.StrokeDescription(path, 0L, duration))
            .build()

        val seq = ++forwardSeq
        var restored = false
        var watchdog: Runnable? = null
        val restore = {
            watchdog?.let { h.removeCallbacks(it) }
            if (!restored) {
                restored = true
                if (seq == forwardSeq && token == sessionToken && state == EngineState.RECORDING) {
                    acceptingTouches = true
                    applyCaptureTouchable(true)
                }
            }
        }
        // If the platform ever drops a GestureResultCallback, the overlay must
        // still become touchable again or recording would silently stop learning.
        watchdog = Runnable { restore() }.also {
            h.postDelayed(it, duration + FORWARD_WATCHDOG_MS)
        }

        val accepted = try {
            dispatchGesture(
                gesture,
                object : GestureResultCallback() {
                    override fun onCompleted(gestureDescription: GestureDescription?) = restore()
                    override fun onCancelled(gestureDescription: GestureDescription?) = restore()
                },
                h
            )
        } catch (_: Exception) {
            false
        }
        if (!accepted) restore()
    }

    private fun updateRecordingPill() {
        val count = recordingStrokes.size
        pill?.setContent(
            title = "RECORDING",
            subtitle = if (count == 0) "Tap anywhere to begin" else "$count touch${if (count == 1) "" else "es"} captured",
            dotColor = COLOR_REC,
            startEnabled = false,
            stopEnabled = true
        )
    }

    private fun finishRecording() {
        val h = handler ?: return
        val wasRecording = state == EngineState.RECORDING
        val strokes = if (wasRecording) ArrayList(recordingStrokes) else ArrayList<RecordedStroke>()
        manualWaiting = false
        sessionToken++
        h.removeCallbacksAndMessages(null)
        forwardSeq++
        removeOverlays()
        recordingStrokes = ArrayList()
        state = EngineState.IDLE
        mode = null
        currentLoop = 0

        if (wasRecording && strokes.isNotEmpty()) {
            val json = buildRecordingJson(strokes)
            lastRecordingJson = json
            emitStatus("recordingFinished", mapOf("recording" to json))
        } else {
            emitStatus(if (wasRecording) "recordingEmpty" else "recordingCancelled")
        }
        bringAppToFront()
    }

    private fun buildRecordingJson(strokes: List<RecordedStroke>): String {
        readScreenSize()
        val lastEnd = strokes.maxOf { it.startMs + it.durationMs }
        val root = JSONObject()
        root.put("id", "rec_" + UUID.randomUUID().toString())
        root.put("createdAt", isoNow())
        root.put("durationMs", lastEnd)
        root.put("screenWidth", screenWidthPx)
        root.put("screenHeight", screenHeightPx)

        val strokeArray = JSONArray()
        for (stroke in strokes) {
            val s = JSONObject()
            s.put("startMs", stroke.startMs)
            s.put("endMs", stroke.durationMs)
            val pointArray = JSONArray()
            for (p in stroke.points) {
                val o = JSONObject()
                o.put("x", round1(p.x))
                o.put("y", round1(p.y))
                o.put("t", p.t)
                pointArray.put(o)
            }
            s.put("points", pointArray)
            strokeArray.put(s)
        }
        root.put("strokes", strokeArray)
        return root.toString()
    }

    // ---------------------------------------------------------------------------------------------
    // Playback
    // ---------------------------------------------------------------------------------------------

    private fun tickPlayCountdown(token: Long) {
        val h = handler ?: return
        if (token != sessionToken || state != EngineState.COUNTDOWN_PLAY) return
        val remaining = sessionEndsAt - SystemClock.uptimeMillis()
        if (remaining <= 0) {
            beginPlayback(token)
            return
        }
        val seconds = ceil(remaining / 1000.0).toInt().coerceAtLeast(1)
        if (seconds != lastCountdownNumber) {
            lastCountdownNumber = seconds
            pill?.setContent(
                title = "PLAYBACK IN ${seconds}",
                subtitle = "Switch to your target app",
                dotColor = COLOR_MINT,
                startEnabled = false,
                stopEnabled = true
            )
        }
        h.postDelayed({ tickPlayCountdown(token) }, 80)
    }

    private fun beginPlayback(token: Long) {
        val h = handler ?: return
        val macro = activePlayback ?: return
        val options = activeOptions ?: return
        if (token != sessionToken) return

        state = EngineState.PLAYING
        mode = "play"
        currentLoop = 0
        val startAt = SystemClock.uptimeMillis()
        playbackDeadlineUptime = if (options.mode == "duration") startAt + options.durationMs else 0L

        if (options.mode == "duration") {
            h.postDelayed({
                if (token == sessionToken && state == EngineState.PLAYING) {
                    parkPlayback("duration")
                }
            }, options.durationMs)
            tickPlaybackClock(token)
        }
        emitStatus()
        updatePlaybackPill()
        scheduleLoop(token, 0, startAt)
    }

    private fun scheduleLoop(token: Long, loopIndex: Int, loopStart: Long) {
        val h = handler ?: return
        if (token != sessionToken || state != EngineState.PLAYING) return
        val macro = activePlayback ?: return
        val options = activeOptions ?: return

        if (options.mode == "count" && loopIndex >= options.loopCount) {
            parkPlayback("completed")
            return
        }
        if (options.mode == "duration" && loopStart >= playbackDeadlineUptime) {
            return // the deadline timer finishes playback instead
        }

        h.postAtTime({
            if (token == sessionToken && state == EngineState.PLAYING) {
                currentLoop = loopIndex + 1
                updatePlaybackPill()
            }
        }, loopStart)

        for (stroke in macro.strokes) {
            val at = loopStart + stroke.startMs
            h.postAtTime({
                if (token == sessionToken && state == EngineState.PLAYING) {
                    dispatchPlaybackStroke(stroke, token)
                }
            }, at)
        }

        val isLastCountLoop = options.mode == "count" && loopIndex + 1 >= options.loopCount
        if (isLastCountLoop) {
            h.postAtTime({
                if (token == sessionToken && state == EngineState.PLAYING) {
                    parkPlayback("completed")
                }
            }, loopStart + macro.cycleDurationMs + 8)
        } else {
            val nextStart = loopStart + macro.cycleDurationMs + options.repeatDelayMs
            h.postAtTime({ scheduleLoop(token, loopIndex + 1, nextStart) }, nextStart)
        }
    }

    private fun dispatchPlaybackStroke(stroke: PlaybackStroke, token: Long) {
        if (token != sessionToken || state != EngineState.PLAYING) return
        val gesture = GestureDescription.Builder()
            .addStroke(GestureDescription.StrokeDescription(stroke.path, 0L, max(MIN_TOUCH_MS, stroke.durationMs)))
            .build()
        val accepted = try {
            dispatchGesture(gesture, null, null)
        } catch (_: Exception) {
            false
        }
        if (!accepted && token == sessionToken && state == EngineState.PLAYING) {
            finishPlayback("gesture_rejected")
        }
    }

    private fun tickPlaybackClock(token: Long) {
        val h = handler ?: return
        if (token != sessionToken || state != EngineState.PLAYING) return
        updatePlaybackPill()
        h.postDelayed({ tickPlaybackClock(token) }, 500)
    }

    private fun updatePlaybackPill() {
        val options = activeOptions ?: return
        val name = activePlayback?.name ?: "Take"
        val speed = speedLabel(options.speed)
        val title: String
        val subtitle: String
        when (options.mode) {
            "count" -> {
                title = "PLAYING · LOOP ${currentLoop.coerceAtLeast(1)}/${options.loopCount}"
                subtitle = "$name · $speed · STOP to end"
            }
            "duration" -> {
                title = "PLAYING · LOOP ${currentLoop.coerceAtLeast(1)}"
                val left = ceil(max(0L, playbackDeadlineUptime - SystemClock.uptimeMillis()) / 1000.0).toInt()
                subtitle = "$name · ${left}s left · $speed"
            }
            else -> {
                title = "PLAYING · LOOP ${currentLoop.coerceAtLeast(1)}"
                subtitle = "$name · $speed · endless"
            }
        }
        pill?.setContent(
            title = title,
            subtitle = subtitle,
            dotColor = COLOR_MINT,
            startEnabled = false,
            stopEnabled = true
        )
    }

    /**
     * Stops the current run but keeps the active macro loaded and the pill
     * visible in READY, so START on the pill can replay it without reopening the app.
     */
    private fun parkPlayback(reason: String) {
        val h = handler ?: return
        if (state != EngineState.PLAYING && state != EngineState.COUNTDOWN_PLAY) return
        if (activePlayback == null || activeOptions == null) {
            finishPlayback(reason)
            return
        }
        sessionToken++
        h.removeCallbacksAndMessages(null)
        playbackDeadlineUptime = 0L
        currentLoop = 0
        manualWaiting = true
        mode = "play"
        state = EngineState.COUNTDOWN_PLAY
        addPill()
        showReadyPill("play")
        emitStatus()
    }

    private fun finishPlayback(reason: String) {
        val h = handler ?: return
        val wasActive = state == EngineState.PLAYING || state == EngineState.COUNTDOWN_PLAY
        if (!wasActive) return
        manualWaiting = false
        sessionToken++
        h.removeCallbacksAndMessages(null)
        removeOverlays()
        clearPlayback()
        state = EngineState.IDLE
        mode = null
        currentLoop = 0
        playbackDeadlineUptime = 0L
        emitStatus("playbackFinished", mapOf("reason" to reason))
    }

    private fun clearPlayback() {
        activePlayback = null
        activeOptions = null
        currentLoop = 0
        playbackDeadlineUptime = 0L
    }

    private fun parsePlayback(macroJson: String, optionsJson: String): Pair<PlaybackMacro, PlaybackOptions>? {
        return try {
            val m = JSONObject(macroJson)
            val o = JSONObject(optionsJson)
            val strokeArray = m.optJSONArray("strokes") ?: return null
            if (strokeArray.length() == 0) return null

            val speed = o.optDouble("speed", 1.0).let { if (it.isFinite()) it else 1.0 }.coerceIn(0.25, 4.0)
            val mode = o.optString("mode", "count").let {
                if (it == "duration" || it == "infinite") it else "count"
            }
            val options = PlaybackOptions(
                mode = mode,
                loopCount = o.optInt("loopCount", 3).coerceIn(1, 100000),
                durationMs = o.optLong("durationMs", 30000L).coerceIn(500L, 86_400_000L),
                speed = speed,
                repeatDelayMs = o.optLong("repeatDelayMs", 250L).coerceIn(0L, 60_000L),
                countdownMs = o.optInt("countdownMs", 3000).coerceIn(0, 10000),
                manualStart = o.optBoolean("manualStart", false)
            )

            val strokes = ArrayList<PlaybackStroke>()
            var lastEnd = 0L
            for (i in 0 until strokeArray.length()) {
                val s = strokeArray.optJSONObject(i) ?: continue
                val pointArray = s.optJSONArray("points") ?: continue
                if (pointArray.length() == 0) continue
                val points = ArrayList<RecordedPoint>(pointArray.length())
                for (j in 0 until pointArray.length()) {
                    val p = pointArray.optJSONObject(j) ?: continue
                    points.add(
                        RecordedPoint(
                            x = p.optDouble("x", 0.0).toFloat(),
                            y = p.optDouble("y", 0.0).toFloat(),
                            t = p.optLong("t", 0L).coerceAtLeast(0L)
                        )
                    )
                }
                if (points.isEmpty()) continue
                val rawStart = s.optLong("startMs", 0L).coerceAtLeast(0L)
                val rawEnd = s.optLong("endMs", points.last().t).coerceAtLeast(0L)
                val rawDuration = max(24L, max(rawEnd, points.last().t))
                val scaledStart = (rawStart / speed).toLong().coerceAtLeast(0L)
                val scaledDuration = max(MIN_TOUCH_MS, (rawDuration / speed).toLong())
                strokes.add(
                    PlaybackStroke(
                        startMs = scaledStart,
                        durationMs = scaledDuration,
                        path = buildPath(points)
                    )
                )
                lastEnd = max(lastEnd, scaledStart + scaledDuration)
            }
            if (strokes.isEmpty()) return null
            val declared = (m.optLong("durationMs", 0L).coerceAtLeast(0L) / speed).toLong()
            val cycle = max(lastEnd, declared).coerceAtLeast(1L)
            val name = m.optString("name", "Take").ifBlank { "Take" }
            PlaybackMacro(name, strokes, cycle) to options
        } catch (_: Exception) {
            null
        }
    }

    // ---------------------------------------------------------------------------------------------
    // Paths and helpers
    // ---------------------------------------------------------------------------------------------

    private fun buildPath(points: List<RecordedPoint>): Path {
        val path = Path()
        val first = points.first()
        path.moveTo(first.x, first.y)
        var lastX = first.x
        var lastY = first.y
        for (i in 1 until points.size) {
            val p = points[i]
            if (abs(p.x - lastX) > 0.01f || abs(p.y - lastY) > 0.01f) {
                path.lineTo(p.x, p.y)
                lastX = p.x
                lastY = p.y
            }
        }
        return path
    }

    private fun speedLabel(speed: Double): String {
        return if (abs(speed - speed.roundToInt()) < 0.001) {
            "${speed.roundToInt()}×"
        } else {
            String.format(Locale.US, "%.2f", speed).trimEnd('0').trimEnd('.') + "×"
        }
    }

    private fun isoNow(): String {
        val format = SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss.SSS'Z'", Locale.US)
        format.timeZone = TimeZone.getTimeZone("UTC")
        return format.format(Date())
    }

    private fun round1(value: Float): Double = (value * 10.0).roundToInt() / 10.0

    private fun stateName(): String = when (state) {
        EngineState.IDLE -> "idle"
        EngineState.COUNTDOWN_RECORD -> "countdown_record"
        EngineState.RECORDING -> "recording"
        EngineState.COUNTDOWN_PLAY -> "countdown_play"
        EngineState.PLAYING -> "playing"
    }

    private fun emitStatus(event: String? = null, extra: Map<String, Any?> = emptyMap()) {
        val map = LinkedHashMap<String, Any?>()
        map.putAll(statusMap())
        if (event != null) map["event"] = event
        map.putAll(extra)
        NativeBridge.emit(map)
    }

    private fun readScreenSize() {
        try {
            val wm = windowManager ?: (getSystemService(WINDOW_SERVICE) as WindowManager)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                val bounds = wm.currentWindowMetrics.bounds
                screenWidthPx = bounds.width()
                screenHeightPx = bounds.height()
            } else {
                val point = Point()
                @Suppress("DEPRECATION")
                wm.defaultDisplay.getRealSize(point)
                screenWidthPx = point.x
                screenHeightPx = point.y
            }
        } catch (_: Exception) {
            val metrics = resources.displayMetrics
            screenWidthPx = metrics.widthPixels
            screenHeightPx = metrics.heightPixels
        }
    }

    private fun dp(value: Float): Float =
        TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, value, resources.displayMetrics)

    private fun dpInt(value: Float): Int = dp(value).roundToInt()

    // ---------------------------------------------------------------------------------------------
    // Window overlays
    // ---------------------------------------------------------------------------------------------

    private fun buildCaptureParams(): WindowManager.LayoutParams {
        var flags = WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
            WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN or
            WindowManager.LayoutParams.FLAG_LAYOUT_NO_LIMITS or
            WindowManager.LayoutParams.FLAG_NOT_TOUCHABLE
        val params = WindowManager.LayoutParams(
            WindowManager.LayoutParams.MATCH_PARENT,
            WindowManager.LayoutParams.MATCH_PARENT,
            WindowManager.LayoutParams.TYPE_ACCESSIBILITY_OVERLAY,
            flags,
            PixelFormat.TRANSLUCENT
        )
        params.gravity = Gravity.TOP or Gravity.START
        params.x = 0
        params.y = 0
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            params.layoutInDisplayCutoutMode =
                WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            params.fitInsetsTypes = 0
        }
        return params
    }

    private fun applyCaptureTouchable(touchable: Boolean) {
        val view = captureView ?: return
        val params = captureParams ?: return
        val wm = windowManager ?: return
        captureTouchable = touchable
        // Keep the view's gesture gate in lockstep with the window flag. Without
        // this the overlay accepts touches at the WindowManager level but drops
        // every MotionEvent in onTouchEvent().
        view.accepting = touchable
        // Some apps reject touches that pass through a visible overlay, even
        // when FLAG_NOT_TOUCHABLE is set. Hide the whole capture window during
        // each injected tap, then show it again once the gesture has finished
        // so the next physical touch is recorded.
        val visibility = if (touchable) View.VISIBLE else View.INVISIBLE
        if (view.visibility != visibility) {
            view.visibility = visibility
        }
        var flags = params.flags and WindowManager.LayoutParams.FLAG_NOT_TOUCHABLE.inv()
        if (!touchable) {
            flags = flags or WindowManager.LayoutParams.FLAG_NOT_TOUCHABLE
        }
        if (params.flags == flags) return
        params.flags = flags
        try {
            wm.updateViewLayout(view, params)
        } catch (_: Exception) {
            // The window was removed between the state change and this update.
        }
    }

    private fun addPill() {
        if (pill != null) return
        val wm = windowManager ?: return
        val view = FloatingPill(
            this,
            onStart = { handlePillStart() },
            onStop = { handlePillStop() },
            onDismiss = { handlePillDismiss() }
        )
        view.setDragHandleListener(View.OnTouchListener { _, event ->
            val params = pillParams ?: return@OnTouchListener false
            val currentPill = pill ?: return@OnTouchListener false
            when (event.actionMasked) {
                MotionEvent.ACTION_DOWN -> {
                    dragOriginX = params.x
                    dragOriginY = params.y
                    dragDownRawX = event.rawX
                    dragDownRawY = event.rawY
                    true
                }
                MotionEvent.ACTION_MOVE -> {
                    val pillWidth = if (currentPill.width > 0) currentPill.width else dpInt(300f)
                    val pillHeight = if (currentPill.height > 0) currentPill.height else dpInt(56f)
                    val maxX = max(0, screenWidthPx - pillWidth)
                    val maxY = max(dpInt(28f), screenHeightPx - pillHeight - dpInt(24f))
                    params.x = (dragOriginX + (event.rawX - dragDownRawX)).roundToInt().coerceIn(0, maxX)
                    params.y = (dragOriginY + (event.rawY - dragDownRawY)).roundToInt()
                        .coerceIn(dpInt(28f), maxY)
                    try {
                        windowManager?.updateViewLayout(currentPill, params)
                    } catch (_: Exception) {
                        // Ignore a drag that races with teardown.
                    }
                    true
                }
                MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> true
                else -> false
            }
        })
        val params = WindowManager.LayoutParams(
            WindowManager.LayoutParams.WRAP_CONTENT,
            WindowManager.LayoutParams.WRAP_CONTENT,
            WindowManager.LayoutParams.TYPE_ACCESSIBILITY_OVERLAY,
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
                WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN or
                WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON,
            PixelFormat.TRANSLUCENT
        ).apply {
            gravity = Gravity.TOP or Gravity.START
            x = dpInt(16f)
            y = dpInt(84f)
        }
        try {
            wm.addView(view, params)
            pill = view
            pillParams = params
        } catch (_: Exception) {
            pill = null
            pillParams = null
        }
    }

    private fun removeOverlays() {
        val wm = windowManager
        try {
            pill?.let { wm?.removeView(it) }
        } catch (_: Exception) {
        }
        pill = null
        pillParams = null

        try {
            captureView?.let { wm?.removeView(it) }
        } catch (_: Exception) {
        }
        captureView = null
        captureParams = null
        captureTouchable = false
        acceptingTouches = false
    }

    private fun bringAppToFront() {
        try {
            val intent = packageManager.getLaunchIntentForPackage(packageName) ?: return
            intent.addFlags(
                Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_REORDER_TO_FRONT or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP or
                    Intent.FLAG_ACTIVITY_CLEAR_TOP
            )
            startActivity(intent)
        } catch (_: Exception) {
            // If Android blocks the relaunch, the user can simply reopen LoopTap.
        }
    }

    // ---------------------------------------------------------------------------------------------
    // Floating control pill
    // ---------------------------------------------------------------------------------------------

    private class FloatingPill(
        context: Context,
        private val onStart: () -> Unit,
        private val onStop: () -> Unit,
        private val onDismiss: () -> Unit
    ) : LinearLayout(context) {

        private val titleView: TextView
        private val subtitleView: TextView
        private val dotView: View
        private val startButton: TextView
        private val stopButton: TextView
        private val closeButton: TextView
        private val gripView: TextView

        init {
            orientation = HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            setPadding(dp(8), dp(7), dp(7), dp(7))
            background = GradientDrawable().apply {
                cornerRadius = dp(29).toFloat()
                setColor(COLOR_PANEL)
                setStroke(dp(1), 0x33FFFFFF)
            }
            elevation = dp(12).toFloat()

            gripView = TextView(context).apply {
                text = "⋮⋮"
                setTextColor(0xFF6E7480.toInt())
                textSize = 13f
                gravity = Gravity.CENTER
                setPadding(dp(6), dp(10), dp(6), dp(10))
                contentDescription = "Drag control"
            }

            dotView = View(context)
            val dotSize = dp(8)
            val dotParams = LayoutParams(dotSize, dotSize)
            dotParams.marginStart = dp(2)
            dotParams.marginEnd = dp(7)
            dotView.layoutParams = dotParams

            val textColumn = LinearLayout(context).apply {
                orientation = VERTICAL
                layoutParams = LayoutParams(0, LayoutParams.WRAP_CONTENT, 1f)
            }

            titleView = TextView(context).apply {
                setTextColor(COLOR_MUTED)
                textSize = 10f
                typeface = android.graphics.Typeface.create("monospace", android.graphics.Typeface.BOLD)
                letterSpacing = 0.08f
                maxLines = 1
                ellipsize = android.text.TextUtils.TruncateAt.END
                includeFontPadding = false
            }
            subtitleView = TextView(context).apply {
                setTextColor(COLOR_TEXT)
                textSize = 12f
                typeface = android.graphics.Typeface.create("sans-serif-medium", android.graphics.Typeface.NORMAL)
                maxLines = 1
                ellipsize = android.text.TextUtils.TruncateAt.END
                includeFontPadding = false
                setPadding(0, dp(2), 0, 0)
            }
            textColumn.addView(titleView)
            textColumn.addView(subtitleView)

            startButton = TextView(context).apply {
                text = "START"
                setTextColor(COLOR_MINT)
                textSize = 11f
                typeface = android.graphics.Typeface.create("sans-serif", android.graphics.Typeface.BOLD)
                letterSpacing = 0.06f
                gravity = Gravity.CENTER
                minWidth = dp(54)
                setPadding(dp(10), dp(10), dp(10), dp(10))
                background = pillButtonBackground(COLOR_MINT)
                isClickable = true
                isFocusable = true
                setOnClickListener { onStart() }
            }
            val startParams = LayoutParams(LayoutParams.WRAP_CONTENT, LayoutParams.WRAP_CONTENT)
            startParams.marginStart = dp(8)

            stopButton = TextView(context).apply {
                text = "STOP"
                setTextColor(COLOR_INK)
                textSize = 11f
                typeface = android.graphics.Typeface.create("sans-serif", android.graphics.Typeface.BOLD)
                letterSpacing = 0.06f
                gravity = Gravity.CENTER
                minWidth = dp(54)
                setPadding(dp(10), dp(10), dp(10), dp(10))
                background = pillButtonBackground(COLOR_ACCENT)
                isClickable = true
                isFocusable = true
                setOnClickListener { onStop() }
            }
            val stopParams = LayoutParams(LayoutParams.WRAP_CONTENT, LayoutParams.WRAP_CONTENT)
            stopParams.marginStart = dp(6)

            closeButton = TextView(context).apply {
                text = "✕"
                contentDescription = "Close controller"
                setTextColor(COLOR_MUTED)
                textSize = 13f
                typeface = android.graphics.Typeface.create("sans-serif", android.graphics.Typeface.BOLD)
                gravity = Gravity.CENTER
                minWidth = dp(32)
                minHeight = dp(32)
                setPadding(dp(6), dp(8), dp(6), dp(8))
                isClickable = true
                isFocusable = true
                setOnClickListener { onDismiss() }
            }
            val closeParams = LayoutParams(LayoutParams.WRAP_CONTENT, LayoutParams.WRAP_CONTENT)
            closeParams.marginStart = dp(2)

            addView(gripView)
            addView(dotView)
            addView(textColumn)
            addView(startButton, startParams)
            addView(stopButton, stopParams)
            addView(closeButton, closeParams)
        }

        fun setDragHandleListener(listener: OnTouchListener) {
            gripView.setOnTouchListener(listener)
        }

        fun setContent(
            title: String,
            subtitle: String,
            dotColor: Int,
            startEnabled: Boolean,
            stopEnabled: Boolean
        ) {
            titleView.text = title
            subtitleView.text = subtitle
            (dotView.background as? GradientDrawable)?.setColor(dotColor)
                ?: run {
                    dotView.background = GradientDrawable().apply {
                        shape = GradientDrawable.OVAL
                        setColor(dotColor)
                    }
                }
            styleButton(startButton, startEnabled, COLOR_MINT)
            styleButton(stopButton, stopEnabled, COLOR_ACCENT)
        }

        private fun styleButton(button: TextView, enabled: Boolean, color: Int) {
            button.isEnabled = enabled
            button.isClickable = enabled
            button.alpha = if (enabled) 1f else 0.35f
            (button.background as? GradientDrawable)?.setColor(color)
                ?: run { button.background = pillButtonBackground(color) }
        }

        private fun pillButtonBackground(color: Int): GradientDrawable {
            return GradientDrawable().apply {
                cornerRadius = dp(21).toFloat()
                setColor(color)
            }
        }

        private fun dp(value: Int): Int =
            TypedValue.applyDimension(
                TypedValue.COMPLEX_UNIT_DIP,
                value.toFloat(),
                resources.displayMetrics
            ).roundToInt()
    }

    // ---------------------------------------------------------------------------------------------
    // Transparent touch recorder, with a ripple so recording feels responsive
    // ---------------------------------------------------------------------------------------------

    private class CaptureView(
        context: Context,
        private val onStroke: (RawStroke) -> Unit
    ) : View(context) {

        var accepting: Boolean = false

        private val ripplePaint = Paint(Paint.ANTI_ALIAS_FLAG)
        private val trailPaint = Paint(Paint.ANTI_ALIAS_FLAG)
        private val trailPath = Path()
        private val trailPoints = ArrayList<PointF>()

        private var pointerId = -1
        private var downUptime = 0L
        private var lastSampleUptime = 0L
        private var lastX = 0f
        private var lastY = 0f
        private val points = ArrayList<RecordedPoint>()

        private var rippleX = 0f
        private var rippleY = 0f
        private var rippleStartedAt = 0L
        private var rippleRunning = false

        private val rippleTicker = object : Runnable {
            override fun run() {
                val elapsed = SystemClock.uptimeMillis() - rippleStartedAt
                if (elapsed >= 360L) {
                    rippleRunning = false
                    trailPoints.clear()
                    invalidate()
                    return
                }
                invalidate()
                postDelayed(this, 16L)
            }
        }

        init {
            setBackgroundColor(Color.TRANSPARENT)
            ripplePaint.style = Paint.Style.FILL
            trailPaint.style = Paint.Style.STROKE
            trailPaint.strokeCap = Paint.Cap.ROUND
            trailPaint.strokeJoin = Paint.Join.ROUND
            trailPaint.strokeWidth = dp(5f)
        }

        override fun onTouchEvent(event: MotionEvent): Boolean {
            if (!accepting) {
                // The window may still be catching a touch for a frame after we hand control back.
                if (event.actionMasked == MotionEvent.ACTION_CANCEL) {
                    pointerId = -1
                }
                return true
            }

            when (event.actionMasked) {
                MotionEvent.ACTION_DOWN -> {
                    pointerId = event.getPointerId(0)
                    downUptime = SystemClock.uptimeMillis()
                    lastSampleUptime = downUptime
                    points.clear()
                    trailPoints.clear()
                    val x = rawX(event, 0)
                    val y = rawY(event, 0)
                    lastX = x
                    lastY = y
                    points.add(RecordedPoint(x, y, 0L))
                    trailPoints.add(PointF(x, y))
                    startRipple(x, y, downUptime)
                }
                MotionEvent.ACTION_MOVE -> {
                    if (pointerId == -1) return true
                    val index = event.findPointerIndex(pointerId)
                    if (index < 0) return true
                    val x = rawX(event, index)
                    val y = rawY(event, index)
                    val now = SystemClock.uptimeMillis()
                    val elapsed = now - lastSampleUptime
                    val dx = x - lastX
                    val dy = y - lastY
                    if (elapsed >= 8L && hypot(dx.toDouble(), dy.toDouble()) >= 1.5) {
                        lastSampleUptime = now
                        lastX = x
                        lastY = y
                        if (points.size < MAX_POINTS_PER_STROKE) {
                            points.add(RecordedPoint(x, y, max(0L, now - downUptime)))
                        }
                        if (trailPoints.size > 160) trailPoints.removeAt(0)
                        trailPoints.add(PointF(x, y))
                        invalidate()
                    }
                }
                MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> {
                    if (pointerId == -1) return true
                    val index = event.findPointerIndex(pointerId)
                    if (index < 0) {
                        pointerId = -1
                        return true
                    }
                    val now = SystemClock.uptimeMillis()
                    val x = rawX(event, index)
                    val y = rawY(event, index)
                    val endUptime = max(downUptime, now)
                    val duration = endUptime - downUptime
                    if (points.isEmpty() || points.last().t != duration ||
                        abs(points.last().x - x) > 0.01f || abs(points.last().y - y) > 0.01f
                    ) {
                        if (points.size < MAX_POINTS_PER_STROKE + 1) {
                            points.add(RecordedPoint(x, y, duration))
                        } else {
                            points[points.lastIndex] = RecordedPoint(x, y, duration)
                        }
                    }
                    if (event.actionMasked == MotionEvent.ACTION_CANCEL) {
                        points.clear()
                    }
                    pointerId = -1
                    if (points.isNotEmpty()) {
                        val copy = ArrayList(points)
                        points.clear()
                        trailPoints.add(PointF(x, y))
                        invalidate()
                        onStroke(RawStroke(downUptime, endUptime, copy))
                    }
                }
                MotionEvent.ACTION_POINTER_UP -> {
                    // Single-finger macros only; ignore the lifted secondary finger.
                }
            }
            return true
        }

        private fun startRipple(x: Float, y: Float, now: Long) {
            rippleX = x
            rippleY = y
            rippleStartedAt = now
            removeCallbacks(rippleTicker)
            rippleRunning = true
            postDelayed(rippleTicker, 16L)
            invalidate()
        }

        override fun draw(canvas: Canvas) {
            super.draw(canvas)
            if (!rippleRunning) return
            val elapsed = (SystemClock.uptimeMillis() - rippleStartedAt).coerceIn(0L, 360L)
            val progress = elapsed / 360f
            val fade = 1f - progress

            val fillRadius = dp(20f) + dp(44f) * progress
            ripplePaint.style = Paint.Style.FILL
            ripplePaint.color = Color.argb((52 * fade).toInt(), 255, 107, 61)
            canvas.drawCircle(rippleX, rippleY, fillRadius, ripplePaint)

            ripplePaint.style = Paint.Style.STROKE
            ripplePaint.strokeWidth = dp(2.5f)
            ripplePaint.color = Color.argb((230 * fade).toInt(), 255, 107, 61)
            canvas.drawCircle(rippleX, rippleY, dp(13f) + dp(24f) * progress, ripplePaint)

            if (trailPoints.size > 1) {
                trailPath.reset()
                trailPath.moveTo(trailPoints.first().x, trailPoints.first().y)
                for (i in 1 until trailPoints.size) {
                    trailPath.lineTo(trailPoints[i].x, trailPoints[i].y)
                }
                trailPaint.color = Color.argb((235 * fade).toInt(), 255, 107, 61)
                trailPaint.strokeWidth = dp(6f)
                canvas.drawPath(trailPath, trailPaint)
            }
        }

        private fun rawX(event: MotionEvent, index: Int): Float =
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) event.getRawX(index) else event.getX(index)

        private fun rawY(event: MotionEvent, index: Int): Float =
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) event.getRawY(index) else event.getY(index)

        private fun dp(value: Float): Float =
            TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, value, resources.displayMetrics)
    }
}
