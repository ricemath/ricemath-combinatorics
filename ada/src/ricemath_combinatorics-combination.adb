package body Ricemath_Combinatorics.Combination
  with SPARK_Mode => Off  --  loops over unconstrained arrays are not proved
is

   Rule : constant String := "must rise strictly, with each item less than n";

   --  C (N, K) by exact division. Ok is False when a step does not fit.
   procedure Binomial (N, K : Natural; Value : out U128; Ok : out Boolean);

   procedure Binomial (N, K : Natural; Value : out U128; Ok : out Boolean) is
      Small : Natural;
      Base  : U128;
      Step  : U128;
   begin
      Value := 0;
      Ok := True;
      if K > N then
         return;
      end if;
      Small := Natural'Min (K, N - K);
      Base := U128 (N - Small);
      Value := 1;
      for I in 1 .. Small loop
         Step := Base + U128 (I);
         if Value > U128'Last / Step then
            Ok := False;
            return;
         end if;
         Value := Value * Step / U128 (I);
      end loop;
   end Binomial;

   function Check (N : Natural; Items : Index_Array) return Boolean;

   function Check (N : Natural; Items : Index_Array) return Boolean is
   begin
      for I in 0 .. Items'Length - 1 loop
         if Items (Items'First + I) >= N then
            return False;
         end if;
      end loop;
      for I in 1 .. Items'Length - 1 loop
         if Items (Items'First + I - 1) >= Items (Items'First + I) then
            return False;
         end if;
      end loop;
      return True;
   end Check;

   function Overflow return Error
   is (Overflow_Error ("combination"));

   function Combination_Rank
     (N : Natural; Items : Index_Array) return U128_Result
   is
      K     : constant Natural := Items'Length;
      Total : U128;
      After : U128 := 0;
      Part  : U128;
      Ok    : Boolean;
   begin
      if not Check (N, Items) then
         return (Ok => False, Failure => Invalid_Error ("items", Rule));
      end if;
      Binomial (N, K, Total, Ok);
      if not Ok then
         return (Ok => False, Failure => Overflow);
      end if;
      for I in 0 .. K - 1 loop
         Binomial (N - 1 - Items (Items'First + I), K - I, Part, Ok);
         if not Ok then
            return (Ok => False, Failure => Overflow);
         end if;
         After := After + Part;
      end loop;
      return (Ok => True, Value => Total - 1 - After);
   end Combination_Rank;

   function Combination_Unrank
     (N : Natural; Rank : U128; Out_Buf : in out Index_Array)
      return Unit_Result
   is
      K     : constant Natural := Out_Buf'Length;
      Total : U128;
      Block : U128;
      Rest  : U128 := Rank;
      Value : Natural := 0;
      Ok    : Boolean;
   begin
      if K > N then
         return
           (Ok      => False,
            Failure =>
              Invalid_Error ("out", "must not have more items than n"));
      end if;
      Binomial (N, K, Total, Ok);
      if not Ok then
         return (Ok => False, Failure => Overflow);
      elsif Rank >= Total then
         return
           (Ok      => False,
            Failure =>
              Invalid_Error
                ("rank", "must be less than the number of subsets"));
      end if;
      for I in 0 .. K - 1 loop
         loop
            Binomial (N - 1 - Value, K - 1 - I, Block, Ok);
            if not Ok then
               return (Ok => False, Failure => Overflow);
            end if;
            exit when Rest < Block;
            Rest := Rest - Block;
            Value := Value + 1;
         end loop;
         Out_Buf (Out_Buf'First + I) := Value;
         Value := Value + 1;
      end loop;
      return (Ok => True);
   end Combination_Unrank;

   procedure Next_Combination
     (N : Natural; Items : in out Index_Array; Has_Next : out Boolean)
   is
      K    : constant Natural := Items'Length;
      Step : Integer := -1;
   begin
      Has_Next := False;
      if not Check (N, Items) then
         return;
      end if;
      for I in reverse 0 .. K - 1 loop
         if Items (Items'First + I) < N - K + I then
            Step := I;
            exit;
         end if;
      end loop;
      if Step < 0 then
         for J in 0 .. K - 1 loop
            Items (Items'First + J) := J;
         end loop;
         return;
      end if;
      declare
         Start : constant Natural := Items (Items'First + Step) + 1;
      begin
         for J in Step .. K - 1 loop
            Items (Items'First + J) := Start + (J - Step);
         end loop;
      end;
      Has_Next := True;
   end Next_Combination;

end Ricemath_Combinatorics.Combination;
