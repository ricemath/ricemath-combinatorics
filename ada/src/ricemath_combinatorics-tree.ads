--  Pruefer codes of labelled trees with caller-owned buffers. It follows
--  src/tree.rs. Arrays start at index 0. Edges are a flat array of pairs.

package Ricemath_Combinatorics.Tree
  with SPARK_Mode => Off  --  loops over unconstrained arrays are not proved
is

   --  Encodes a tree on 0 .. N - 1 by removing its smallest leaf at each
   --  step. Edges holds exactly N - 1 pairs. N must be at least 2, Work
   --  needs N slots and Out_Buf needs N - 2 slots. Slots after the first
   --  N - 2 of Out_Buf, and after the first N of Work, are unchanged. Work
   --  is scratch space, also on errors.
   --  Errors: Invalid_Input "n" when N < 2 or the edge length does not fit;
   --  Invalid_Input "edges" for an endpoint outside 0 .. N - 1, a loop, a
   --  cycle or a repeated edge; Length "edges" for a wrong edge count;
   --  Length "work" or "out" for a short buffer. Errors leave Out_Buf
   --  unchanged.
   function Prufer_Encode
     (N       : Natural;
      Edges   : Index_Array;
      Work    : in out Index_Array;
      Out_Buf : in out Index_Array) return Unit_Result;

   --  Decodes a Pruefer code to flat edge pairs on 0 .. Code'Length + 1,
   --  removing the smallest available leaf at each step. The empty code
   --  gives (0, 1). Work needs Code'Length + 2 slots and Out_Buf needs
   --  2 * (Code'Length + 1) slots. Slots after those are unchanged. Work is
   --  scratch space. Errors: Invalid_Input "code" for an entry outside
   --  0 .. Code'Length + 1 or sizes that do not fit; Length "work" or "out"
   --  for a short buffer. Errors leave Out_Buf unchanged.
   function Prufer_Decode
     (Code    : Index_Array;
      Work    : in out Index_Array;
      Out_Buf : in out Index_Array) return Unit_Result;

end Ricemath_Combinatorics.Tree;
