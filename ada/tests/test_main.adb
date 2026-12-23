--  The AUnit harness. The first argument is the path of Cargo.toml.
with Ada.Command_Line;
with Ada.Exceptions;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded;
with Ada.Text_IO;
with AUnit.Assertions;
with AUnit.Reporter.Text;
with AUnit.Run;
with AUnit.Simple_Test_Cases;
with AUnit.Test_Suites;
with Fixture_Reader;
with Replay;
with Ricemath_Combinatorics;
with Ricemath_Combinatorics.Arithmetic;
with Ricemath_Combinatorics.Combination;
with Ricemath_Combinatorics.Generic_Core;
with Ricemath_Combinatorics.Gray;
with Ricemath_Combinatorics.Necklace;

procedure Test_Main is
   use Ricemath_Combinatorics;
   use AUnit.Assertions;

   package Float_Core is new Ricemath_Combinatorics.Generic_Core (Float);
   package Long_Core is new Ricemath_Combinatorics.Generic_Core (Long_Float);

   function Cargo_Version return String is
      File : Ada.Text_IO.File_Type;
   begin
      Ada.Text_IO.Open
        (File, Ada.Text_IO.In_File, Ada.Command_Line.Argument (1));
      loop
         declare
            Line : constant String := Ada.Text_IO.Get_Line (File);
         begin
            if Line'Length > 11 and then Line (1 .. 11) = "version = """
            then
               Ada.Text_IO.Close (File);
               return Line (12 .. Line'Last - 1);
            end if;
         end;
      end loop;
   end Cargo_Version;

   function Same (A, B : Long_Float) return Boolean is (A = B);

   function Fixture_Path return String is
      Arg : constant String := Ada.Command_Line.Argument (1);
   begin
      --  Arg ends with "Cargo.toml" (10 characters).
      return Arg (Arg'First .. Arg'Last - 10) & "tests/fixtures/values.tsv";
   end Fixture_Path;

   --  The message of the Bad_Row that Parse raises for Text ("" if none).
   function Bad_Row_Message (Text : String) return String is
   begin
      declare
         T : constant Fixture_Reader.Table :=
           Fixture_Reader.Parse (Text, "x");
      begin
         return (if T.Rows = 0 then "" else "");
      end;
   exception
      when E : Fixture_Reader.Bad_Row =>
         return Ada.Exceptions.Exception_Message (E);
   end Bad_Row_Message;

   --  Helpers for the replay and the ports of the Rust tests of the
   --  arithmetic, combination, Gray and necklace modules. These functions
   --  use no float: the f64 and the f32 runs give the same exact integers.
   function Items_Of (S : String) return Index_Array is
      Parts : constant Fixture_Reader.String_Vectors.Vector :=
        Fixture_Reader.Split (S, ',');
      Count : Natural := 0;
   begin
      for Part of Parts loop
         if Part /= "" then
            Count := Count + 1;
         end if;
      end loop;
      declare
         Result : Index_Array (0 .. Count - 1);
         Slot   : Natural := 0;
      begin
         for Part of Parts loop
            if Part /= "" then
               Result (Slot) := Natural'Value (Part);
               Slot := Slot + 1;
            end if;
         end loop;
         return Result;
      end;
   end Items_Of;

   function Num (N : Natural) return String
   is (Ada.Strings.Fixed.Trim (Natural'Image (N), Ada.Strings.Both));

   function Image (A : Index_Array) return String is
      Result : Ada.Strings.Unbounded.Unbounded_String;
   begin
      for I in A'Range loop
         Ada.Strings.Unbounded.Append
           (Result, (if I = A'First then "" else ",") & Num (A (I)));
      end loop;
      return Ada.Strings.Unbounded.To_String (Result);
   end Image;

   function Arg (T : Fixture_Reader.Table; Row : Positive; Pos : Positive)
      return String
   is (Fixture_Reader.Split (Replay.Text (T, Row, "args"), ';') (Pos));

   function Is_Row
     (T : Fixture_Reader.Table; Row : Positive; Name : String) return Boolean
   is (Replay.Text (T, Row, "function") = Name);

   function Value_Of (T : Fixture_Reader.Table; Row : Positive) return String
   is (Replay.Text (T, Row, "value"));

   --  True when E has kind Kind and names the argument Name.
   function Err_Is (E : Error; Kind : Error_Kind; Name : String)
      return Boolean
   is (E.Kind = Kind
       and then
         (case E.Kind is
            when Invalid_Input => Image (E.Name) = Name,
            when Length => Image (E.Arg_Name) = Name,
            when Overflow => Image (E.Function_Name) = Name,
            when Write => False));

   function Failed (R : Unit_Result; Kind : Error_Kind; Name : String)
      return Boolean
   is (not R.Ok and then Err_Is (R.Failure, Kind, Name));

   function Failed (R : Natural_Result; Kind : Error_Kind; Name : String)
      return Boolean
   is (not R.Ok and then Err_Is (R.Failure, Kind, Name));

   function Failed (R : U128_Result; Kind : Error_Kind; Name : String)
      return Boolean
   is (not R.Ok and then Err_Is (R.Failure, Kind, Name));

   function Img (V : U128) return String
   is (Ada.Strings.Fixed.Trim (U128'Image (V), Ada.Strings.Both));

   --  Fixture rows of inverse, compose, cycle_type, inversions and order.
   --  Rust: replay_arithmetic_fixtures.
   procedure Replay_Arithmetic (T : Fixture_Reader.Table) is
      use Ricemath_Combinatorics.Arithmetic;
      Seen : Natural := 0;
   begin
      for R in 1 .. T.Rows loop
         if Is_Row (T, R, "inverse")
           or else Is_Row (T, R, "compose")
           or else Is_Row (T, R, "cycle_type")
           or else Is_Row (T, R, "inversions")
           or else Is_Row (T, R, "order")
         then
         declare
            P    : constant Index_Array := Items_Of (Arg (T, R, 1));
            Buf  : Index_Array (0 .. P'Length + 1) := [others => Natural'Last];
            Want : constant String := Value_Of (T, R);
         begin
            if Is_Row (T, R, "inverse") then
               Seen := Seen + 1;
               Assert (Inverse (P, Buf).Ok, "inverse ok");
               Assert (Image (Buf (0 .. P'Length - 1)) = Want, "inverse");
               Assert (Buf (P'Length) = Natural'Last, "inverse tail");
            elsif Is_Row (T, R, "compose") then
               Seen := Seen + 1;
               Assert
                 (Compose (P, Items_Of (Arg (T, R, 2)), Buf).Ok,
                  "compose ok");
               Assert (Image (Buf (0 .. P'Length - 1)) = Want, "compose");
               Assert (Buf (P'Length) = Natural'Last, "compose tail");
            elsif Is_Row (T, R, "cycle_type") then
               Seen := Seen + 1;
               declare
                  C : constant Natural_Result := Cycle_Type (P, Buf);
               begin
                  Assert (C.Ok, "cycle_type ok");
                  Assert (Image (Buf (0 .. C.Value - 1)) = Want, "cycles");
                  Assert
                    ((for all I in C.Value .. Buf'Last =>
                        Buf (I) = Natural'Last),
                     "cycle tail");
               end;
            elsif Is_Row (T, R, "inversions") then
               Seen := Seen + 1;
               declare
                  Count : constant U64_Result := Inversions (P);
                  Even  : constant Boolean_Result := Is_Even (P);
               begin
                  Assert (Count.Ok and then Even.Ok, "inversions ok");
                  Assert (U64'Image (Count.Value) = " " & Want, "inversions");
                  Assert (Even.Value = (Count.Value mod 2 = 0), "is_even");
               end;
            elsif Is_Row (T, R, "order") then
               Seen := Seen + 1;
               declare
                  O : constant U128_Result := Order (P);
               begin
                  Assert (O.Ok, "order ok");
                  Assert (Img (O.Value) = Want, "order");
               end;
            end if;
         end;
         end if;
      end loop;
      Assert (Seen = 36 + 157 + 36 + 36 + 36, "arithmetic rows replayed");
   end Replay_Arithmetic;

   --  Rust: inverse_composes_to_identity_beyond_fixture_sizes.
   procedure Identity_Port is
      use Ricemath_Combinatorics.Arithmetic;
      Sizes : constant Index_Array := [0, 5, 6, 11, 35, 64, 127];
   begin
      for N of Sizes loop
         declare
            P      : Index_Array (0 .. N - 1) := [for I in 0 .. N - 1 => I];
            Ident  : constant Index_Array := P;
            Inv    : Index_Array (0 .. N - 1) := [others => 0];
            Result : Index_Array (0 .. N - 1) := [others => 0];
            Lens   : Index_Array (0 .. N - 1) := [others => 0];
         begin
            for Round in 0 .. Natural'Max (N, 1) - 1 loop
               if N > 0 then
                  declare
                     A : constant Natural := Round mod N;
                     B : constant Natural := (Round * 17 + 3) mod N;
                     X : constant Natural := P (A);
                  begin
                     P (A) := P (B);
                     P (B) := X;
                  end;
               end if;
               Assert (Inverse (P, Inv).Ok, "inverse");
               Assert (Compose (P, Inv, Result).Ok, "compose");
               Assert (Result = Ident, "p * inverse");
               Assert (Compose (Inv, P, Result).Ok, "compose 2");
               Assert (Result = Ident, "inverse * p");
               Assert (Inversions (P).Value = Inversions (Inv).Value, "inv");
               declare
                  C   : constant Natural_Result := Cycle_Type (P, Lens);
                  Sum : Natural := 0;
                  Per : constant U128_Result := Order (P);
               begin
                  for I in 0 .. C.Value - 1 loop
                     Sum := Sum + Lens (I);
                     Assert (Per.Value mod U128 (Lens (I)) = 0, "period");
                     Assert (I = 0 or else Lens (I - 1) >= Lens (I), "sort");
                  end loop;
                  Assert (Sum = N, "cycle lengths sum");
                  Assert
                    (Is_Even (P).Value = ((N - C.Value) mod 2 = 0), "parity");
                  Assert (Per.Value > 0, "order positive");
               end;
            end loop;
         end;
      end loop;
   end Identity_Port;

   --  Rust: invalid_inputs_name_arguments_and_preserve_output.
   procedure Invalid_Port is
      use Ricemath_Combinatorics.Arithmetic;
   begin
      for N in 1 .. 4 loop
         declare
            Choices : constant Natural := N + 2;
            Total   : Natural := 1;
         begin
            for Unused in 1 .. N loop
               Total := Total * Choices;
            end loop;
            for Start in 0 .. Total - 1 loop
               declare
                  Code  : Natural := Start;
                  P     : Index_Array (0 .. N - 1);
                  Buf   : Index_Array (0 .. N - 1) := [others => Natural'Last];
                  Ident : constant Index_Array := [for I in 0 .. N - 1 => I];
                  Good  : Boolean := True;
               begin
                  for I in P'Range loop
                     P (I) :=
                       (if Code mod Choices = Choices - 1 then Natural'Last
                        else Code mod Choices);
                     Code := Code / Choices;
                  end loop;
                  for I in P'Range loop
                     Good :=
                       Good
                       and then P (I) < N
                       and then (for all J in 0 .. I - 1 => P (J) /= P (I));
                  end loop;
                  if Good then
                     Assert (Inverse (P, Buf).Ok, "valid inverse");
                     Assert (Order (P).Ok, "valid order");
                  else
                     Assert
                       (Failed (Inverse (P, Buf), Invalid_Input, "p"),
                        "inverse p");
                     Assert
                       (Failed (Compose (P, Ident, Buf), Invalid_Input, "p"),
                        "compose p");
                     Assert
                       (Failed (Compose (Ident, P, Buf), Invalid_Input, "q"),
                        "compose q");
                     Assert
                       (Failed (Cycle_Type (P, Buf), Invalid_Input, "p"),
                        "cycle_type");
                     Assert (not Inversions (P).Ok, "inversions");
                     Assert (not Is_Even (P).Ok, "is_even");
                     Assert
                       (Failed (Order (P), Invalid_Input, "p"), "order");
                     Assert
                       ((for all X of Buf => X = Natural'Last),
                        "output unchanged");
                  end if;
               end;
            end loop;
         end;
      end loop;
   end Invalid_Port;

   --  Rust: short_buffers_and_mismatched_permutations, and
   --  order_checks_overflow_of_coprime_cycle_lengths.
   procedure Buffer_Port is
      use Ricemath_Combinatorics.Arithmetic;
      P      : constant Index_Array := [1, 2, 0];
      None   : Index_Array (1 .. 0);
      Out3   : Index_Array (0 .. 2) := [others => Natural'Last];
      Result : Unit_Result;
   begin
      for Len in 0 .. 2 loop
         declare
            Buf : Index_Array (0 .. Len - 1) := [others => Natural'Last];
         begin
            Result := Inverse (P, Buf);
            Assert (Failed (Result, Length, "out"), "inverse out");
            Assert
              (Result.Failure.Expected = 3 and then Result.Failure.Found = Len,
               "inverse sizes");
            Assert (Failed (Compose (P, P, Buf), Length, "out"), "compose");
            Assert ((for all X of Buf => X = Natural'Last), "unchanged");
         end;
      end loop;
      Assert (Failed (Compose (P, [0, 1], Out3), Length, "q"), "q length");
      Assert (Failed (Compose ([0, 1], P, Out3), Length, "q"), "q length 2");
      declare
         Short : Index_Array (0 .. 1) := [others => Natural'Last];
         One   : Index_Array (0 .. 0) := [others => Natural'Last];
         C     : constant Natural_Result := Cycle_Type (P, One);
      begin
         Assert
           (Failed (Cycle_Type ([0, 1, 2], Short), Length, "out"),
            "cycle_type short");
         Assert (C.Ok and then C.Value = 1 and then One (0) = 3, "one cycle");
      end;
      Assert (Cycle_Type (None, Out3 (1 .. 0)).Value = 0, "empty cycles");
      Assert (Inverse (None, Out3 (1 .. 0)).Ok, "empty inverse");
      Assert (Compose (None, None, Out3 (1 .. 0)).Ok, "empty compose");
      Assert (Inversions (None).Value = 0, "empty inversions");
      Assert (Is_Even (None).Value, "empty is_even");
      Assert (Order (None).Value = 1, "empty order");
   end Buffer_Port;

   --  Rust: order_checks_overflow_of_coprime_cycle_lengths. The cycles have
   --  the prime lengths 2, 3, 5, ...; the order is their product.
   procedure Order_Overflow_Port is
      use Ricemath_Combinatorics.Arithmetic;
      Expected : U128 := 1;
      Used     : Natural := 0;
   begin
      for Length in 2 .. 131 loop
         if (for all D in 2 .. Length - 1 => Length mod D /= 0) then
            declare
               P     : Index_Array (0 .. Used + Length - 1);
               Fits  : constant Boolean :=
                 Expected <= U128'Last / U128 (Length);
            begin
               Used := Used + Length;
               --  The earlier primes: rebuild the whole permutation.
               declare
                  Base : Natural := 0;
               begin
                  for Q in 2 .. Length loop
                     if (for all D in 2 .. Q - 1 => Q mod D /= 0) then
                        for I in 0 .. Q - 1 loop
                           P (Base + I) := Base + (I + 1) mod Q;
                        end loop;
                        Base := Base + Q;
                     end if;
                  end loop;
               end;
               if Fits then
                  Expected := Expected * U128 (Length);
                  Assert (Order (P).Value = Expected, "order of primes");
               else
                  Assert
                    (Failed (Order (P), Overflow, "order"), "order overflow");
                  return;
               end if;
            end;
         end if;
      end loop;
      Assert (False, "test did not reach overflow");
   end Order_Overflow_Port;

   --  Rust: rank_and_unrank_replay_the_fixtures.
   procedure Replay_Combination (T : Fixture_Reader.Table) is
      use Ricemath_Combinatorics.Combination;
      Seen : Natural := 0;
   begin
      for R in 1 .. T.Rows loop
         if Is_Row (T, R, "combination_rank") then
            Seen := Seen + 1;
            declare
               N     : constant Natural := Natural'Value (Arg (T, R, 1));
               Items : constant Index_Array := Items_Of (Arg (T, R, 2));
               Place : constant U128 := U128'Value (Value_Of (T, R));
               Rank  : constant U128_Result := Combination_Rank (N, Items);
               Buf   : Index_Array (0 .. Items'Length - 1);
            begin
               Assert (Rank.Ok and then Rank.Value = Place, "rank");
               Assert (Combination_Unrank (N, Place, Buf).Ok, "unrank ok");
               Assert (Buf = Items, "unrank");
            end;
         end if;
      end loop;
      Assert (Seen = 256, "combination rows replayed");
   end Replay_Combination;

   --  Rust: next_visits_the_ranks_in_order.
   procedure Next_Port is
      use Ricemath_Combinatorics.Combination;
   begin
      for N in 0 .. 11 loop
         for K in 0 .. N loop
            declare
               Items : Index_Array (0 .. K - 1) := [for I in 0 .. K - 1 => I];
               Out_B : Index_Array (0 .. K - 1);
               Place : U128 := 0;
               More  : Boolean;
            begin
               loop
                  Assert
                    (Combination_Rank (N, Items).Value = Place, "next rank");
                  Assert (Combination_Unrank (N, Place, Out_B).Ok, "unrank");
                  Assert (Out_B = Items, "next unrank");
                  Place := Place + 1;
                  Next_Combination (N, Items, More);
                  exit when not More;
               end loop;
               Assert (Items = [for I in 0 .. K - 1 => I], "wraps to first");
            end;
         end loop;
      end loop;
   end Next_Port;

   --  Rust: large_sizes and input_rules.
   procedure Combination_Rules_Port is
      use Ricemath_Combinatorics.Combination;
      Big   : constant Index_Array := [for I in 900 .. 999 => I];
      Small : constant Index_Array := [for I in 990 .. 999 => I];
      Out10 : Index_Array (0 .. 9);
      Out2  : Index_Array (0 .. 1) := [7, 7];
      Bad   : Index_Array (0 .. 1) := [1, 1];
      Empty : Index_Array (1 .. 0);
      More  : Boolean;
      Place : U128;
   begin
      Assert (Failed (Combination_Rank (1000, Big), Overflow, "combination"),
              "overflow");
      Place := Combination_Rank (1000, Small).Value;
      Assert (Combination_Unrank (1000, Place, Out10).Ok, "large unrank");
      Assert (Out10 = Small, "large roundtrip");
      Assert (Combination_Rank (1000, Empty).Value = 0, "empty rank");
      Assert (Failed (Combination_Rank (3, [1, 1]), Invalid_Input, "items"),
              "equal");
      Assert (Failed (Combination_Rank (3, [2, 1]), Invalid_Input, "items"),
              "falling");
      Assert (Failed (Combination_Rank (3, [3]), Invalid_Input, "items"),
              "too big");
      Assert (Failed (Combination_Rank (0, [0]), Invalid_Input, "items"),
              "n zero");
      Assert (Failed (Combination_Unrank (4, 6, Out2), Invalid_Input, "rank"),
              "rank limit");
      Assert (Failed (Combination_Unrank (1, 0, Out2), Invalid_Input, "out"),
              "out longer than n");
      Assert (Out2 = [7, 7], "out unchanged");
      Next_Combination (3, Bad, More);
      Assert (not More and then Bad = [1, 1], "invalid next");
      Next_Combination (0, Empty, More);
      Assert (not More, "empty next");
   end Combination_Rules_Port;

   --  Rust: gray_replays_the_fixtures and gray_neighbours_differ_in_one_bit.
   procedure Gray_Port (T : Fixture_Reader.Table) is
      use Ricemath_Combinatorics.Gray;
      Seen : Natural := 0;
   begin
      for R in 1 .. T.Rows loop
         if Is_Row (T, R, "gray_encode") then
            Seen := Seen + 1;
            declare
               V : constant U64 := U64'Value (Arg (T, R, 1));
               G : constant U64 := U64'Value (Value_Of (T, R));
            begin
               Assert (Gray_Encode (V) = G, "gray_encode");
               Assert (Gray_Decode (G) = V, "gray_decode");
            end;
         end if;
      end loop;
      Assert (Seen = 67, "gray rows replayed");
      for V in 0 .. 4999 loop
         declare
            Diff : constant U64 :=
              Gray_Encode (U64 (V)) xor Gray_Encode (U64 (V + 1));
         begin
            Assert (Diff /= 0 and then (Diff and (Diff - 1)) = 0, "one bit");
            Assert (Gray_Decode (Gray_Encode (U64 (V))) = U64 (V), "round");
         end;
      end loop;
      Assert
        (Gray_Decode (Gray_Encode (U64'Last - 1)) = U64'Last - 1, "max - 1");
      Assert (Gray_Encode (3) = 2 and then Gray_Decode (2) = 3, "example");
   end Gray_Port;

   --  Every necklace of N beads over K symbols, in order, as text.
   function Enumerate (N, K : Natural) return String is
      use Ricemath_Combinatorics.Necklace;
      Items  : Index_Array (0 .. N - 1) := [others => 0];
      Result : Ada.Strings.Unbounded.Unbounded_String;
      More   : Boolean_Result;
   begin
      Ada.Strings.Unbounded.Append (Result, Image (Items));
      loop
         Next_Necklace (K, Items, More);
         exit when not More.Ok or else not More.Value;
         Ada.Strings.Unbounded.Append (Result, "|" & Image (Items));
      end loop;
      Assert
        (More.Ok and then (for all X of Items => X = 0), "enumerate wraps");
      return Ada.Strings.Unbounded.To_String (Result);
   end Enumerate;

   --  Rust: replay_every_fixture.
   procedure Replay_Necklace (T : Fixture_Reader.Table) is
      use Ricemath_Combinatorics.Necklace;
      Seen : Natural := 0;
   begin
      for R in 1 .. T.Rows loop
         if Is_Row (T, R, "least_rotation") then
            Seen := Seen + 1;
            Assert
              (Num (Least_Rotation (Items_Of (Arg (T, R, 1))))
               = Value_Of (T, R),
               "least_rotation");
         elsif Is_Row (T, R, "necklace_count")
           or else Is_Row (T, R, "bracelet_count")
         then
            Seen := Seen + 1;
            declare
               N : constant Natural := Natural'Value (Arg (T, R, 1));
               K : constant Natural := Natural'Value (Arg (T, R, 2));
               C : constant U128_Result :=
                 (if Is_Row (T, R, "necklace_count") then Necklace_Count (N, K)
                  else Bracelet_Count (N, K));
            begin
               Assert (C.Ok and then Img (C.Value) = Value_Of (T, R), "count");
            end;
         elsif Is_Row (T, R, "necklaces") then
            Seen := Seen + 1;
            Assert
              (Enumerate
                 (Natural'Value (Arg (T, R, 1)),
                  Natural'Value (Arg (T, R, 2)))
               = Value_Of (T, R),
               "necklaces");
         end if;
      end loop;
      Assert (Seen = 5 + 21 + 21 + 15, "necklace rows replayed");
   end Replay_Necklace;

   --  Rust: rotations_and_counts_match_exhaustive_words. A word is a
   --  necklace when its least rotation is 0.
   procedure Exhaustive_Port is
      use Ricemath_Combinatorics.Necklace;
      Sizes : constant Index_Array := [0, 6, 8, 9, 6];
      Alpha : constant Index_Array := [2, 2, 2, 2, 4];
   begin
      for Case_No in Sizes'Range loop
         declare
            N      : constant Natural := Sizes (Case_No);
            K      : constant Natural := Alpha (Case_No);
            Total  : Natural := 1;
            Orbits : Natural := 0;
         begin
            for Unused in 1 .. N loop
               Total := Total * K;
            end loop;
            for Number in 0 .. Total - 1 loop
               declare
                  Word : Index_Array (0 .. N - 1);
                  Rest : Natural := Number;
                  Best : Natural := 0;
               begin
                  for I in Word'Range loop
                     Word (I) := Rest mod K;
                     Rest := Rest / K;
                  end loop;
                  for I in 1 .. N - 1 loop
                     for Step in 0 .. N - 1 loop
                        declare
                           A : constant Natural := Word ((I + Step) mod N);
                           B : constant Natural := Word ((Best + Step) mod N);
                        begin
                           if A < B then
                              Best := I;
                           end if;
                           exit when A /= B;
                        end;
                     end loop;
                  end loop;
                  Assert (Least_Rotation (Word) = Best, "least rotation");
                  if Best = 0 then
                     Orbits := Orbits + 1;
                  end if;
               end;
            end loop;
            Assert (Necklace_Count (N, K).Value = U128 (Orbits), "orbits");
            declare
               Listed : constant String := Enumerate (N, K);
               Bars   : Natural := 0;
            begin
               for C of Listed loop
                  if C = '|' then
                     Bars := Bars + 1;
                  end if;
               end loop;
               Assert (Bars + 1 = Orbits, "enumerate size");
            end;
         end;
      end loop;
   end Exhaustive_Port;

   --  Rust: invalid_inputs_and_count_boundaries and
   --  empty_and_long_periodic_rotations.
   procedure Necklace_Rules_Port is
      use Ricemath_Combinatorics.Necklace;
      Empty  : Index_Array (1 .. 0);
      Result : Boolean_Result;
      Words  : constant array (1 .. 3) of Index_Array (0 .. 1) :=
        [[0, 2], [1, 0], [Natural'Last, 0]];
      Long   : constant Index_Array (0 .. 99_999) := [others => 7];
   begin
      for W of Words loop
         declare
            Items : Index_Array := W;
         begin
            Next_Necklace (2, Items, Result);
            Assert
              (not Result.Ok
               and then Err_Is (Result.Failure, Invalid_Input, "items"),
               "bad items");
            Assert (Items = W, "items unchanged");
         end;
      end loop;
      Next_Necklace (0, Empty, Result);
      Assert
        (not Result.Ok and then Err_Is (Result.Failure, Invalid_Input, "k"),
         "k zero");
      Assert (Failed (Necklace_Count (1, 0), Invalid_Input, "k"), "count k");
      Assert (Failed (Bracelet_Count (1, 0), Invalid_Input, "k"), "brace k");
      Assert (Necklace_Count (0, 2).Value = 1, "n zero");
      Assert (Bracelet_Count (Natural'Last, 1).Value = 1, "k one");
      Assert (Necklace_Count (128, 2).Ok, "n 128");
      Assert (Bracelet_Count (134, 2).Ok, "n 134");
      Assert
        (Failed (Necklace_Count (256, 2), Overflow, "necklace_count"),
         "n 256");
      Assert
        (Failed (Bracelet_Count (Natural'Last, Natural'Last), Overflow,
                 "bracelet_count"),
         "max");
      Assert
        (Necklace_Count (1, Natural'Last).Value = U128 (Natural'Last),
         "k max");
      Assert (Least_Rotation (Long) = 0, "periodic");
      Assert (Least_Rotation (Empty) = 0, "empty");
   end Necklace_Rules_Port;

   type Case_Kind is
     (Version_Case,
      Error_Case,
      Constant_Case,
      Rows_Case,
      Bad_Row_Case,
      Replay_Case,
      Arithmetic_Case,
      Combination_Case,
      Gray_Case,
      Necklace_Case);

   type Test_Case (Kind : Case_Kind) is
     new AUnit.Simple_Test_Cases.Test_Case with null record;

   overriding
   function Name (T : Test_Case) return AUnit.Message_String
   is (AUnit.Format (Case_Kind'Image (T.Kind)));

   overriding
   procedure Run_Test (T : in out Test_Case) is
      Invalid : constant Error :=
        (Kind   => Invalid_Input,
         Name   => To_Text ("n"),
         Reason => To_Text ("must be positive"));
      Len     : constant Error :=
        (Kind     => Length,
         Arg_Name => To_Text ("out"),
         Expected => 5,
         Found    => 3);
      Over    : constant Error :=
        (Kind => Overflow, Function_Name => To_Text ("factorial"));
   begin
      case T.Kind is
         when Version_Case =>
            Assert (Version = Cargo_Version, "Version equals Cargo.toml");

         when Error_Case =>
            Assert (Message (Invalid) = "n: must be positive", "invalid");
            Assert (Message (Len) = "out: length 3, expected 5", "length");
            Assert
              (Message (Over) = "factorial: the value does not fit",
               "overflow");
            Assert
              (Message ((Kind => Write)) = "the writer reported an error",
               "write");

         when Constant_Case =>
            Assert (Same (Long_Float (Max_Len), 34.0), "Max_Len");
            Assert
              (Same (Long_Float (Float_Core.Max_Len_Real), 34.0),
               "Max_Len Float");
            Assert
              (Same (Long_Core.Max_Len_Real, 34.0), "Max_Len Long_Float");

         when Rows_Case =>
            declare
               T : constant Fixture_Reader.Table :=
                 Fixture_Reader.Read (Fixture_Path);
            begin
               --  The counts of the Go reader (go/internal/fixture).
               Assert (T.Rows = 1278, "rows of values.tsv");
               Assert (Fixture_Reader.Col (T, "scale") = 5, "scale column");
               Assert (Replay.Count (T, "inverse") = 36, "inverse");
               Assert (Replay.Count (T, "combination_rank") = 256, "rank");
               Assert (Replay.Count (T, "next_permutation") = 3, "next");
               Replay.Check_Rows (T, "compose");
               Assert
                 (Fixture_Reader.Field (T, 1, 1) = "permutation_rank",
                  "first row");
               Assert (Replay.Text (T, 1, "args") = "", "empty field");
               Assert
                 (Fixture_Reader.Parse
                    ("#c"
                     & ASCII.LF
                     & "a"
                     & ASCII.HT
                     & "b"
                     & ASCII.CR
                     & ASCII.LF
                     & "1"
                     & ASCII.HT
                     & ASCII.CR
                     & ASCII.LF,
                     "x")
                    .Rows
                  = 1,
                  "comment, CRLF, empty field");
            end;

         when Bad_Row_Case =>
            Assert
              (Bad_Row_Message
                 ("a" & ASCII.HT & "b" & ASCII.LF & "#c" & ASCII.LF & "1"
                  & ASCII.LF)
               = "x:3: 1 fields, expected 2",
               "a bad row names the line");

         when Replay_Case =>
            Assert (Replay.Within (1.0, 1.0), "equal");
            Assert (not Replay.Within (1.0, 1.5), "not equal");
            Assert
              (Replay.Within
                 (Replay.Parse_Float ("nan"), Replay.Parse_Float ("NaN")),
               "NaN equals NaN");
            Assert (not Replay.Within (Replay.Parse_Float ("nan"), 1.0), "NaN");
            Assert (Replay.Parse_Float ("-inf") < -1.0E300, "-inf");
            Assert
              (Replay.Within
                 (Replay.Parse_Float ("inf"), Replay.Parse_Float ("+inf")),
               "inf");
            Assert (Same (Replay.Parse_Float ("2.5"), 2.5), "decimal");
            Assert (Replay.Relative_Error (3.0, 4.0) = 0.25, "relative error");

         when Arithmetic_Case =>
            Replay_Arithmetic (Fixture_Reader.Read (Fixture_Path));
            Identity_Port;
            Invalid_Port;
            Buffer_Port;
            Order_Overflow_Port;

         when Combination_Case =>
            Replay_Combination (Fixture_Reader.Read (Fixture_Path));
            Next_Port;
            Combination_Rules_Port;

         when Gray_Case =>
            Gray_Port (Fixture_Reader.Read (Fixture_Path));

         when Necklace_Case =>
            Replay_Necklace (Fixture_Reader.Read (Fixture_Path));
            Exhaustive_Port;
            Necklace_Rules_Port;
      end case;
   end Run_Test;

   Version_Test  : aliased Test_Case (Version_Case);
   Error_Test    : aliased Test_Case (Error_Case);
   Constant_Test : aliased Test_Case (Constant_Case);

   Rows_Test     : aliased Test_Case (Rows_Case);
   Bad_Row_Test  : aliased Test_Case (Bad_Row_Case);
   Replay_Test   : aliased Test_Case (Replay_Case);
   Arith_Test    : aliased Test_Case (Arithmetic_Case);
   Combo_Test    : aliased Test_Case (Combination_Case);
   Gray_Test     : aliased Test_Case (Gray_Case);
   Neck_Test     : aliased Test_Case (Necklace_Case);

   function Suite return AUnit.Test_Suites.Access_Test_Suite is
      Result : constant AUnit.Test_Suites.Access_Test_Suite :=
        new AUnit.Test_Suites.Test_Suite;
   begin
      --  The tests live as long as the program, so this access is safe.
      Result.Add_Test (Version_Test'Unchecked_Access);
      Result.Add_Test (Error_Test'Unchecked_Access);
      Result.Add_Test (Constant_Test'Unchecked_Access);
      Result.Add_Test (Rows_Test'Unchecked_Access);
      Result.Add_Test (Bad_Row_Test'Unchecked_Access);
      Result.Add_Test (Replay_Test'Unchecked_Access);
      Result.Add_Test (Arith_Test'Unchecked_Access);
      Result.Add_Test (Combo_Test'Unchecked_Access);
      Result.Add_Test (Gray_Test'Unchecked_Access);
      Result.Add_Test (Neck_Test'Unchecked_Access);
      return Result;
   end Suite;

   function Run is new AUnit.Run.Test_Runner_With_Status (Suite);

   Reporter : AUnit.Reporter.Text.Text_Reporter;
begin
   if AUnit."/=" (Run (Reporter), AUnit.Success) then
      Ada.Command_Line.Set_Exit_Status (Ada.Command_Line.Failure);
   end if;
end Test_Main;
