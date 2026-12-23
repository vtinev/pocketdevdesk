package dev.pocketdevdesk.app

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.PowerManager
import androidx.core.content.ContextCompat
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel

/** Battery saver for Dart: its state when listened to, then each change, until cancelled. */
object PowerSave {
    fun register(engine: FlutterEngine, context: Context) {
        val app = context.applicationContext
        val power = app.getSystemService(PowerManager::class.java)
        EventChannel(engine.dartExecutor.binaryMessenger, "dev.pocketdevdesk/power_save")
            .setStreamHandler(object : EventChannel.StreamHandler {
                private var receiver: BroadcastReceiver? = null

                override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
                    events.success(power.isPowerSaveMode)
                    receiver = object : BroadcastReceiver() {
                        override fun onReceive(c: Context, intent: Intent) {
                            events.success(power.isPowerSaveMode)
                        }
                    }.also {
                        ContextCompat.registerReceiver(
                            app, it, IntentFilter(PowerManager.ACTION_POWER_SAVE_MODE_CHANGED),
                            ContextCompat.RECEIVER_NOT_EXPORTED,
                        )
                    }
                }

                override fun onCancel(arguments: Any?) {
                    receiver?.let(app::unregisterReceiver)
                    receiver = null
                }
            })
    }
}
