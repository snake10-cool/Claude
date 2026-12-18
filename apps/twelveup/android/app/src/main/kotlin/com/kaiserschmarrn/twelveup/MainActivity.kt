package com.kaiserschmarrn.twelveup

import android.app.AppOpsManager
import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Process
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.Calendar

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "twelveup/geraet")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "hatNutzungszugriff" -> result.success(hatNutzungszugriff())
                    "nutzungszugriffOeffnen" -> {
                        startActivity(Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS))
                        result.success(null)
                    }
                    "minutenHeute" -> {
                        val pakete = call.argument<List<String>>("pakete") ?: emptyList()
                        result.success(minutenHeute(pakete.toSet()))
                    }
                    "geraeteId" -> result.success(
                        Settings.Secure.getString(contentResolver, Settings.Secure.ANDROID_ID)
                    )
                    "geraetInfo" -> result.success(
                        mapOf(
                            "modell" to "${Build.MANUFACTURER} ${Build.MODEL}",
                            "android" to Build.VERSION.SDK_INT
                        )
                    )
                    else -> result.notImplemented()
                }
            }
    }

    private fun hatNutzungszugriff(): Boolean {
        val ops = getSystemService(Context.APP_OPS_SERVICE) as AppOpsManager
        val modus = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            ops.unsafeCheckOpNoThrow(AppOpsManager.OPSTR_GET_USAGE_STATS, Process.myUid(), packageName)
        } else {
            @Suppress("DEPRECATION")
            ops.checkOpNoThrow(AppOpsManager.OPSTR_GET_USAGE_STATS, Process.myUid(), packageName)
        }
        return modus == AppOpsManager.MODE_ALLOWED
    }

    /** Vordergrund-Zeit seit Mitternacht, nur für die übergebenen Pakete. */
    private fun minutenHeute(pakete: Set<String>): Map<String, Int> {
        if (!hatNutzungszugriff() || pakete.isEmpty()) return emptyMap()
        val usm = getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
        val start = Calendar.getInstance().apply {
            set(Calendar.HOUR_OF_DAY, 0); set(Calendar.MINUTE, 0)
            set(Calendar.SECOND, 0); set(Calendar.MILLISECOND, 0)
        }.timeInMillis
        val ende = System.currentTimeMillis()
        val events = usm.queryEvents(start, ende)
        val offen = HashMap<String, Long>()
        val summe = HashMap<String, Long>()
        val e = UsageEvents.Event()
        while (events.hasNextEvent()) {
            events.getNextEvent(e)
            val p = e.packageName ?: continue
            if (p !in pakete) continue
            when (e.eventType) {
                UsageEvents.Event.ACTIVITY_RESUMED -> offen[p] = e.timeStamp
                UsageEvents.Event.ACTIVITY_PAUSED -> {
                    val s = offen.remove(p) ?: continue
                    summe[p] = (summe[p] ?: 0L) + (e.timeStamp - s)
                }
            }
        }
        for ((p, s) in offen) summe[p] = (summe[p] ?: 0L) + (ende - s)
        return summe.mapValues { (it.value / 60000L).toInt() }
    }

}
