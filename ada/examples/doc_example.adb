with Ada.Strings;
with Ada.Strings.Fixed;
with Ricemath_Combinatorics;              use Ricemath_Combinatorics;
with Ricemath_Combinatorics.Arithmetic;
with Ricemath_Combinatorics.Gray;
with Ricemath_Combinatorics.Necklace;
with Ricemath_Combinatorics.Permutation;

package body Doc_Example is

   function Img (Value : Natural) return String
   is (Ada.Strings.Fixed.Trim (Natural'Image (Value), Ada.Strings.Left));

   function Img (Value : U128) return String
   is (Ada.Strings.Fixed.Trim (U128'Image (Value), Ada.Strings.Left));

   function Img (Value : U64) return String
   is (Ada.Strings.Fixed.Trim (U64'Image (Value), Ada.Strings.Left));

   function Img (Items : Index_Array) return String is
      Text : String (1 .. 2 * Items'Length) := [others => ' '];
   begin
      for I in Items'Range loop
         Text (2 * (I - Items'First) + 1) := Img (Items (I)) (1);
      end loop;
      return Ada.Strings.Fixed.Trim (Text, Ada.Strings.Both);
   end Img;

   procedure Run (Say : not null access procedure (Line : String)) is
      Perm     : constant Index_Array := [2, 0, 3, 1];
      Inv      : Index_Array (0 .. 3) := [others => 0];
      Walk     : Index_Array := [0, 1, 2];
      Has_Next : Boolean;
      Done     : Unit_Result;
      Ranked   : U128_Result;
      Counted  : U128_Result;
      Bad      : Index_Array (0 .. 1) := [others => 0];
   begin
      Done := Arithmetic.Inverse (Perm, Inv);
      if Done.Ok then
         Say ("inverse: " & Img (Inv));
      end if;
      Say ("gray_encode(5): " & Img (Gray.Gray_Encode (5)));
      Counted := Necklace.Necklace_Count (4, 2);
      if Counted.Ok then
         Say ("necklace_count(4, 2): " & Img (Counted.Value));
      end if;
      Ranked := Permutation.Rank ([1, 0, 2]);
      if Ranked.Ok then
         Say ("rank([1, 0, 2]): " & Img (Ranked.Value));
      end if;
      Permutation.Next_Permutation (Walk, Has_Next);
      Say ("next_permutation: " & Img (Walk) & " " & Boolean'Image (Has_Next));
      Done := Arithmetic.Inverse ([0, 0], Bad);
      if not Done.Ok then
         Say ("error: " & Message (Done.Failure));
      end if;
   end Run;

end Doc_Example;
