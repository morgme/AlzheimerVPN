package org.amnezia.vpn

import android.net.VpnService
import android.os.Build
import android.os.SystemClock
import android.util.AtomicFile
import java.io.File
import java.util.concurrent.Executors
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Job
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import org.json.JSONObject

class LocalVpnStats(private val service: VpnService) {
    private val file = AtomicFile(File(service.noBackupFilesDir, FILE_NAME))
    private var started = 0L
    private var ticker: Job? = null
    private var locked: Boolean? = null

    private var country = ""
    private var countryName = ""
    private var protocol = ""

    fun start(scope: CoroutineScope, code: String, title: String, label: String) {
        if (started != 0L) return
        country = code.ifBlank { "_" }
        countryName = title.ifBlank { code }
        protocol = label.ifBlank { "_" }
        started = SystemClock.elapsedRealtime()
        locked = if (Build.VERSION.SDK_INT >= 29) service.isLockdownEnabled else null
        update(SessionPolicy.Event.OPENED)
        ticker = scope.launch {
            while (true) {
                delay(60000)
                if (Build.VERSION.SDK_INT >= 29) locked = service.isLockdownEnabled
                update()
            }
        }
    }

    fun stop() {
        if (started == 0L) return
        ticker?.cancel()
        update(SessionPolicy.Event.CLOSED)
        started = 0
    }

    private fun update(event: SessionPolicy.Event = SessionPolicy.Event.HEARTBEAT) {
        val now = SystemClock.elapsedRealtime()
        val start = started
        val lockdown = locked
        val location = country
        val title = countryName
        val transport = protocol
        writer.execute {
            runCatching {
                val data = read(file.baseFile)
                val last = data.optLong("last")
                val action = SessionPolicy.decide(event, start, data.optLong("start"), last, now)
                if (action == SessionPolicy.Action.IGNORE) return@execute
                val newSession = action == SessionPolicy.Action.BEGIN_SESSION
                if (newSession) {
                    data.put("sessions", SessionPolicy.add(data.optLong("sessions"), 1))
                    data.put("start", start)
                }
                val delta = now - if (newSession) start else last
                data.put("duration", SessionPolicy.add(data.optLong("duration"), delta))
                fun add(group: String, key: String, label: String) {
                    val rows = data.optJSONObject(group) ?: JSONObject()
                    val row = rows.optJSONObject(key) ?: JSONObject()
                    row.put("name", label)
                    row.put("duration", SessionPolicy.add(row.optLong("duration"), delta))
                    if (newSession) row.put("sessions", SessionPolicy.add(row.optLong("sessions"), 1))
                    rows.put(key, row)
                    data.put(group, rows)
                }
                add("countries", location, title)
                add("protocols", transport, transport)
                data.put("activeCountry", location)
                data.put("activeProtocol", transport)
                data.put("last", now)
                data.put("locked", lockdown)
                data.remove("sum")
                data.remove("count")
                if (action == SessionPolicy.Action.FINALIZE) {
                    data.remove("start")
                    data.remove("activeCountry")
                    data.remove("activeProtocol")
                }
                val out = file.startWrite()
                try {
                    out.write(data.toString().toByteArray())
                    file.finishWrite(out)
                } catch (ex: Exception) {
                    file.failWrite(out)
                }
            }
        }
    }

    companion object {
        private const val FILE_NAME = "vpn-metrics.json"
        private val writer = Executors.newSingleThreadExecutor()
        private fun read(file: File) = runCatching { JSONObject(file.readText()) }.getOrElse { JSONObject() }

        fun snapshot(activity: AmneziaActivity): String {
            val data = read(File(activity.noBackupFilesDir, FILE_NAME))
            val now = SystemClock.elapsedRealtime()
            data.put("now", now)
            data.put("reduceMotion", !android.animation.ValueAnimator.areAnimatorsEnabled())
            if (Build.VERSION.SDK_INT >= 31) {
                val accent = activity.getColor(android.R.color.system_accent1_200)
                data.put("monet", String.format("#%06X", accent and 0xffffff))
            }
            return data.toString()
        }
    }
}
