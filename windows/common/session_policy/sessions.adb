with Ada.Text_IO; use Ada.Text_IO;
with Session_Policy; use Session_Policy;
procedure Sessions is
begin
   pragma Assert (Add (Counter'Last - 1, 2) = Counter'Last);
   pragma Assert (Add (3, 4) = 7);
   for Kind in Event loop
      for Matches in Boolean loop
         for Monotonic in Boolean loop
            Put_Line (Action'Image (Decide (Kind, Matches, Monotonic)));
         end loop;
      end loop;
   end loop;
end Sessions;
