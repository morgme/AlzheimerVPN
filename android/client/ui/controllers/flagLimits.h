#pragma once

namespace FlagLimits {
constexpr int maxBytes = 16 * 1024 * 1024;
constexpr bool accepts(long long bytes, int width, int height)
{
    return bytes > 0 && bytes <= maxBytes && width > 0 && height > 0
        && width <= 16384 && height <= 16384 && width * height <= 24000000;
}
}
