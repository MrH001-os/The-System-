package app.threshold.system

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.PowerManager

class AlarmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val store = AlarmStore(context)
        val id = intent.data!!.schemeSpecificPart
        val alarm = store.readAlarms().find { it.id == id } ?: return

        if (System.currentTimeMillis() > alarm.fireAt + alarm.graceMs) {
            AlarmNotifications(context).showMissed(listOf(alarm), "The phone was off")
            store.log("missed", alarm, "The phone was off")
            AlarmScheduler(context).finish(setOf(id))
            return
        }
        // Android may sleep again as soon as onReceive returns, before the
        // service has started.
        context.getSystemService(PowerManager::class.java)
            .newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "threshold:alarm")
            .acquire(10_000)
        context.startForegroundService(RingService.ringIntent(context, id))
    }
}
