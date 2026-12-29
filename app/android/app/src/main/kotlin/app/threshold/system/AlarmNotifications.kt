package app.threshold.system

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent

class AlarmNotifications(private val context: Context) {
    private val manager = context.getSystemService(NotificationManager::class.java)

    init {
        // The service plays the sound, so the channel itself is silent.
        val ringing = NotificationChannel(RINGING, "Alarms", NotificationManager.IMPORTANCE_HIGH)
        ringing.setSound(null, null)
        ringing.lockscreenVisibility = Notification.VISIBILITY_PUBLIC
        val missed =
            NotificationChannel(MISSED, "Missed alarms", NotificationManager.IMPORTANCE_DEFAULT)
        manager.createNotificationChannels(listOf(ringing, missed))
    }

    fun ringing(alarms: Collection<Alarm>): Notification {
        val stop = service(RingService.STOP)
        val snoozeMinutes = alarms.first().snoozeMs / 60_000
        val fullScreen = PendingIntent.getActivity(
            context,
            0,
            Intent(context, RingActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
            PendingIntent.FLAG_IMMUTABLE,
        )
        return Notification.Builder(context, RINGING)
            .setSmallIcon(R.drawable.ic_alarm)
            .setContentTitle(alarms.joinToString { it.title })
            .setContentText(alarms.joinToString { it.body })
            .setCategory(Notification.CATEGORY_ALARM)
            .setVisibility(Notification.VISIBILITY_PUBLIC)
            .setOngoing(true)
            .setFullScreenIntent(fullScreen, true)
            .setContentIntent(fullScreen)
            .setDeleteIntent(stop)
            .addAction(Notification.Action.Builder(null, "Stop", stop).build())
            .addAction(
                Notification.Action.Builder(
                    null,
                    "Snooze $snoozeMinutes min",
                    service(RingService.SNOOZE),
                ).build(),
            )
            .build()
    }

    fun showMissed(alarms: Collection<Alarm>, reason: String) = manager.notify(
        alarms.first().id,
        MISSED_ID,
        Notification.Builder(context, MISSED)
            .setSmallIcon(R.drawable.ic_alarm)
            .setContentTitle("Missed: " + alarms.joinToString { it.title })
            .setContentText("$reason.")
            .build(),
    )

    private fun service(action: String): PendingIntent = PendingIntent.getService(
        context,
        0,
        Intent(context, RingService::class.java).setAction(action),
        PendingIntent.FLAG_IMMUTABLE,
    )

    companion object {
        const val RINGING_ID = 1
        private const val MISSED_ID = 2
        private const val RINGING = "ringing"
        private const val MISSED = "missed"
    }
}
