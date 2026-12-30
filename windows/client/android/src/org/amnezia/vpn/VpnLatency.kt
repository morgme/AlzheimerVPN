package org.amnezia.vpn

import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import android.os.SystemClock
import java.net.Proxy
import java.net.InetSocketAddress
import java.net.URL
import javax.net.ssl.HttpsURLConnection
import kotlinx.coroutines.currentCoroutineContext
import kotlinx.coroutines.ensureActive

// Only the foreground dashboard asks for a measurement. Never use a protected
// socket, default-network fallback, cookies from the subscription or profile URLs.
internal object VpnLatency {
    private val target = URL("https://www.gstatic.com/generate_204")

    suspend fun measure(cm: ConnectivityManager, tcp: Boolean = false): Long? {
        val vpn = cm.activeNetwork ?: return null
        fun active() = cm.activeNetwork == vpn &&
            cm.getNetworkCapabilities(vpn)?.hasTransport(NetworkCapabilities.TRANSPORT_VPN) == true &&
            cm.getLinkProperties(vpn)?.routes?.any { it.isDefaultRoute } == true
        if (!active()) return null
        val samples = LongArray(SessionPolicy.SAMPLE_COUNT)
        val deadline = SystemClock.elapsedRealtimeNanos() + SessionPolicy.BUDGET_MS * 1_000_000L
        fun remaining(): Int {
            val ms = (deadline - SystemClock.elapsedRealtimeNanos()) / 1_000_000
            if (ms <= 0) throw java.net.SocketTimeoutException()
            return minOf(SessionPolicy.TIMEOUT_MS, ms).toInt()
        }
        if (tcp) {
            val addresses = vpn.getAllByName(target.host)
            val address = addresses.firstOrNull { it.address.size == 4 } ?: addresses.firstOrNull() ?: return null
            val destination = InetSocketAddress(address, 443)
            for (i in samples.indices) {
                currentCoroutineContext().ensureActive()
                if (!active()) return null
                vpn.socketFactory.createSocket().use { socket ->
                    val timeout = remaining()
                    val start = SystemClock.elapsedRealtimeNanos()
                    socket.connect(destination, timeout)
                    val ns = SystemClock.elapsedRealtimeNanos() - start
                    samples[i] = SessionPolicy.milliseconds(ns)
                }
                remaining()
            }
            return SessionPolicy.median(samples).takeIf { active() }
        }
        val requests = mutableListOf<HttpsURLConnection>()
        try {
            for (i in -SessionPolicy.HTTPS_WARMUPS until samples.size) {
                currentCoroutineContext().ensureActive()
                if (!active()) return null
                val request = vpn.openConnection(target, Proxy.NO_PROXY) as HttpsURLConnection
                requests.add(request)
                request.instanceFollowRedirects = false
                request.useCaches = false
                request.connectTimeout = remaining()
                request.readTimeout = remaining()
                request.requestMethod = "HEAD"
                request.connect()
                val start = SystemClock.elapsedRealtimeNanos()
                currentCoroutineContext().ensureActive()
                remaining()
                if (request.responseCode != 204) return null
                val elapsed = SystemClock.elapsedRealtimeNanos() - start
                request.inputStream.close()
                remaining()
                // Discard the warm-up. Keep a median so a single stall cannot dominate.
                if (i >= 0) samples[i] = SessionPolicy.milliseconds(elapsed)
            }
            return SessionPolicy.median(samples).takeIf { active() }
        } finally {
            requests.forEach { runCatching { it.disconnect() } }
        }
    }
}
