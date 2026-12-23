package dev.pocketdevdesk.app

import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    private var widgets: MethodChannel? = null
    private var share: MethodChannel? = null
    private var localAi: LocalAiBridge? = null

    /** A widget's link, when a widget tap opened the app: taken once. */
    private var launchLink: String? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        PowerSave.register(flutterEngine, this)
        launchLink = widgetLink(intent)
        widgets = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "dev.pocketdevdesk/widgets").also {
            running = it
            it.setMethodCallHandler { call, result ->
                when (call.method) {
                    "write" -> {
                        HomeWidgetStore.write(
                            this,
                            call.argument<String>("name") ?: "",
                            call.argument<String>("json") ?: "{}",
                        )
                        result.success(null)
                    }
                    "initialLink" -> {
                        result.success(launchLink)
                        launchLink = null
                    }
                    else -> result.notImplemented()
                }
            }
        }
        AskNotification.ensureChannel(applicationContext)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "dev.pocketdevdesk/ask_bubble")
            .setMethodCallHandler { call, result ->
                if (call.method == "sync") {
                    @Suppress("UNCHECKED_CAST")
                    val projects = (call.argument<List<Map<String, Any?>>>("projects")) ?: emptyList()
                    AskNotification.sync(applicationContext, projects)
                    result.success(null)
                    return@setMethodCallHandler
                }
                if (call.method == "allFloat") {
                    result.success(AskNotification.allFloat(applicationContext))
                    return@setMethodCallHandler
                }
                if (call.method == "openBubbleSettings") {
                    AskNotification.openBubbleSettings(this)
                    result.success(null)
                    return@setMethodCallHandler
                }
                if (call.method != "show") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                result.success(
                    AskNotification.show(
                        applicationContext,
                        call.argument<Int>("id") ?: 0,
                        call.argument<String>("title") ?: "",
                        call.argument<String>("body") ?: "",
                        call.argument<String>("link") ?: "",
                    ),
                )
            }
        share = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "dev.pocketdevdesk/share").also {
            it.setMethodCallHandler { call, result ->
                when (call.method) {
                    "pending" -> result.success(IncomingShare.pending(this))
                    "acknowledge" -> {
                        IncomingShare.acknowledge(this, call.argument<String>("id") ?: "")
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
        }
        IncomingShare.take(this, intent) { share?.invokeMethod("changed", null) }
        localAi = LocalAiBridge.get(applicationContext)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "dev.pocketdevdesk/local_ai")
            .setMethodCallHandler { call, result ->
                localAi?.handle(call, result) ?: result.error("closed", "App is closing", null)
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "dev.pocketdevdesk/update")
            .setMethodCallHandler { call, result ->
                if (call.method != "install") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                val dir = File(cacheDir, "updates").canonicalFile
                val file = File(call.argument<String>("path") ?: "").canonicalFile
                // Only an APK the app downloaded itself.
                if (file.parentFile != dir || !file.name.endsWith(".apk") || !file.isFile) {
                    result.error("bad_path", "Not a downloaded update", null)
                    return@setMethodCallHandler
                }
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
                    !packageManager.canRequestPackageInstalls()
                ) {
                    startActivity(
                        Intent(
                            Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                            Uri.parse("package:$packageName"),
                        ),
                    )
                    result.success("permission")
                    return@setMethodCallHandler
                }
                val uri = FileProvider.getUriForFile(this, "$packageName.updates", file)
                startActivity(
                    Intent(Intent.ACTION_VIEW)
                        .setDataAndType(uri, "application/vnd.android.package-archive")
                        .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_ACTIVITY_NEW_TASK),
                )
                result.success("started")
            }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        if (running === widgets) running = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    override fun onStop() {
        localAi?.unloadLiteRt()
        super.onStop()
    }

    override fun onDestroy() {
        // The bridge outlives the activity: a generation may still be inside native code.
        localAi?.unloadLiteRt()
        localAi = null
        if (running === widgets) running = null
        // Swiped away or backed out of: nothing watches until the next open.
        if (isFinishing) HomeWidgetStore.notWatching(this)
        super.onDestroy()
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        widgetLink(intent)?.let { widgets?.invokeMethod("link", it) }
        IncomingShare.take(this, intent) { share?.invokeMethod("changed", null) }
    }

    companion object {
        /** The widgets channel of the app while it runs, in front or behind. */
        @Volatile
        var running: MethodChannel? = null
    }
}

/** Only the app's own links: a widget never opens anything else. */
private fun widgetLink(intent: Intent?): String? =
    intent?.data?.takeIf { it.scheme == "pocketdevdesk" }?.toString()

/** Shares only the downloaded update with the system installer. */
class UpdateFileProvider : FileProvider()
