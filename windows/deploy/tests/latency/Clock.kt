package android.os
object SystemClock {
    var time = 0L
    fun elapsedRealtimeNanos() = time
}
