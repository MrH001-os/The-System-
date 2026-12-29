package app.threshold.system

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/** Runs after a reboot, an app update and a clock or time zone change. */
class RearmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        AlarmScheduler(context).rearm(intent.action!!.substringAfterLast('.'))
    }
}
