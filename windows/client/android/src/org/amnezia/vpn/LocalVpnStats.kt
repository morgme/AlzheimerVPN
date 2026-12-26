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
        update(newSession = true)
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
        update(finished = true)
        started = 0
    }

    private fun update(newSession: Boolean = false, finished: Boolean = false) {
        val now = SystemClock.elapsedRealtime()
        val start = started
        val lockdown = locked
        val location = country
        val title = countryName
        val transport = protocol
        writer.execute {
            runCatching {
                val data = read(file.baseFile)
                if (newSession) {
                    data.put("sessions", data.optLong("sessions") + 1)
                    data.put("start", start)
                    data.put("last", start)
                }
                if (data.optLong("start") != start) return@execute
                val delta = (now - data.optLong("last")).coerceAtLeast(0)
                data.put("duration", data.optLong("duration") + delta)
                fun add(group: String, key: String, label: String) {
                    val rows = data.optJSONObject(group) ?: JSONObject()
                    val row = rows.optJSONObject(key) ?: JSONObject()
                    row.put("name", label)
                    row.put("duration", row.optLong("duration") + delta)
                    if (newSession) row.put("sessions", row.optLong("sessions") + 1)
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
                if (finished) {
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
