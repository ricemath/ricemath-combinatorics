--  Set partitions in lexicographic order and integer partitions in
--  descending order. It follows src/partition.rs. Arrays start at index 0.

package Ricemath_Combinatorics.Partition
  with SPARK_Mode => Off  --  loops over unconstrained arrays are not proved
is

   Limit : constant := 25;
   --  The longest restricted growth string.

   --  The result of Next_Integer_Partition: Has_Next is False for all ones
   --  or an empty prefix (Rust None). Length is the new active length.
   type Step_Result (Ok : Boolean := True) is record
      case Ok is
         when True =>
            Has_Next : Boolean := False;
            Length   : Natural := 0;

         when False =>
            Failure : Error;
      end case;
   end record;

   --  Place of the restricted growth string Growth among the strings of the
   --  same length, from 0, in lexicographic order. The first item is 0 and
   --  each later item is at most one above the previous maximum. The count
   --  table is C (r, b) = b C (r - 1, b) + C (r - 1, b + 1). The empty
   --  string has rank 0. Errors: Invalid_Input "growth" for an invalid
   --  string or a length above 25.
   function Set_Partition_Rank (Growth : Index_Array) return U128_Result;

   --  Writes the restricted growth string of length Out_Buf'Length with
   --  the rank Rank. Errors: Invalid_Input "out" when Out_Buf is longer than
   --  25; Invalid_Input "rank" when Rank is not below the number of set
   --  partitions. An error leaves Out_Buf unchanged.
   function Set_Partition_Unrank
     (Rank : U128; Out_Buf : in out Index_Array) return Unit_Result;

   --  Changes Growth to the next string in lexicographic order. Has_Next is
   --  False at the last string (Growth is then all zeros), for the empty
   --  string, and for an invalid string or a length above 25 (Growth is
   --  then unchanged). No errors.
   procedure Next_Set_Partition
     (Growth : in out Index_Array; Has_Next : out Boolean);

   --  Writes the next integer partition in descending lexicographic order.
   --  The active prefix Parts (0 .. Len - 1) holds positive, nonincreasing
   --  parts. The result gives the new active length, or Has_Next False for
   --  all ones or an empty prefix (Parts is then unchanged). Items after the
   --  new prefix are unchanged. Errors: Length "parts" when Len is above
   --  Parts'Length or the successor needs more space; Invalid_Input "parts"
   --  for a zero part or an increase. An error leaves Parts unchanged.
   function Next_Integer_Partition
     (Parts : in out Index_Array; Len : Natural) return Step_Result;

end Ricemath_Combinatorics.Partition;
