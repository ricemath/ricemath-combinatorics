package body Ricemath_Combinatorics.Permutation
  with SPARK_Mode => Off  --  loops over unconstrained arrays are not proved
is

   Rule : constant String :=
     "must hold each of 0..n one time, with n at most 34";

   function Bit (Used : U64; Value : Natural) return Boolean
   is ((Used / 2 ** Value) mod 2 = 1);

   function Rank (Items : Index_Array) return U128_Result is
      N      : constant Natural := Items'Length;
      Used   : U64 := 0;
      Result : U128 := 0;
      Below  : Natural;
   begin
      if N > Max_Len then
         return (Ok => False, Failure => Invalid_Error ("permutation", Rule));
      end if;
      for I in 0 .. N - 1 loop
         declare
            Value : constant Natural := Items (Items'First + I);
         begin
            if Value >= N or else Bit (Used, Value) then
               return
                 (Ok => False, Failure => Invalid_Error ("permutation", Rule));
            end if;
            Below := 0;
            for V in 0 .. Value - 1 loop
               if not Bit (Used, V) then
                  Below := Below + 1;
               end if;
            end loop;
            Result := Result * U128 (N - I) + U128 (Below);
            Used := Used or 2 ** Value;
         end;
      end loop;
      return (Ok => True, Value => Result);
   end Rank;

   function Unrank
     (Rank : U128; Out_Buf : in out Index_Array) return Unit_Result
   is
      N     : constant Natural := Out_Buf'Length;
      Block : U128 := 1;
      Used  : U64 := 0;
      Rest  : U128 := Rank;
      Skip  : U128;
      Slot  : Natural;
   begin
      if N > Max_Len then
         return
           (Ok      => False,
            Failure => Invalid_Error ("out", "must have at most 34 items"));
      end if;
      for K in 1 .. N loop
         Block := Block * U128 (K);
      end loop;
      if Rank >= Block then
         return
           (Ok      => False,
            Failure =>
              Invalid_Error
                ("rank", "must be less than the number of permutations"));
      end if;
      for I in 0 .. N - 1 loop
         Block := Block / U128 (N - I);
         Skip := Rest / Block;
         Rest := Rest mod Block;
         Slot := 0;
         for Value in 0 .. N - 1 loop
            if not Bit (Used, Value) then
               Slot := Value;
               exit when Skip = 0;
               Skip := Skip - 1;
            end if;
         end loop;
         Out_Buf (Out_Buf'First + I) := Slot;
         Used := Used or 2 ** Slot;
      end loop;
      return (Ok => True);
   end Unrank;

   procedure Next_Permutation
     (Items : in out Index_Array; Has_Next : out Boolean)
   is
      F     : constant Integer := Items'First;
      N     : constant Natural := Items'Length;
      Rise  : Integer := -1;
      Right : Integer;
      Swap  : Natural;
      Lo    : Integer;
      Hi    : Integer;
   begin
      for I in 0 .. N - 2 loop
         if Items (F + I) < Items (F + I + 1) then
            Rise := I;
         end if;
      end loop;
      Has_Next := Rise >= 0;
      if Has_Next then
         Right := N - 1;
         while Items (F + Right) <= Items (F + Rise) loop
            Right := Right - 1;
         end loop;
         Swap := Items (F + Rise);
         Items (F + Rise) := Items (F + Right);
         Items (F + Right) := Swap;
         Lo := Rise + 1;
      else
         Lo := 0;
      end if;
      Hi := N - 1;
      while Lo < Hi loop
         Swap := Items (F + Lo);
         Items (F + Lo) := Items (F + Hi);
         Items (F + Hi) := Swap;
         Lo := Lo + 1;
         Hi := Hi - 1;
      end loop;
   end Next_Permutation;

end Ricemath_Combinatorics.Permutation;
