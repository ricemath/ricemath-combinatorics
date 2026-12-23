--  Permutations of 0 .. N - 1: lexicographic rank, the permutation of a
--  rank, and the next one. It follows src/permutation.rs. Arrays start at
--  index 0.

package Ricemath_Combinatorics.Permutation
  with SPARK_Mode => Off  --  loops over unconstrained arrays are not proved
is

   --  Place of Items in the lexicographic order of all permutations of
   --  0 .. N - 1, from 0: a mixed-radix count (the Lehmer code). Errors:
   --  Invalid_Input "permutation" when Items is not a permutation of 0 .. N
   --  - 1 or N is above Max_Len.
   function Rank (Items : Index_Array) return U128_Result;

   --  Writes the permutation of 0 .. Out_Buf'Length - 1 with the rank Rank.
   --  The method divides by factorials. Errors: Invalid_Input "out" when
   --  Out_Buf is longer than Max_Len; Invalid_Input "rank" when Rank is not
   --  below N!. An error leaves Out_Buf unchanged.
   function Unrank
     (Rank : U128; Out_Buf : in out Index_Array) return Unit_Result;

   --  Changes Items to the next arrangement in lexicographic order. Has_Next
   --  is False, and Items is sorted, when it was the last one. Equal items
   --  are permitted: each different arrangement comes one time. The Rust
   --  function is generic over Ord; this one takes Natural items. No
   --  errors.
   procedure Next_Permutation
     (Items : in out Index_Array; Has_Next : out Boolean);

end Ricemath_Combinatorics.Permutation;
