--  Subsets of 0 .. N - 1 with K items, in lexicographic order. It follows
--  src/combination.rs. Arrays start at index 0.
package Ricemath_Combinatorics.Combination
  with SPARK_Mode => Off  --  loops over unconstrained arrays are not proved
is

   --  Place of the subset Items in the lexicographic order of all subsets of
   --  the same size, from 0: C (n, k) - 1 - sum of C (n - 1 - c, k - i).
   --  Errors: Invalid_Input "items" when the items do not rise strictly or
   --  one is not below N; Overflow "combination" when a binomial number does
   --  not fit in U128.
   function Combination_Rank (N : Natural; Items : Index_Array)
      return U128_Result;

   --  Writes the subset of 0 .. N - 1 with Out_Buf'Length items and the
   --  rank Rank. Errors: Invalid_Input "out" when Out_Buf is longer than N;
   --  Invalid_Input "rank" when Rank is not below C (n, k); Overflow
   --  "combination" when a binomial number does not fit in U128.
   function Combination_Unrank
     (N : Natural; Rank : U128; Out_Buf : in out Index_Array)
      return Unit_Result;

   --  Changes Items to the next subset in lexicographic order. Has_Next is
   --  False when there is no next subset (Items then holds 0, 1, ...) and
   --  when Items is not a valid subset (Items is then unchanged). No errors.
   procedure Next_Combination
     (N : Natural; Items : in out Index_Array; Has_Next : out Boolean);

end Ricemath_Combinatorics.Combination;
