with Ada.Containers; use type Ada.Containers.Count_Type;
with Ada.Direct_IO;
with Ada.Directories;

package body Fixture_Reader is

   function Split
     (Text : String; Sep : Character) return String_Vectors.Vector
   is
      Result : String_Vectors.Vector;
      First  : Positive := Text'First;
   begin
      for I in Text'Range loop
         if Text (I) = Sep then
            Result.Append (Text (First .. I - 1));
            First := I + 1;
         end if;
      end loop;
      Result.Append (Text (First .. Text'Last));
      return Result;
   end Split;

   function Img (N : Natural) return String is
      Full : constant String := Natural'Image (N);
   begin
      return Full (2 .. Full'Last);
   end Img;

   procedure Add_Line
     (T : in out Table; Line : String; Name : String; Number : Positive)
   is
      Parts : constant String_Vectors.Vector := Split (Line, ASCII.HT);
   begin
      if T.Columns.Is_Empty then
         T.Columns := Parts;
      elsif Parts.Length /= T.Columns.Length then
         raise Bad_Row
           with
             Name
             & ":"
             & Img (Number)
             & ": "
             & Img (Natural (Parts.Length))
             & " fields, expected "
             & Img (Natural (T.Columns.Length));
      else
         for P of Parts loop
            T.Fields.Append (P);
         end loop;
         T.Rows := T.Rows + 1;
      end if;
   end Add_Line;

   function Parse (Text : String; Name : String) return Table is
      Result : Table;
      First  : Positive := Text'First;
      Number : Positive := 1;

      procedure Take (Last : Natural) is
         Stop : Natural := Last;
      begin
         if Stop >= First and then Text (Stop) = ASCII.CR then
            Stop := Stop - 1;
         end if;
         if Stop < First or else Text (First) /= '#' then
            Add_Line (Result, Text (First .. Stop), Name, Number);
         end if;
      end Take;
   begin
      for I in Text'Range loop
         if Text (I) = ASCII.LF then
            Take (I - 1);
            First := I + 1;
            Number := Number + 1;
         end if;
      end loop;
      if First <= Text'Last then
         Take (Text'Last);
      end if;
      return Result;
   end Parse;

   function Read (Path : String) return Table is
      package Byte_IO is new Ada.Direct_IO (Character);
      File : Byte_IO.File_Type;
      Size : constant Natural := Natural (Ada.Directories.Size (Path));
      Text : String (1 .. Size);
   begin
      Byte_IO.Open (File, Byte_IO.In_File, Path);
      for I in Text'Range loop
         Byte_IO.Read (File, Text (I));
      end loop;
      Byte_IO.Close (File);
      return Parse (Text, Path);
   end Read;

   function Col (T : Table; Name : String) return Natural is
   begin
      for I in 1 .. Natural (T.Columns.Length) loop
         if T.Columns (I) = Name then
            return I;
         end if;
      end loop;
      return 0;
   end Col;

   function Field (T : Table; Row, Column : Positive) return String
   is (T.Fields ((Row - 1) * Natural (T.Columns.Length) + Column));

end Fixture_Reader;
