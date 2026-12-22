package dev.pocketdevdesk.app

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.ContentResolver
import android.content.Context
import android.content.Intent
import android.content.pm.ShortcutInfo
import android.media.AudioAttributes
import android.net.Uri
import android.os.Build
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
    const val PROJECT_CHANNEL = "project_chats"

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
        if (nm.getNotificationChannel(PROJECT_CHANNEL) != null) return
        val channel = NotificationChannel(PROJECT_CHANNEL, "Floating project chats", NotificationManager.IMPORTANCE_LOW).apply {
            description = "A bubble for each project with an agent working, while the app is in the background."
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
        // Taken down: a project with no live agent left.
        mine.filter { it.id !in ids && it.notification.channelId == PROJECT_CHANNEL }.forEach { nm.cancel(it.id) }
        for (p in projects) {
            val id = (p["id"] as? Int) ?: continue
            // An ask on it keeps its ringing notification until it is answered.
            if (mine.any { it.id == id && it.notification.channelId == CHANNEL }) continue
            post(context, id, PROJECT_CHANNEL, p["title"] as? String ?: "", p["body"] as? String ?: "", p["link"] as? String ?: "", alert = false)
        }
    }

    /** False below Android 11, where the caller shows the plain notification. */
    fun show(context: Context, id: Int, title: String, body: String, link: String): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) return false
        ensureChannel(context)
        return post(context, id, CHANNEL, title, body, link, alert = true)
    }

    private fun post(context: Context, id: Int, channel: String, title: String, body: String, link: String, alert: Boolean): Boolean {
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
        val agent = Person.Builder().setName(title).setKey(shortcutId).setBot(true).build()
        val icon = IconCompat.createWithResource(context, R.mipmap.ic_launcher)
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
            .setSuppressNotification(false)
            .build()
        val n = NotificationCompat.Builder(context, channel)
            .setSmallIcon(R.drawable.ic_stat_crook)
            .setContentTitle(title)
            .setContentText(body)
            .setContentIntent(openIntent)
            .setAutoCancel(alert)
            .setOnlyAlertOnce(!alert)
            .setSilent(!alert)
            .setCategory(NotificationCompat.CATEGORY_MESSAGE)
            .setPriority(if (alert) NotificationCompat.PRIORITY_HIGH else NotificationCompat.PRIORITY_LOW)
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
}
