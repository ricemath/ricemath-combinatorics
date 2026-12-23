--  Rotation minima, necklace successors and exact orbit counts. It follows
--  src/necklace.rs. Arrays start at index 0.

package Ricemath_Combinatorics.Necklace
  with SPARK_Mode => Off  --  loops over unconstrained arrays are not proved
is

   --  Index of the least rotation of Items (the first one on a tie), in
   --  linear time. The Rust function is generic over Ord; this one takes
   --  Natural items. No errors. The empty input gives 0.
   function Least_Rotation (Items : Index_Array) return Natural;

   --  Changes Items to the next necklace (lexicographic least rotations)
   --  over the symbols 0 .. K - 1. Result holds True, or False when Items
   --  wraps to all zero. Errors: Invalid_Input "k" when K = 0; Invalid_Input
   --  "items" when a symbol is not below K or Items is not a least rotation.
   procedure Next_Necklace
     (K : Natural; Items : in out Index_Array; Result : out Boolean_Result);

   --  Number of necklaces of N beads with K colours: the sum over the
   --  divisors D of N of phi (D) * K ** (N / D), divided by N (Burnside).
   --  Errors: Invalid_Input "k" when K = 0; Overflow "necklace_count" when
   --  N >= 256 or the value does not fit in U128.
   function Necklace_Count (N, K : Natural) return U128_Result;

   --  Number of bracelets (turning over is allowed): the Burnside sum with
   --  the reflections, divided by 2 N. Errors as Necklace_Count, with the
   --  name "bracelet_count" for the overflow.
   function Bracelet_Count (N, K : Natural) return U128_Result;

end Ricemath_Combinatorics.Necklace;
