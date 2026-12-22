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
 * The "needs you" notification as a floating bubble. Dart's notification plugin cannot carry
 * bubble metadata, so this one is built here. Same channel, sound and privacy as the plugin's.
 */
object AskNotification {
    /** Matches `AndroidNotifier.asks`; the channel is made here first, with bubbles allowed. */
    const val CHANNEL = "needs_you_v2"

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

    /** False below Android 11, where the caller shows the plain notification. */
    fun show(context: Context, id: Int, title: String, body: String, link: String): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) return false
        ensureChannel(context)
        val uri = Uri.parse(link)
        if (uri.scheme != "pocketdevdesk") return false
        val shortcutId = "agent:${uri.path}"
        val agent = Person.Builder().setName(title).setKey(shortcutId).setBot(true).build()
        val icon = IconCompat.createWithResource(context, R.mipmap.ic_launcher)
        ShortcutManagerCompat.pushDynamicShortcut(
            context,
            ShortcutInfoCompat.Builder(context, shortcutId)
                .setShortLabel(title)
                .setLongLived(true)
                .setIntent(Intent(Intent.ACTION_VIEW, uri).setClass(context, MainActivity::class.java))
                .setPerson(agent)
                .setIcon(icon)
                .build(),
        )
        val open = PendingIntent.getActivity(
            context,
            id,
            Intent(Intent.ACTION_VIEW, uri).setClass(context, MainActivity::class.java)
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
        val n = NotificationCompat.Builder(context, CHANNEL)
            .setSmallIcon(R.drawable.ic_stat_crook)
            .setContentTitle(title)
            .setContentText(body)
            .setContentIntent(open)
            .setAutoCancel(true)
            .setCategory(NotificationCompat.CATEGORY_MESSAGE)
            .setPriority(NotificationCompat.PRIORITY_HIGH)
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
