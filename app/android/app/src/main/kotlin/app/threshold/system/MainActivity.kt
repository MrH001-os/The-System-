package app.threshold.system

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import org.json.JSONArray

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // A force stop drops all alarms without telling the app.
        AlarmScheduler(this).rearm("App opened")
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "threshold/alarms")
            .setMethodCallHandler(::handle)
    }

    private fun handle(call: MethodCall, result: MethodChannel.Result) {
        val store = AlarmStore(this)
        when (call.method) {
            "readAlarms" ->
                result.success(JSONArray(store.readAlarms().map { it.toJson() }).toString())
            "writeAlarms" -> {
                val array = JSONArray(call.arguments<String>()!!)
                AlarmScheduler(this).replaceAll(
                    List(array.length()) { Alarm.fromJson(array.getJSONObject(it)) },
                )
                result.success(null)
            }
            "readLog" -> result.success(store.readLog())
            "appendLog" -> {
                store.appendLog(call.arguments<String>()!!)
                result.success(null)
            }
            "readChecks" -> result.success(AlarmChecks(this).read())
            "fixCheck" -> {
                AlarmChecks(this).fix(call.arguments<String>()!!)
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }
}
