module FlagBuffer

let limit : nat = 16777216
let initial : nat = 65536

(* Model the doubling steps in FlagLimits.read on a full buffer. *)
let grow
  (capacity:nat{initial <= capacity /\ capacity < limit /\ (capacity == 65536 \/ capacity == 131072 \/
      capacity == 262144 \/ capacity == 524288 \/ capacity == 1048576 \/
      capacity == 2097152 \/ capacity == 4194304 \/ capacity == 8388608)})
  : Tot (next:nat{capacity < next /\ next <= limit /\ next < 2147483648})
  = capacity * 2

let remaining (capacity:nat{capacity <= limit}) (used:nat{used < capacity})
  : Tot (count:nat{count > 0 /\ used + count == capacity})
  = capacity - used
