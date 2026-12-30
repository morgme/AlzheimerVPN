package org.amnezia.vpn

import org.amnezia.vpn.SessionPolicy.Action
import org.amnezia.vpn.SessionPolicy.Event

fun main() {
    val values = longArrayOf(1, 2, 3, 9999, Long.MAX_VALUE)
    for (a in values) for (b in values) for (c in values) {
        val input = longArrayOf(a, b, c)
        check(SessionPolicy.median(input) == input.sorted()[1])
        check(input.contentEquals(longArrayOf(a, b, c)))
    }
    for (ns in listOf(0L, 1L, 499999L, 500000L, 1499999L, 1500000L, 9999999999L)) {
        check(SessionPolicy.milliseconds(ns) == ((ns + 500000) / 1000000).coerceAtLeast(1))
    }
    for (event in Event.values()) for (stored in listOf(0L, 3L, 4L)) {
        for (last in listOf(0L, 3L, 4L, 5L, 6L, 7L)) {
            val expected = when {
                event == Event.OPENED -> Action.BEGIN_SESSION
                stored != 4L || last !in 4L..6L -> Action.IGNORE
                event == Event.CLOSED -> Action.FINALIZE
                else -> Action.ACCUMULATE
            }
            check(SessionPolicy.decide(event, 4L, stored, last, 6L) == expected)
        }
    }
    check(SessionPolicy.add(Long.MAX_VALUE - 1, 3) == Long.MAX_VALUE)
    check(SessionPolicy.add(-1, 5) == 5L)
    check(SessionPolicy.add(5, -1) == 5L)
    check(SessionPolicy.intervalSeconds(1) == 60)
    check(SessionPolicy.intervalSeconds(SessionPolicy.TIMED_OUT) == 15)
    check(SessionPolicy.intervalSeconds(SessionPolicy.UNAVAILABLE) == 15)
    println("Session policy OK")
}
