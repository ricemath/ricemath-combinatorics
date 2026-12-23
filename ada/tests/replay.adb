with Ada.Characters.Handling;
with Interfaces;
with Ada.Unchecked_Conversion;

package body Replay is

   use Fixture_Reader;

   function To_Float is new
     Ada.Unchecked_Conversion (Interfaces.Unsigned_64, Long_Float);

   Inf : constant Long_Float := To_Float (16#7FF0_0000_0000_0000#);
   NaN : constant Long_Float := To_Float (16#7FF8_0000_0000_0000#);

   function Count (T : Table; Function_Name : String) return Natural is
      Column : constant Natural := Col (T, "function");
      Result : Natural := 0;
   begin
      for R in 1 .. T.Rows loop
         if Field (T, R, Column) = Function_Name then
            Result := Result + 1;
         end if;
      end loop;
      return Result;
   end Count;

   function Text (T : Table; Row : Positive; Name : String) return String is
      Column : constant Natural := Col (T, Name);
   begin
      if Column = 0 then
         raise Bad_Row with "no column " & Name;
      end if;
      return Field (T, Row, Column);
   end Text;

   procedure Check_Rows (T : Table; Function_Name : String) is
      Found : Natural := 0;
   begin
      for R in 1 .. T.Rows loop
         if Text (T, R, "function") = Function_Name then
            Found := Found + 1;
            if Text (T, R, "args")'Length = 0
              or else
                (Text (T, R, "error")'Length > 0
                 and then Text (T, R, "value")'Length > 0)
              or else (for some C of Text (T, R, "scale") => C = ';')
            then
               raise Bad_Row
                 with
                   "row"
                   & Natural'Image (R)
                   & " of "
                   & Function_Name
                   & " breaks the rules of the file";
            end if;
         end if;
      end loop;
      if Found = 0 then
         raise Bad_Row with "no fixture rows for " & Function_Name;
      end if;
   end Check_Rows;

   function Relative_Error (Got, Want : Long_Float) return Long_Float is
      Scale : Long_Float;
   begin
      if Got /= Got or else Want /= Want then
         return
           (if Got /= Got and then Want /= Want
            then 0.0
            else Long_Float'Last);
      end if;
      if Got = Want then
         return 0.0;
      end if;
      Scale := (if abs Want > 1.0 then abs Want else 1.0);
      return abs (Got - Want) / Scale;
   end Relative_Error;

   function Within (Got, Want : Long_Float) return Boolean
   is (Relative_Error (Got, Want) <= Row_Tolerance);

   function Parse_Float (Field : String) return Long_Float is
      Low : constant String := Ada.Characters.Handling.To_Lower (Field);
   begin
      if Low = "nan" then
         return NaN;
      elsif Low = "inf" or else Low = "+inf" or else Low = "infinity" then
         return Inf;
      elsif Low = "-inf" or else Low = "-infinity" then
         return -Inf;
      end if;
      return Long_Float'Value (Field);
   end Parse_Float;

end Replay;
