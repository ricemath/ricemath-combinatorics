with Ada.Characters.Latin_1;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded;
with Ada.Text_IO;

package body Docs_Check is

   LF : constant Character := Ada.Characters.Latin_1.LF;

   Parts : constant array (1 .. 8) of access constant String :=
     [new String'("**In plain words:**"),
      new String'("**Call:**"),
      new String'("**Inputs:**"),
      new String'("| Name | Type | Unit | Meaning | Limits |"),
      new String'("**Result:**"),
      new String'("**Errors:**"),
      new String'("**Example:**"),
      new String'("**Method:**")];

   function Has (Text, Part : String) return Boolean
   is (Ada.Strings.Fixed.Index (Text, Part) /= 0);

   function Read (Path : String) return String is
      File   : Ada.Text_IO.File_Type;
      Result : Ada.Strings.Unbounded.Unbounded_String;
   begin
      Ada.Text_IO.Open (File, Ada.Text_IO.In_File, Path);
      while not Ada.Text_IO.End_Of_File (File) loop
         Ada.Strings.Unbounded.Append (Result, Ada.Text_IO.Get_Line (File));
         Ada.Strings.Unbounded.Append (Result, LF);
      end loop;
      Ada.Text_IO.Close (File);
      return Ada.Strings.Unbounded.To_String (Result);
   end Read;

   function Block (Doc, Marker : String) return String is
      Start      : constant Natural := Ada.Strings.Fixed.Index (Doc, Marker);
      Fence      : Natural;
      Body_Start : Natural;
      Close      : Natural;
   begin
      if Start = 0 then
         return "<no block>";
      end if;
      Fence := Ada.Strings.Fixed.Index (Doc, "```", Start);
      if Fence = 0 then
         return "<no block>";
      end if;
      Body_Start := Ada.Strings.Fixed.Index (Doc, "" & LF, Fence);
      if Body_Start = 0 then
         return "<no block>";
      end if;
      Body_Start := Body_Start + 1;
      Close := Ada.Strings.Fixed.Index (Doc, LF & "```", Body_Start - 1);
      if Close = 0 then
         return "<no block>";
      end if;
      return Doc (Body_Start .. Close);
   end Block;

   --  The index of the last character of the line that starts at From.
   function Line_End (S : String; From : Integer) return Integer is
   begin
      for J in From .. S'Last loop
         if S (J) = LF then
            return J - 1;
         end if;
      end loop;
      return S'Last;
   end Line_End;

   function Diff (Expected, Actual : String) return String is
      E    : Integer := Expected'First;
      A    : Integer := Actual'First;
      Line : Positive := 1;
   begin
      while E <= Expected'Last or else A <= Actual'Last loop
         declare
            E_End : constant Integer := Line_End (Expected, E);
            A_End : constant Integer := Line_End (Actual, A);
            E_Txt : constant String :=
              (if E <= Expected'Last then Expected (E .. E_End) else "");
            A_Txt : constant String :=
              (if A <= Actual'Last then Actual (A .. A_End) else "");
         begin
            if E_Txt /= A_Txt then
               return
                 "line"
                 & Line'Image
                 & ": expected """
                 & E_Txt
                 & """ but found """
                 & A_Txt
                 & """";
            end if;
            E := E_End + 2;
            A := A_End + 2;
            Line := Line + 1;
         end;
      end loop;
      return "";
   end Diff;

   --  The section of function Name in Doc, from its heading to the next one.
   function Section (Doc, Name : String) return String is
      Head  : constant String := LF & "### `" & Name & "`" & LF;
      Start : constant Natural := Ada.Strings.Fixed.Index (Doc, Head);
      Next  : Natural;
   begin
      if Start = 0 then
         return "";
      end if;
      Next := Ada.Strings.Fixed.Index (Doc, LF & "##", Start + Head'Length);
      if Next = 0 then
         Next := Doc'Last;
      end if;
      return Doc (Start .. Next);
   end Section;

   function Complete (Text : String) return Boolean is
   begin
      for P of Parts loop
         if not Has (Text, P.all) then
            return False;
         end if;
      end loop;
      return Text'Length > 0;
   end Complete;

   --  The name after Keyword in Line ("" when Line is not a declaration).
   function Declared (Line, Keyword : String) return String is
      Lead : constant String := "   " & Keyword & " ";
   begin
      if Line'Length <= Lead'Length
        or else Line (Line'First .. Line'First + Lead'Length - 1) /= Lead
      then
         return "";
      end if;
      declare
         Rest : constant String :=
           Line (Line'First + Lead'Length .. Line'Last);
         Stop : Natural := Rest'Last;
      begin
         for J in Rest'Range loop
            if Rest (J) in ' ' | '(' | ';' then
               Stop := J - 1;
               exit;
            end if;
         end loop;
         return Rest (Rest'First .. Stop);
      end;
   end Declared;

   procedure Check_Spec
     (Spec : String; Doc : String; Missing : out String; Last : out Natural;
      Count : out Natural)
   is
      Text  : constant String := Read (Spec);
      From  : Integer := Text'First;
      Found : Natural := 0;
   begin
      Last := 0;
      Count := 0;
      Missing := [others => ' '];
      while From <= Text'Last loop
         declare
            To   : constant Integer := Line_End (Text, From);
            Line : constant String := Text (From .. To);
            Name : constant String :=
              (if Declared (Line, "function") /= ""
               then Declared (Line, "function")
               else Declared (Line, "procedure"));
         begin
            if Name /= "" then
               Count := Count + 1;
               if not Complete (Section (Doc, Name)) then
                  Found := Name'Length + 1;
                  Missing (Missing'First + Last .. Missing'First + Last + Found - 1) :=
                    " " & Name;
                  Last := Last + Found;
               end if;
            end if;
            From := To + 2;
         end;
      end loop;
   end Check_Spec;

   function Value_Of (Manifest, Key : String) return String is
      Head  : constant String := LF & Key & " = ";
      Start : constant Natural := Ada.Strings.Fixed.Index (Manifest, Head);
   begin
      if Start = 0 then
         return "";
      end if;
      declare
         From : constant Integer := Start + Head'Length;
      begin
         return Manifest (From .. Line_End (Manifest, From));
      end;
   end Value_Of;

end Docs_Check;
