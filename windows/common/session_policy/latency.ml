type probe = Tcp | Https

let warmups = function Tcp -> 0 | Https -> 1
let samples = 3
let timeout_ms = 2500
let deadline_ms = 9000

let median_index a b c =
  if a <= b then (if b <= c then 1 else if a <= c then 2 else 0)
  else if a <= c then 0 else if b <= c then 2 else 1

let mask a b c =
  (if a <= b then 4 else 0) + (if b <= c then 2 else 0)
  + (if a <= c then 1 else 0)

let table = Array.make 8 (-1)

let () =
  for a = 0 to 3 do
    for b = 0 to 3 do
      for c = 0 to 3 do
        let i = median_index a b c in
        let k = mask a b c in
        let sorted = List.sort compare [a; b; c] in
        assert (List.nth [a; b; c] i = List.nth sorted 1);
        assert (table.(k) = -1 || table.(k) = i);
        table.(k) <- i
      done
    done
  done;
  Printf.printf "%d %d %d %d %d\n" samples (warmups Tcp) (warmups Https)
    timeout_ms deadline_ms;
  Array.iter (Printf.printf "%d ") table;
  print_newline ()
