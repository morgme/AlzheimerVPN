package org.amnezia.vpn

import java.io.File

fun main(args: Array<String>) {
    for (n in listOf(0, 1, 65535, 65536, 65537, FlagLimits.MAX_BYTES, FlagLimits.MAX_BYTES + 1)) {
        val bytes = ByteArray(n) { it.toByte() }
        val result = runCatching { FlagLimits.read(bytes.inputStream()) }
        if (n in 1..FlagLimits.MAX_BYTES) check(result.getOrThrow().contentEquals(bytes))
        else check(result.exceptionOrNull() is IllegalArgumentException)
    }
    File(args.single()).forEachLine { line ->
        val (n, w, h) = line.split(" ").map { it.toInt() }
        println(if (FlagLimits.accepts(n, w, h)) "1" else "0")
    }
}
