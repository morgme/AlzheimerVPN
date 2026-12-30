with Ada.Text_IO; use Ada.Text_IO;
with Ada.Integer_Text_IO;
with Ada.Command_Line;
with Flag_Policy;
procedure Reference is
   Input : File_Type;
   N, W, H : Integer;
begin
   Open (Input, In_File, Ada.Command_Line.Argument (1));
   while not End_Of_File (Input) loop
      Ada.Integer_Text_IO.Get (Input, N);
      Ada.Integer_Text_IO.Get (Input, W);
      Ada.Integer_Text_IO.Get (Input, H);
      Skip_Line (Input);
      Put_Line (if Flag_Policy.Accepts (N, W, H) then "1" else "0");
   end loop;
   Close (Input);
end Reference;
