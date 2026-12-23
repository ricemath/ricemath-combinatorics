generic
   type Real is digits <>;
package Ricemath_Combinatorics.Generic_Core with
    SPARK_Mode => Off  --  float arithmetic is not proved
is

   --  A constant that Rust builds from an f64 is built as Real (C64).
   Max_Len_Real : constant Real := Real (Max_Len);

end Ricemath_Combinatorics.Generic_Core;
