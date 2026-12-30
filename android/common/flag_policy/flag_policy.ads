package Flag_Policy with SPARK_Mode => On is
   Max_MiB : constant := 16;
   Max_Side : constant := 16_384;
   Max_Pixels : constant := 24_000_000;

   function Accepts (Bytes, Width, Height : Integer) return Boolean is
     (Bytes in 1 .. Max_MiB * 1024 * 1024
      and then Width in 1 .. Max_Side
      and then Height in 1 .. Max_Side
      and then Width * Height <= Max_Pixels)
     with Post => (if Accepts'Result then
                     Bytes > 0 and Width > 0 and Height > 0
                     and Long_Long_Integer (Width) * Long_Long_Integer (Height)
                         <= Max_Pixels);
end Flag_Policy;
