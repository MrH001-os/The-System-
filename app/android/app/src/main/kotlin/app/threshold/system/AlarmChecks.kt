package app.threshold.system

import android.Manifest
import android.annotation.SuppressLint
import android.app.Activity
import android.app.NotificationManager
import android.content.Intent
import android.content.pm.PackageManager
import android.media.AudioManager
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.Settings

/** The phone settings an alarm depends on. */
class AlarmChecks(private val activity: Activity) {
    private val notifications = activity.getSystemService(NotificationManager::class.java)

    fun read(): Map<String, Boolean> = mapOf(
        "notifications" to notifications.areNotificationsEnabled(),
        "fullScreen" to (
            Build.VERSION.SDK_INT < Build.VERSION_CODES.UPSIDE_DOWN_CAKE ||
                notifications.canUseFullScreenIntent()
            ),
        "battery" to activity.getSystemService(PowerManager::class.java)
            .isIgnoringBatteryOptimizations(activity.packageName),
        "volume" to (
            activity.getSystemService(AudioManager::class.java)
                .getStreamVolume(AudioManager.STREAM_ALARM) > 0
            ),
    )

    @SuppressLint("BatteryLife", "InlinedApi")
    fun fix(check: String) {
        val app = Uri.fromParts("package", activity.packageName, null)
        when (check) {
            "notifications" -> requestNotifications()
            "fullScreen" -> activity.startActivity(
                Intent(Settings.ACTION_MANAGE_APP_USE_FULL_SCREEN_INTENT, app),
            )
            "battery" -> activity.startActivity(
                Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS, app),
            )
            "volume" -> activity.startActivity(Intent(Settings.ACTION_SOUND_SETTINGS))
            "appSettings" -> activity.startActivity(
                Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, app),
            )
        }
    }

    /** Android ignores the request after two refusals, so then open settings. */
    private fun requestNotifications() {
        val permission = Manifest.permission.POST_NOTIFICATIONS
        val canAsk = Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
            activity.checkSelfPermission(permission) != PackageManager.PERMISSION_GRANTED
        val preferences = activity.getPreferences(Activity.MODE_PRIVATE)
        val asked = preferences.getBoolean(ASKED, false)
        if (canAsk && (!asked || activity.shouldShowRequestPermissionRationale(permission))) {
            preferences.edit().putBoolean(ASKED, true).apply()
            activity.requestPermissions(arrayOf(permission), 0)
        } else {
            activity.startActivity(
                Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                    .putExtra(Settings.EXTRA_APP_PACKAGE, activity.packageName),
            )
        }
    }

    private companion object {
        const val ASKED = "asked_for_notifications"
    }
}
