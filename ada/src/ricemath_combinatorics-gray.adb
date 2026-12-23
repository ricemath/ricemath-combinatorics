with Interfaces;

package body Ricemath_Combinatorics.Gray
  with SPARK_Mode => Off  --  keeps the unit with its siblings
is

   use type Interfaces.Unsigned_64;

   function To_Raw (V : U64) return Interfaces.Unsigned_64
   is (Interfaces.Unsigned_64 (V));

   function Gray_Encode (Value : U64) return U64
   is (U64
         (To_Raw (Value) xor Interfaces.Shift_Right (To_Raw (Value), 1)));

   function Gray_Decode (Code : U64) return U64 is
      Value : Interfaces.Unsigned_64 := To_Raw (Code);
      Shift : Natural := 1;
   begin
      while Shift < 64 loop
         Value := Value xor Interfaces.Shift_Right (Value, Shift);
         Shift := Shift * 2;
      end loop;
      return U64 (Value);
   end Gray_Decode;

end Ricemath_Combinatorics.Gray;
