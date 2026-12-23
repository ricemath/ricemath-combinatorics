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


   type U64 is mod 2**64;
   type U128 is mod 2**128;

   --  A buffer of indexes. Callers pass arrays that start at 0.
   type Index_Array is array (Natural range <>) of Natural;

   --  A result is a value: Ok, or the Error in Failure.
   type Unit_Result (Ok : Boolean := True) is record
      case Ok is
         when True =>
            null;

         when False =>
            Failure : Error;
      end case;
   end record;

   type Boolean_Result (Ok : Boolean := True) is record
      case Ok is
         when True =>
            Value : Boolean := False;

         when False =>
            Failure : Error;
      end case;
   end record;

   type Natural_Result (Ok : Boolean := True) is record
      case Ok is
         when True =>
            Value : Natural := 0;

         when False =>
            Failure : Error;
      end case;
   end record;

   type U64_Result (Ok : Boolean := True) is record
      case Ok is
         when True =>
            Value : U64 := 0;

         when False =>
            Failure : Error;
      end case;
   end record;

   type U128_Result (Ok : Boolean := True) is record
      case Ok is
         when True =>
            Value : U128 := 0;

         when False =>
            Failure : Error;
      end case;
   end record;

   --  Constructors of the three errors that carry text.
   function Invalid_Error (Name, Reason : String) return Error
   with Pre => Name'Length <= Max_Text and Reason'Length <= Max_Text;

   function Length_Error (Name : String; Expected, Found : Natural)
      return Error
   with Pre => Name'Length <= Max_Text;

   function Overflow_Error (Name : String) return Error
   with Pre => Name'Length <= Max_Text;

   --  The Rust Display text of an error.
   function Message (E : Error) return String;

end Ricemath_Combinatorics;
