package org.amnezia.vpn

import java.io.InputStream

internal object FlagLimits {
    const val MAX_BYTES = 16 * 1024 * 1024

    fun accepts(bytes: Int, width: Int, height: Int): Boolean =
        bytes in 1..MAX_BYTES && width in 1..16384 && height in 1..16384 &&
            width * height <= 24_000_000

    // Content providers may omit or misreport the stream length.
    fun read(input: InputStream): ByteArray {
        var data = ByteArray(64 * 1024)
        var used = 0
        while (true) {
            if (used == data.size) {
                if (used == MAX_BYTES) {
                    require(input.read() == -1)
                    return data
                }
                data = data.copyOf(used * 2)
            }
            val count = input.read(data, used, data.size - used)
            if (count == -1) break
            require(count > 0)
            used += count
        }
        require(used > 0)
        return data.copyOf(used)
    }
}
