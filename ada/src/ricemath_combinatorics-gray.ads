--  The binary reflected Gray code. It follows src/gray.rs.

package Ricemath_Combinatorics.Gray
  with SPARK_Mode => Off  --  keeps the unit with its siblings
is

   --  Gray code of Value: Value xor (Value >> 1). Two neighbours differ in
   --  one bit. No errors.
   function Gray_Encode (Value : U64) return U64;

   --  The number whose Gray code is Code: the inverse of Gray_Encode.
   --  No errors.
   function Gray_Decode (Code : U64) return U64;

end Ricemath_Combinatorics.Gray;
