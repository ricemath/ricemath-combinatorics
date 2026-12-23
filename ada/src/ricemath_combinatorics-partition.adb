package body Ricemath_Combinatorics.Partition
  with SPARK_Mode => Off  --  loops over unconstrained arrays are not proved
is

   Width : constant := Limit + 1;

   type Counts is array (0 .. Limit, 0 .. Limit) of U128;

   function Valid_Growth (Growth : Index_Array) return Boolean;

   --  The table C (r, b): the ways to finish a string with r items left
   --  and b blocks in use. Only entries with r + b <= N are needed.
   function Make_Counts (N : Natural) return Counts;

   function Completions
     (Table : Counts; Remaining, Blocks : Natural) return U128;

   function Valid_Growth (Growth : Index_Array) return Boolean is
      Blocks : Natural := 0;
   begin
      if Growth'Length > Limit then
         return False;
      end if;
      for Value of Growth loop
         if Value > Blocks then
            return False;
         end if;
         Blocks := Natural'Max (Blocks, Value + 1);
      end loop;
      return True;
   end Valid_Growth;

   function Make_Counts (N : Natural) return Counts is
      Table : Counts := [others => [others => 0]];
   begin
      for Blocks in 0 .. Width - 1 loop
         Table (0, Blocks) := 1;
      end loop;
      for Remaining in 1 .. N loop
         for Blocks in 0 .. N - Remaining loop
            Table (Remaining, Blocks) :=
              U128 (Blocks)
              * Table (Remaining - 1, Blocks)
              + Table (Remaining - 1, Blocks + 1);
         end loop;
      end loop;
      return Table;
   end Make_Counts;

   function Completions
     (Table : Counts; Remaining, Blocks : Natural) return U128 is
   begin
      if Remaining > Limit or else Blocks > Limit then
         return 0;
      end if;
      return Table (Remaining, Blocks);
   end Completions;

   function Set_Partition_Rank (Growth : Index_Array) return U128_Result is
      N      : constant Natural := Growth'Length;
      Table  : Counts;
      Rank   : U128 := 0;
      Blocks : Natural := 0;
   begin
      if not Valid_Growth (Growth) then
         return
           (Ok      => False,
            Failure =>
              Invalid_Error
                ("growth",
                 "must be a restricted growth string with at most 25 items"));
      end if;
      Table := Make_Counts (N);
      for I in 0 .. N - 1 loop
         declare
            Value : constant Natural := Growth (Growth'First + I);
         begin
            Rank :=
              Rank + U128 (Value) * Completions (Table, N - I - 1, Blocks);
            Blocks := Natural'Max (Blocks, Value + 1);
         end;
      end loop;
      return (Ok => True, Value => Rank);
   end Set_Partition_Rank;

   function Set_Partition_Unrank
     (Rank : U128; Out_Buf : in out Index_Array) return Unit_Result
   is
      N      : constant Natural := Out_Buf'Length;
      Table  : Counts;
      Rest   : U128 := Rank;
      Blocks : Natural := 0;
   begin
      if N > Limit then
         return
           (Ok      => False,
            Failure => Invalid_Error ("out", "must have at most 25 items"));
      end if;
      Table := Make_Counts (N);
      if Rank >= Completions (Table, N, 0) then
         return
           (Ok      => False,
            Failure =>
              Invalid_Error
                ("rank",
                 "must be less than the number of set partitions "
                 & "for out.len()"));
      end if;
      for I in 0 .. N - 1 loop
         declare
            Block : constant U128 := Completions (Table, N - I - 1, Blocks);
            Value : Natural := 0;
         begin
            while Value < Blocks and then Rest >= Block loop
               Rest := Rest - Block;
               Value := Value + 1;
            end loop;
            Out_Buf (Out_Buf'First + I) := Value;
            Blocks := Natural'Max (Blocks, Value + 1);
         end;
      end loop;
      return (Ok => True);
   end Set_Partition_Unrank;

   procedure Next_Set_Partition
     (Growth : in out Index_Array; Has_Next : out Boolean)
   is
      F      : constant Integer := Growth'First;
      Blocks : Natural := 0;
      Step   : Integer := -1;
   begin
      Has_Next := False;
      if not Valid_Growth (Growth) then
         return;
      end if;
      for I in 0 .. Growth'Length - 1 loop
         if Growth (F + I) < Blocks then
            Step := I;
         end if;
         Blocks := Natural'Max (Blocks, Growth (F + I) + 1);
      end loop;
      if Step < 0 then
         Growth := [others => 0];
         return;
      end if;
      Growth (F + Step) := Growth (F + Step) + 1;
      for I in Step + 1 .. Growth'Length - 1 loop
         Growth (F + I) := 0;
      end loop;
      Has_Next := True;
   end Next_Set_Partition;

   --  True when the active parts are positive and nonincreasing.
   function Valid_Parts (Parts : Index_Array; Len : Natural) return Boolean;

   function Valid_Parts (Parts : Index_Array; Len : Natural) return Boolean is
      F : constant Integer := Parts'First;
   begin
      for I in 0 .. Len - 1 loop
         if Parts (F + I) = 0
           or else (I > 0 and then Parts (F + I - 1) < Parts (F + I))
         then
            return False;
         end if;
      end loop;
      return True;
   end Valid_Parts;

   function Next_Integer_Partition
     (Parts : in out Index_Array; Len : Natural) return Step_Result
   is
      F      : constant Integer := Parts'First;
      Pivot  : Integer := -1;
      Value  : Natural;
      Rest   : Natural;
      Full   : Natural;
      Tail   : Natural;
      Needed : Long_Long_Integer;
   begin
      if Len > Parts'Length then
         return
           (Ok => False, Failure => Length_Error ("parts", Len, Parts'Length));
      end if;
      if not Valid_Parts (Parts, Len) then
         return
           (Ok      => False,
            Failure =>
              Invalid_Error
                ("parts", "active parts must be positive and nonincreasing"));
      end if;
      for I in 0 .. Len - 1 loop
         if Parts (F + I) > 1 then
            Pivot := I;
         end if;
      end loop;
      if Pivot < 0 then
         return (Ok => True, Has_Next => False, Length => 0);
      end if;
      --  There are Len - Pivot - 1 trailing ones. Add the unit removed from
      --  the pivot.
      Value := Parts (F + Pivot) - 1;
      Rest := Len - Pivot;
      Full := Rest / Value;
      Tail := Rest mod Value;
      Needed :=
        Long_Long_Integer (Pivot + 1)
        + Long_Long_Integer (Full)
        + (if Tail /= 0 then 1 else 0);
      if Needed > Long_Long_Integer (Parts'Length) then
         return
           (Ok      => False,
            Failure =>
              Length_Error
                ("parts",
                 Natural
                   (Long_Long_Integer'Min
                      (Needed, Long_Long_Integer (Natural'Last))),
                 Parts'Length));
      end if;
      for I in Pivot .. Natural (Needed) - 1 loop
         Parts (F + I) :=
           (if I + 1 = Natural (Needed) and then Tail /= 0
            then Tail
            else Value);
      end loop;
      return (Ok => True, Has_Next => True, Length => Natural (Needed));
   end Next_Integer_Partition;

end Ricemath_Combinatorics.Partition;
