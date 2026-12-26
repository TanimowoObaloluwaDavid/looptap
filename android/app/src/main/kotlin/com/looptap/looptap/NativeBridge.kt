package com.looptap.looptap

import android.os.Handler
import io.flutter.plugin.common.EventChannel

/** Small main-thread bridge between the accessibility service and the Flutter event channel. */
object NativeBridge {
    @Volatile
    var mainHandler: Handler? = null

    @Volatile
    var events: EventChannel.EventSink? = null

    fun emit(event: Map<String, Any?>) {
        val handler = mainHandler
        if (handler != null && android.os.Looper.myLooper() != android.os.Looper.getMainLooper()) {
            handler.post { sendNow(event) }
        } else {
            sendNow(event)
        }
    }

    private fun sendNow(event: Map<String, Any?>) {
        try {
            events?.success(event)
        } catch (_: Exception) {
            // The Flutter engine can be detaching while a final status is emitted.
        }
    }
}
