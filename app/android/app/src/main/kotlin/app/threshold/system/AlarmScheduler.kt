package app.threshold.system

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.net.Uri

/** Keeps AlarmManager in step with [AlarmStore]. */
class AlarmScheduler(private val context: Context) {
    private val store = AlarmStore(context)
    private val manager = context.getSystemService(AlarmManager::class.java)

    fun replaceAll(alarms: List<Alarm>) {
        store.readAlarms().forEach { manager.cancel(fireIntent(it)) }
        store.writeAlarms(alarms)
        alarms.forEach(::arm)
    }

    /** Android forgets alarms on reboot. One already due fires at once. */
    fun rearm(reason: String) {
        for (alarm in store.readAlarms()) {
            arm(alarm)
            store.log("rearmed", alarm, reason)
        }
    }

    fun finish(ids: Set<String>) = replaceAll(store.readAlarms().filter { it.id !in ids })

    fun snooze(ids: Set<String>, until: Long) = replaceAll(
        store.readAlarms().map { if (it.id in ids) it.copy(fireAt = until) else it },
    )

    private fun arm(alarm: Alarm) {
        val openApp = PendingIntent.getActivity(
            context,
            0,
            Intent(context, MainActivity::class.java),
            PendingIntent.FLAG_IMMUTABLE,
        )
        manager.setAlarmClock(
            AlarmManager.AlarmClockInfo(alarm.fireAt, openApp),
            fireIntent(alarm),
        )
    }

    /** The id is in the data URI because extras do not tell intents apart. */
    private fun fireIntent(alarm: Alarm): PendingIntent = PendingIntent.getBroadcast(
        context,
        0,
        Intent(context, AlarmReceiver::class.java)
            .setData(Uri.fromParts("alarm", alarm.id, null)),
        PendingIntent.FLAG_IMMUTABLE,
    )
}
