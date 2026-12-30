with Ada.Text_IO; use Ada.Text_IO;
with Flag_Policy; use Flag_Policy;
procedure Emit_Limits is
begin
   Put_Line (Integer'Image (Max_MiB) & Integer'Image (Max_Side)
             & Integer'Image (Max_Pixels));
end Emit_Limits;
