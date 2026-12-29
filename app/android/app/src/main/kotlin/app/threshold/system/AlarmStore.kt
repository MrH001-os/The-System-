package app.threshold.system

import android.content.Context
import android.util.AtomicFile
import org.json.JSONArray
import org.json.JSONObject
import java.io.File

/**
 * Alarms still to be delivered, and the alarm log. Kept in device-protected
 * storage, which is readable after a reboot before the first unlock.
 */
class AlarmStore(context: Context) {
    private val directory = context.createDeviceProtectedStorageContext().filesDir
    private val alarmsFile = AtomicFile(File(directory, "alarms.json"))
    private val logFile = File(directory, "alarm_log.jsonl")

    fun readAlarms(): List<Alarm> {
        if (!alarmsFile.baseFile.exists()) return emptyList()
        val array = JSONArray(alarmsFile.readFully().decodeToString())
        return List(array.length()) { Alarm.fromJson(array.getJSONObject(it)) }
    }

    fun writeAlarms(alarms: List<Alarm>) {
        val json = JSONArray(alarms.map { it.toJson() }).toString()
        val stream = alarmsFile.startWrite()
        stream.write(json.toByteArray())
        alarmsFile.finishWrite(stream)
    }

    fun readLog(): List<String> = if (logFile.exists()) logFile.readLines() else emptyList()

    fun appendLog(line: String) = logFile.appendText(line + "\n")

    fun log(event: String, alarm: Alarm, detail: String = "") = appendLog(
        JSONObject()
            .put("at", System.currentTimeMillis())
            .put("event", event)
            .put("title", alarm.title)
            .put("detail", detail)
            .toString(),
    )
}
