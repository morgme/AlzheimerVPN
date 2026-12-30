let () =
  let input = open_in "limits" in
  let line = input_line input in
  close_in input;
  let mib, side, pixels =
    Scanf.sscanf line " %d %d %d" (fun m s p -> m, s, p)
  in
  if not (List.mem mib [1; 2; 4; 8; 16]) || side < 1 || side > 46340
     || pixels < 1 || pixels > side * side then failwith "Unsafe image limits";
  let cpp = open_out "flagLimits.h" in
  Printf.fprintf cpp {|#pragma once

namespace FlagLimits {
constexpr int maxBytes = %d * 1024 * 1024;
constexpr bool accepts(long long bytes, int width, int height)
{
    return bytes > 0 && bytes <= maxBytes && width > 0 && height > 0
        && width <= %d && height <= %d && width * height <= %d;
}
}
|} mib side side pixels;
  close_out cpp;
  let kt = open_out "limits.kt" in
  Printf.fprintf kt {|    const val MAX_BYTES = %d * 1024 * 1024

    fun accepts(bytes: Int, width: Int, height: Int): Boolean =
        bytes in 1..MAX_BYTES && width in 1..%d && height in 1..%d &&
            width * height <= %d_%03d_%03d
|} mib side side (pixels / 1000000) ((pixels / 1000) mod 1000) (pixels mod 1000);
  close_out kt
