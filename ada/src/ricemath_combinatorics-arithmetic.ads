--  Arithmetic on permutations of 0 .. P'Length - 1, with caller-owned output
--  buffers. It follows src/arithmetic.rs. Arrays start at index 0.

package Ricemath_Combinatorics.Arithmetic
  with SPARK_Mode => Off  --  loops over unconstrained arrays are not proved
is

   --  Inverse: Out_Buf (P (I)) = I. Units: indexes. Errors: Invalid_Input
   --  "p" if P is not a permutation; Length "out" if Out_Buf is too short.
   --  Items after P'Length in Out_Buf and Out_Buf on error stay unchanged.
   function Inverse
     (P : Index_Array; Out_Buf : in out Index_Array) return Unit_Result;

   --  Product: Out_Buf (I) = P (Q (I)). Errors: Invalid_Input "p" or "q";
   --  Length "q" if Q'Length /= P'Length; Length "out" if Out_Buf is short.
   function Compose
     (P, Q : Index_Array; Out_Buf : in out Index_Array) return Unit_Result;

   --  Count of pairs I < J with P (I) > P (J). Errors: Invalid_Input "p";
   --  Overflow "inversions" if the count does not fit in U64.
   function Inversions (P : Index_Array) return U64_Result;

   --  True when the number of inversions is even: (n - cycles) mod 2 = 0.
   --  Errors: Invalid_Input "p".
   function Is_Even (P : Index_Array) return Boolean_Result;

   --  Writes the cycle lengths of P, largest first, and gives their count.
   --  Errors: Invalid_Input "p"; Length "out" if Out_Buf has fewer items than
   --  the number of cycles.
   function Cycle_Type
     (P : Index_Array; Out_Buf : in out Index_Array) return Natural_Result;

   --  Least common multiple of the cycle lengths of P. Errors:
   --  Invalid_Input "p"; Overflow "order" if the value does not fit in U128.
   function Order (P : Index_Array) return U128_Result;

end Ricemath_Combinatorics.Arithmetic;
