package android.net
import android.os.SystemClock
import java.net.*
import javax.net.ssl.HttpsURLConnection
import java.io.ByteArrayInputStream

class NetworkCapabilities(val vpn: Boolean) {
    companion object { const val TRANSPORT_VPN = 4 }
    fun hasTransport(type: Int) = type == TRANSPORT_VPN && vpn
}
class Route(val isDefaultRoute: Boolean)
class LinkProperties(default: Boolean) { val routes = listOf(Route(default)) }
class ConnectivityManager(var vpn: Boolean = true, var default: Boolean = true) {
    var activeNetwork: Network? = Network(this)
    fun getNetworkCapabilities(network: Network) = NetworkCapabilities(vpn && network == activeNetwork)
    fun getLinkProperties(network: Network) = LinkProperties(default && network == activeNetwork)
}
class Network(val cm: ConnectivityManager) {
    fun getAllByName(host: String) = arrayOf(InetAddress.getByAddress(host, byteArrayOf(127,0,0,1)))
    val socketFactory = TestSockets()
    inner class TestSockets {
        fun createSocket() = object : Socket() {
            override fun connect(endpoint: SocketAddress, timeout: Int) {
                check((endpoint as InetSocketAddress).port == 443 && timeout in 1..2500)
                SystemClock.time += delays[calls++] * 1000000L
                if (drop) cm.activeNetwork = null
            }
            override fun close() { closed++ }
        }
    }
    var setupMs = 300L
    var delays = listOf(1600L, 31L, 890L, 42L)
    var calls = 0
    var closed = 0
    var code = 204
    var drop = false
    var loseRoute = false
    fun openConnection(target: URL, proxy: Proxy): URLConnection {
        check(proxy == Proxy.NO_PROXY && target.protocol == "https")
        calls++
        return object : HttpsURLConnection(target) {
            override fun connect() { SystemClock.time += setupMs * 1000000L }
            override fun getResponseCode(): Int {
                check(!instanceFollowRedirects && !useCaches && requestMethod == "HEAD")
                check(connectTimeout > 0 && readTimeout > 0)
                SystemClock.time += delays[calls-1] * 1000000L
                if (loseRoute && calls == 2) cm.default = false
                if (drop && calls == 2) cm.activeNetwork = null
                return code
            }
            override fun getInputStream() = ByteArrayInputStream(byteArrayOf())
            override fun disconnect() { closed++ }
            override fun usingProxy() = false
            override fun getCipherSuite() = ""
            override fun getLocalCertificates() = null
            override fun getServerCertificates() = null
        }
    }
}
