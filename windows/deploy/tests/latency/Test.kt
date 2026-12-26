package org.amnezia.vpn
import android.net.ConnectivityManager
import kotlinx.coroutines.runBlocking

fun main() = runBlocking {
    suspend fun verify(cm: ConnectivityManager, calls: Int, expected: Long? = null) {
        val net = cm.activeNetwork!!
        check(VpnLatency.measure(cm) == expected)
        check(net.calls == calls && net.closed == calls)
    }
    verify(ConnectivityManager(), 4, 42L)
    verify(ConnectivityManager(vpn = false), 0)
    verify(ConnectivityManager(default = false), 0)
    verify(ConnectivityManager().apply { activeNetwork!!.code = 302 }, 1)
    verify(ConnectivityManager().apply { activeNetwork!!.drop = true }, 2)
    check(VpnLatency.measure(ConnectivityManager().apply { activeNetwork = null }) == null)
    verify(ConnectivityManager().apply { activeNetwork!!.delays = listOf(5L, 201L, 210L, 202L) }, 4, 202L)
    verify(ConnectivityManager().apply { activeNetwork!!.code = 500 }, 1)
    val slow = ConnectivityManager().apply { activeNetwork!!.setupMs = 10000L }
    check(runCatching { VpnLatency.measure(slow) }.exceptionOrNull() is java.net.SocketTimeoutException)
    check(slow.activeNetwork!!.closed == 1)
    verify(ConnectivityManager().apply { activeNetwork!!.loseRoute = true }, 2)
    verify(ConnectivityManager().apply { activeNetwork!!.delays = listOf(10L, 83L, 12L, 44L) }, 4, 44L)
    val tcp = ConnectivityManager()
    val net = tcp.activeNetwork!!
    net.delays = listOf(23L, 210L, 32L)
    check(VpnLatency.measure(tcp, true) == 32L && net.closed == 3)
    check(VpnLatency.measure(ConnectivityManager(vpn = false), true) == null)
    check(VpnLatency.measure(ConnectivityManager().apply { activeNetwork!!.drop = true }, true) == null)
    println("14 latency tests passed")
}
