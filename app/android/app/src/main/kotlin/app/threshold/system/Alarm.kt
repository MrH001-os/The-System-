package app.threshold.system

import org.json.JSONObject

/** Mirrors the JSON form of `Alarm` in packages/core, which sets every value. */
data class Alarm(
    val id: String,
    val title: String,
    val body: String,
    val fireAt: Long,
    val graceMs: Long,
    val ringMs: Long,
    val snoozeMs: Long,
) {
    fun toJson(): JSONObject = JSONObject()
        .put("id", id)
        .put("title", title)
        .put("body", body)
        .put("fireAt", fireAt)
        .put("graceMs", graceMs)
        .put("ringMs", ringMs)
        .put("snoozeMs", snoozeMs)

    companion object {
        fun fromJson(json: JSONObject) = Alarm(
            id = json.getString("id"),
            title = json.getString("title"),
            body = json.getString("body"),
            fireAt = json.getLong("fireAt"),
            graceMs = json.getLong("graceMs"),
            ringMs = json.getLong("ringMs"),
            snoozeMs = json.getLong("snoozeMs"),
        )
    }
}
