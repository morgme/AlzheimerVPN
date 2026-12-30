package Session_Policy with SPARK_Mode => On is
   type Event is (Opened, Heartbeat, Closed);
   type Action is (Ignore, Begin_Session, Accumulate, Finalize);

   function Decide (Kind : Event; Matches, Monotonic : Boolean) return Action is
     (if Kind = Opened then Begin_Session
      elsif not Matches or not Monotonic then Ignore
      elsif Kind = Closed then Finalize
      else Accumulate)
     with Post =>
       (if Decide'Result in Accumulate | Finalize then Matches and Monotonic)
       and (if Decide'Result = Begin_Session then Kind = Opened);

   type Counter is range 0 .. 2 ** 63 - 1;
   function Add (Total, Delta_Ms : Counter) return Counter is
     (if Delta_Ms > Counter'Last - Total then Counter'Last
      else Total + Delta_Ms)
     with Post => Add'Result >= Total;
end Session_Policy;
