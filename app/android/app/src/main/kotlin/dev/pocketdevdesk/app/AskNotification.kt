package dev.pocketdevdesk.app

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.ContentResolver
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.Typeface
import android.media.AudioAttributes
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.app.NotificationCompat
import androidx.core.app.Person
import androidx.core.content.pm.ShortcutInfoCompat
import androidx.core.content.pm.ShortcutManagerCompat
import androidx.core.graphics.drawable.IconCompat

/**
 * The floating chat bubbles, one per project. Dart's notification plugin cannot carry bubble
 * metadata, so they are built here. An ask rings on the "needs you" channel (same sound and
 * privacy as the plugin's); a project with no ask sits quietly on [PROJECT_CHANNEL]. Both use
 * the project's id, so one replaces the other and a project is always one bubble.
 */
object AskNotification {
    /** Matches `AndroidNotifier.asks`; the channel is made here first, with bubbles allowed. */
    const val CHANNEL = "needs_you_v2"
    const val PROJECT_CHANNEL = "project_chats_v2"
    private const val OLD_PROJECT_CHANNEL = "project_chats"

    fun ensureChannel(context: Context) {
        val nm = context.getSystemService(NotificationManager::class.java)
        if (nm.getNotificationChannel(CHANNEL) != null) return
        val sound = Uri.parse("${ContentResolver.SCHEME_ANDROID_RESOURCE}://${context.packageName}/${R.raw.pdd_ask}")
        val channel = NotificationChannel(CHANNEL, "An agent needs you", NotificationManager.IMPORTANCE_HIGH).apply {
            description = "When an agent asks something, and when one finishes if you turned that on."
            setSound(
                sound,
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_NOTIFICATION)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .build(),
            )
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) setAllowBubbles(true)
        }
        nm.createNotificationChannel(channel)
    }

    private fun ensureProjectChannel(context: Context) {
        val nm = context.getSystemService(NotificationManager::class.java)
        // Android bubbles only from default importance up; the first channel was low.
        nm.deleteNotificationChannel(OLD_PROJECT_CHANNEL)
        if (nm.getNotificationChannel(PROJECT_CHANNEL) != null) return
        val channel = NotificationChannel(PROJECT_CHANNEL, "Floating project chats", NotificationManager.IMPORTANCE_DEFAULT).apply {
            description = "A bubble for each project with an agent, over other apps."
            setSound(null, null)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) setAllowBubbles(true)
        }
        nm.createNotificationChannel(channel)
    }

    /** One bubble per project, exactly [projects] (oldest first: the last posted is in front). */
    fun sync(context: Context, projects: List<Map<String, Any?>>) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) return
        ensureProjectChannel(context)
        val nm = context.getSystemService(NotificationManager::class.java)
        val ids = projects.map { (it["id"] as? Int) ?: 0 }.toSet()
        val mine = nm.activeNotifications.filter {
            it.notification.channelId == PROJECT_CHANNEL || it.notification.channelId == CHANNEL
        }
        // Taken down: a project with no agent left, or pushed out of the newest five.
        mine.filter { it.id !in ids && it.notification.channelId == PROJECT_CHANNEL }.forEach { nm.cancel(it.id) }
        for (p in projects) {
            val id = (p["id"] as? Int) ?: continue
            // An ask on it keeps its ringing notification until it is answered.
            if (mine.any { it.id == id && it.notification.channelId == CHANNEL }) continue
            // The project's logo, drawn by the app as an adaptive icon; null without one.
            val logo = (p["logo"] as? ByteArray)?.let { BitmapFactory.decodeByteArray(it, 0, it.size) }
            post(context, id, PROJECT_CHANNEL, p["title"] as? String ?: "", p["body"] as? String ?: "", p["link"] as? String ?: "", alert = false, logo = logo)
        }
    }

    /**
     * Whether every chat floats on its own. Android's other choice, "selected conversations",
     * leaves each one in the shade until the person taps its bubble button.
     */
    fun allFloat(context: Context): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) return false
        val nm = context.getSystemService(NotificationManager::class.java)
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            nm.bubblePreference == NotificationManager.BUBBLE_PREFERENCE_ALL
        } else {
            @Suppress("DEPRECATION")
            nm.areBubblesAllowed()
        }
    }

    /** Android's bubble page for this app, where "All conversations can bubble" is one tap. */
    fun openBubbleSettings(context: Context) {
        context.startActivity(
            Intent(Settings.ACTION_APP_NOTIFICATION_BUBBLE_SETTINGS)
                .putExtra(Settings.EXTRA_APP_PACKAGE, context.packageName)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
        )
    }

    /** False below Android 11, where the caller shows the plain notification. */
    fun show(context: Context, id: Int, title: String, body: String, link: String): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) return false
        ensureChannel(context)
        return post(context, id, CHANNEL, title, body, link, alert = true)
    }

    private fun post(context: Context, id: Int, channel: String, title: String, body: String, link: String, alert: Boolean, logo: Bitmap? = null): Boolean {
        val uri = Uri.parse(link)
        if (uri.scheme != "pocketdevdesk") return false
        // A tap on the notification itself opens that agent's chat in the app.
        val open = if (uri.host == "project") {
            val agent = uri.getQueryParameter("agent")
            val machine = uri.pathSegments.firstOrNull()
            if (agent != null && machine != null) {
                Uri.parse("pocketdevdesk://agent/${Uri.encode(machine)}/${Uri.encode(agent)}")
            } else {
                return false
            }
        } else {
            uri
        }
        val shortcutId = "${uri.host}:${uri.path}"
        val icon = if (uri.host == "project") projectIcon(shortcutId, title, logo) else IconCompat.createWithResource(context, R.mipmap.ic_launcher)
        // Not a bot: Android takes a conversation of bots only for no conversation, and never bubbles it.
        val agent = Person.Builder().setName(title).setKey(shortcutId).setIcon(icon).build()
        ShortcutManagerCompat.pushDynamicShortcut(
            context,
            ShortcutInfoCompat.Builder(context, shortcutId)
                .setShortLabel(title)
                .setLongLived(true)
                .setIntent(Intent(Intent.ACTION_VIEW, open).setClass(context, MainActivity::class.java))
                .setPerson(agent)
                .setIcon(icon)
                .build(),
        )
        val openIntent = PendingIntent.getActivity(
            context,
            id,
            Intent(Intent.ACTION_VIEW, open).setClass(context, MainActivity::class.java)
                .addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        // A bubble's intent must be mutable: the system fills in the window it opens in.
        val bubbleIntent = PendingIntent.getActivity(
            context,
            id,
            Intent(Intent.ACTION_VIEW, uri).setClass(context, BubbleActivity::class.java),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_MUTABLE,
        )
        val bubble = NotificationCompat.BubbleMetadata.Builder(bubbleIntent, icon)
            .setDesiredHeight(640)
            .setAutoExpandBubble(false)
            // A quiet chat that floats needs no copy in the shade; an ask keeps its own.
            .setSuppressNotification(!alert)
            .build()
        val n = NotificationCompat.Builder(context, channel)
            .setSmallIcon(R.drawable.ic_stat_crook)
            .setContentTitle(title)
            .setContentText(body)
            .setContentIntent(openIntent)
            .setAutoCancel(alert)
            .setOnlyAlertOnce(true)
            .setCategory(NotificationCompat.CATEGORY_MESSAGE)
            .setPriority(if (alert) NotificationCompat.PRIORITY_HIGH else NotificationCompat.PRIORITY_DEFAULT)
            // Private: the lock screen shows no title or body, as with the plugin's.
            .setVisibility(NotificationCompat.VISIBILITY_PRIVATE)
            .setShortcutId(shortcutId)
            .addPerson(agent)
            .setStyle(NotificationCompat.MessagingStyle(agent).addMessage(body, System.currentTimeMillis(), agent))
            .setBubbleMetadata(bubble)
            .build()
        context.getSystemService(NotificationManager::class.java).notify(id, n)
        return true
    }

    /** Calm, muted grounds: the bubbles sit over other apps and must not shout. */
    private val GROUNDS = intArrayOf(
        0xFF4F6B5E.toInt(), 0xFF5D5A7A.toInt(), 0xFF7A5A4F.toInt(), 0xFF4E6478.toInt(),
        0xFF6E6A4A.toInt(), 0xFF6B4F64.toInt(), 0xFF4A6E6E.toInt(), 0xFF6A5D4A.toInt(),
    )

    /** Up to two letters: one per word of the name, or its first letter. */
    internal fun initials(name: String): String {
        val words = name.split(Regex("[^\\p{L}\\p{N}]+")).filter { it.isNotEmpty() }
        val s = if (words.size > 1) "${words[0].first()}${words[1].first()}" else words.firstOrNull()?.take(1) ?: "?"
        return s.uppercase()
    }

    /** A project's own bubble: its [logo], or its initials on a colour fixed by its key. */
    private fun projectIcon(key: String, name: String, logo: Bitmap?): IconCompat {
        if (logo != null) return IconCompat.createWithAdaptiveBitmap(logo)
        // Adaptive: 108 units square, the circle the launcher masks to is the middle 72.
        val size = 216
        val bmp = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
        val c = Canvas(bmp)
        c.drawColor(GROUNDS[Math.floorMod(key.hashCode(), GROUNDS.size)])
        val text = initials(name)
        val p = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = 0xFFEDEBE6.toInt()
            typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
            textAlign = Paint.Align.CENTER
            textSize = if (text.length > 1) size * 0.24f else size * 0.30f
        }
        c.drawText(text, size / 2f, size / 2f - (p.descent() + p.ascent()) / 2f, p)
        return IconCompat.createWithAdaptiveBitmap(bmp)
    }
}
