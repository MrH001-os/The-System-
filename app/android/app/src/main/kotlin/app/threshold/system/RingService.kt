package app.threshold.system

import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.PowerManager
import android.os.VibrationEffect
import android.os.Vibrator

/**
 * Rings until stopped, snoozed or timed out. Alarms that come due meanwhile
 * join in, so one answer silences all of them.
 */
class RingService : Service() {
    private val ringing = linkedMapOf<String, Alarm>()
    private val handler = Handler(Looper.getMainLooper())
    private var player: MediaPlayer? = null

    override fun onBind(intent: Intent?) = null

    override fun onStartCommand(intent: Intent, flags: Int, startId: Int): Int {
        when (intent.action) {
            RING -> ring(intent.data!!.schemeSpecificPart)
            STOP -> stopRinging()
            SNOOZE -> snooze()
        }
        // If the process is killed while ringing, Android starts it again.
        return START_REDELIVER_INTENT
    }

    override fun onDestroy() {
        handler.removeCallbacksAndMessages(null)
        player?.release()
        getSystemService(Vibrator::class.java).cancel()
        titles = ""
        onTitlesChanged?.invoke()
    }

    private fun ring(id: String) {
        val store = AlarmStore(this)
        val alarm = store.readAlarms().find { it.id == id }
        if (alarm == null) {
            if (ringing.isEmpty()) stopSelf()
            return
        }
        val isRepeat = ringing.put(id, alarm) != null
        titles = ringing.values.joinToString("\n") { it.title }
        onTitlesChanged?.invoke()
        showInForeground()
        if (isRepeat) return
        val lateSeconds = (System.currentTimeMillis() - alarm.fireAt) / 1000
        store.log("fired", alarm, "$lateSeconds s after the set time")
        if (player == null) {
            startSound()
            handler.postDelayed(::timeOut, alarm.ringMs)
        }
    }

    private fun showInForeground() {
        val notification = AlarmNotifications(this).ringing(ringing.values)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            startForeground(
                AlarmNotifications.RINGING_ID,
                notification,
                ServiceInfo.FOREGROUND_SERVICE_TYPE_SYSTEM_EXEMPTED,
            )
        } else {
            startForeground(AlarmNotifications.RINGING_ID, notification)
        }
    }

    private fun startSound() {
        val attributes = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_ALARM)
            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
            .build()
        player = MediaPlayer().apply {
            setAudioAttributes(attributes)
            setWakeMode(this@RingService, PowerManager.PARTIAL_WAKE_LOCK)
            assets.openFd(SOUND).use(::setDataSource)
            isLooping = true
            prepare()
            start()
        }
        getSystemService(Vibrator::class.java).vibrate(
            VibrationEffect.createWaveform(longArrayOf(0, 600, 600), 0),
            attributes,
        )
    }

    private fun stopRinging() {
        ringing.values.forEach { AlarmStore(this).log("stopped", it) }
        AlarmScheduler(this).finish(ringing.keys)
        stopSelf()
    }

    private fun snooze() {
        ringing.values.firstOrNull()?.let { first ->
            ringing.values.forEach { AlarmStore(this).log("snoozed", it) }
            AlarmScheduler(this)
                .snooze(ringing.keys, System.currentTimeMillis() + first.snoozeMs)
        }
        stopSelf()
    }

    private fun timeOut() {
        AlarmNotifications(this).showMissed(ringing.values, "Nobody answered")
        ringing.values.forEach { AlarmStore(this).log("missed", it, "Nobody answered") }
        AlarmScheduler(this).finish(ringing.keys)
        stopSelf()
    }

    companion object {
        const val RING = "ring"
        const val STOP = "stop"
        const val SNOOZE = "snooze"
        private const val SOUND = "flutter_assets/assets/sounds/alarm.wav"

        /** What [RingActivity] shows. Empty when nothing rings. */
        var titles = ""
            private set

        /** Set by [RingActivity] while it is on screen. */
        var onTitlesChanged: (() -> Unit)? = null

        fun ringIntent(context: Context, id: String): Intent =
            Intent(context, RingService::class.java)
                .setAction(RING)
                .setData(Uri.fromParts("alarm", id, null))
    }
}
