package dev.pocketdevdesk.app

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * The expanded floating bubble: one agent's chat, from `bubbleMain`. Android starts it as its
 * own instance, so it has its own engine; it holds no watch service and shows no notifications.
 */
class BubbleActivity : FlutterActivity() {
    override fun getDartEntrypointFunctionName() = "bubbleMain"

    /** Back with nothing left to pop collapses the bubble, keeping its chat, as Android's own back does. */
    override fun popSystemNavigator(): Boolean {
        moveTaskToBack(true)
        return true
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        PowerSave.register(flutterEngine, this)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "dev.pocketdevdesk/bubble")
            .setMethodCallHandler { call, result ->
                if (call.method == "link") {
                    result.success(intent?.data?.takeIf { it.scheme == "pocketdevdesk" }?.toString())
                } else {
                    result.notImplemented()
                }
            }
    }
}
