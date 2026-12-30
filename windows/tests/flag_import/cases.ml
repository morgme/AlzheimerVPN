(* Byte counts, decoder dimensions, and integer edge cases. *)
let sizes = [-1; 0; 1; 65536; 16777215; 16777216; 16777217; 2147483647]
let dims = [-1; 0; 1; 96; 128; 3999; 4000; 4001; 6000; 16384; 16385; 2147483647]
let () =
  List.iter (fun n -> List.iter (fun w -> List.iter (fun h ->
    Printf.printf "%d %d %d\n" n w h
  ) dims) dims) sizes
