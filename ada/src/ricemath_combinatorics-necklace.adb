package body Ricemath_Combinatorics.Necklace
  with SPARK_Mode => Off  --  loops over unconstrained arrays are not proved
is

   function Rotated (Index, Offset, Len : Natural) return Natural
   is (if Offset >= Len - Index
       then Offset - (Len - Index)
       else Index + Offset);

   function Least_Rotation (Items : Index_Array) return Natural is
      N      : constant Natural := Items'Length;
      I      : Natural := 0;
      J      : Natural := 1;
      Offset : Natural := 0;
   begin
      while I < N and then J < N and then Offset < N loop
         declare
            A : constant Natural :=
              Items (Items'First + Rotated (I, Offset, N));
            B : constant Natural :=
              Items (Items'First + Rotated (J, Offset, N));
         begin
            if A = B then
               Offset := Offset + 1;
            elsif A > B then
               I := I + Offset + 1;
               if I <= J then
                  I := J + 1;
               end if;
               Offset := 0;
            else
               J := J + Offset + 1;
               if J <= I then
                  J := I + 1;
               end if;
               Offset := 0;
            end if;
         end;
      end loop;
      return Natural'Min (I, J);
   end Least_Rotation;

   function Alphabet_Error return Error
   is (Invalid_Error ("k", "must be positive"));

   procedure Next_Necklace
     (K : Natural; Items : in out Index_Array; Result : out Boolean_Result)
   is
      First : constant Natural := Items'First;
      Last  : Integer;
      Bad   : Boolean := Least_Rotation (Items) /= 0;
   begin
      if K = 0 then
         Result := (Ok => False, Failure => Alphabet_Error);
         return;
      end if;
      for X of Items loop
         if X >= K then
            Bad := True;
         end if;
      end loop;
      if Bad then
         Result :=
           (Ok      => False,
            Failure =>
              Invalid_Error
                ("items", "must be a least rotation with symbols below k"));
         return;
      end if;
      loop
         Last := -1;
         for I in reverse 0 .. Items'Length - 1 loop
            if Items (First + I) < K - 1 then
               Last := I;
               exit;
            end if;
         end loop;
         if Last < 0 then
            Items := [others => 0];
            Result := (Ok => True, Value => False);
            return;
         end if;
         Items (First + Last) := Items (First + Last) + 1;
         for J in Last + 1 .. Items'Length - 1 loop
            Items (First + J) := Items (First + J mod (Last + 1));
         end loop;
         if Items'Length mod (Last + 1) = 0 then
            Result := (Ok => True, Value => True);
            return;
         end if;
      end loop;
   end Next_Necklace;

   function Totient (Value : Natural) return Natural;

   function Totient (Value : Natural) return Natural is
      N      : Natural := Value;
      Result : Natural := Value;
      P      : Natural := 2;
   begin
      while P <= N / P loop
         if N mod P = 0 then
            Result := Result - Result / P;
            while N mod P = 0 loop
               N := N / P;
            end loop;
         end if;
         P := P + 1;
      end loop;
      if N > 1 then
         Result := Result - Result / N;
      end if;
      return Result;
   end Totient;

   --  Each positive Burnside term is a quotient and a remainder, so a
   --  numerator larger than U128 is allowed when the count still fits.
   type Sum is record
      Whole     : U128 := 0;
      Remainder : U128 := 0;
      Divisor   : U128 := 1;
   end record;

   --  Add K ** Exponent * Weight / Divisor. Ok is False on overflow.
   procedure Term
     (S : in out Sum; K, Exponent, Weight : Natural; Ok : out Boolean);

   procedure Term
     (S : in out Sum; K, Exponent, Weight : Natural; Ok : out Boolean)
   is
      Q       : U128 := 1 / S.Divisor;
      R       : U128 := 1 mod S.Divisor;
      Factor  : U128;
      Product : U128;
      Extra   : U128;
      Rest    : U128;
   begin
      Ok := False;
      for Step in 0 .. Exponent loop
         Factor := U128 (if Step < Exponent then K else Weight);
         Product := R * Factor;
         if Factor /= 0 and then Q > U128'Last / Factor then
            return;
         end if;
         Q := Q * Factor;
         Extra := Product / S.Divisor;
         if Q > U128'Last - Extra then
            return;
         end if;
         Q := Q + Extra;
         R := Product mod S.Divisor;
      end loop;
      Rest := S.Remainder + R;
      Extra := Rest / S.Divisor;
      if S.Whole > U128'Last - Q or else S.Whole + Q > U128'Last - Extra then
         return;
      end if;
      S.Whole := S.Whole + Q + Extra;
      S.Remainder := Rest mod S.Divisor;
      Ok := True;
   end Term;

   function Count
     (N, K : Natural; Reflection : Boolean; Name : String) return U128_Result;

   function Count
     (N, K : Natural; Reflection : Boolean; Name : String) return U128_Result
   is
      S  : Sum;
      Ok : Boolean := True;
   begin
      if K = 0 then
         return (Ok => False, Failure => Alphabet_Error);
      elsif N = 0 or else K = 1 then
         return (Ok => True, Value => 1);
      elsif N >= 256 then
         return (Ok => False, Failure => Overflow_Error (Name));
      end if;
      S.Divisor := U128 (N) * (if Reflection then 2 else 1);
      for D in 1 .. N loop
         if N mod D = 0 and then Ok then
            Term (S, K, N / D, Totient (D), Ok);
         end if;
      end loop;
      if Reflection and then Ok then
         if N mod 2 = 1 then
            Term (S, K, N / 2 + 1, N, Ok);
         else
            Term (S, K, N / 2 + 1, N / 2, Ok);
            if Ok then
               Term (S, K, N / 2, N / 2, Ok);
            end if;
         end if;
      end if;
      if not Ok then
         return (Ok => False, Failure => Overflow_Error (Name));
      end if;
      return (Ok => True, Value => S.Whole);
   end Count;

   function Necklace_Count (N, K : Natural) return U128_Result
   is (Count (N, K, False, "necklace_count"));

   function Bracelet_Count (N, K : Natural) return U128_Result
   is (Count (N, K, True, "bracelet_count"));

end Ricemath_Combinatorics.Necklace;
