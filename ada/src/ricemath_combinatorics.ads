package Ricemath_Combinatorics
  with SPARK_Mode, Pure
is

   Version : constant String := "0.0.0";

   Max_Len : constant Natural := 34;
   --  The longest permutation: the same as MAX_LEN in src/permutation.rs.

   Max_Text : constant := 64;

   type Text is record
      Length : Natural range 0 .. Max_Text := 0;
      Data   : String (1 .. Max_Text) := [others => ' '];
   end record;

   function To_Text (S : String) return Text
   with Pre => S'Length <= Max_Text;

   function Image (T : Text) return String;

   type Error_Kind is (Invalid_Input, Length, Overflow, Write);

   --  An error is a value, not an exception: one variant per Rust Error.
   type Error (Kind : Error_Kind := Write) is record
      case Kind is
         when Invalid_Input =>
            Name   : Text;
            Reason : Text;

         when Length =>
            Arg_Name : Text;
            Expected : Natural := 0;
            Found    : Natural := 0;

         when Overflow =>
            Function_Name : Text;

         when Write =>
            null;
      end case;
   end record;

   --  The Rust Display text of an error.
   function Message (E : Error) return String;

end Ricemath_Combinatorics;
