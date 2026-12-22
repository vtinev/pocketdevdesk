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

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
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
