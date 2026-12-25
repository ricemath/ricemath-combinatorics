--  The AUnit harness. The first argument is the path of Cargo.toml.
with Ada.Characters.Latin_1;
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
with Doc_Example;
with Docs_Check;
with Fixture_Reader;
with Replay;
with Ricemath_Combinatorics;
with Ricemath_Combinatorics.Arithmetic;
with Ricemath_Combinatorics.Combination;
with Ricemath_Combinatorics.Generic_Core;
with Ricemath_Combinatorics.Gray;
with Ricemath_Combinatorics.Necklace;
with Ricemath_Combinatorics.Partition;
with Ricemath_Combinatorics.Permutation;
with Ricemath_Combinatorics.Tree;

procedure Test_Main is
   use Ricemath_Combinatorics;
   use AUnit.Assertions;
   use Ada.Strings.Unbounded;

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

   --  Helpers and ports for the partition, permutation and tree modules.
   --  These functions use no float: the f64 and the f32 runs give the same
   --  exact integers.
   type U128_List is array (Positive range <>) of U128;

   function Failed
     (R    : Ricemath_Combinatorics.Partition.Step_Result;
      Kind : Error_Kind;
      Name : String) return Boolean
   is (not R.Ok and then Err_Is (R.Failure, Kind, Name));

   function All_Are (A : Index_Array; V : Natural) return Boolean
   is ((for all X of A => X = V));

   --  True when A is before B in lexicographic order (a prefix is before).
   function Lex_Less (A, B : Index_Array) return Boolean is
   begin
      for I in 0 .. Natural'Min (A'Length, B'Length) - 1 loop
         if A (A'First + I) /= B (B'First + I) then
            return A (A'First + I) < B (B'First + I);
         end if;
      end loop;
      return A'Length < B'Length;
   end Lex_Less;

   --  Rust: set_partitions_replay_every_fixture and
   --  integer_partitions_replay_every_fixture.
   procedure Replay_Partition (T : Fixture_Reader.Table) is
      use Ricemath_Combinatorics.Partition;
      Sets : Natural := 0;
      Ints : Natural := 0;
   begin
      for R in 1 .. T.Rows loop
         if Is_Row (T, R, "set_partition_rank") then
            Sets := Sets + 1;
            declare
               G    : constant Index_Array := Items_Of (Arg (T, R, 1));
               Want : constant U128 := U128'Value (Value_Of (T, R));
               Buf  : Index_Array (0 .. G'Length - 1) :=
                 [others => Natural'Last];
            begin
               Assert (Set_Partition_Rank (G).Value = Want, "set rank");
               Assert (Set_Partition_Unrank (Want, Buf).Ok, "set unrank");
               Assert (Buf = G, "set unrank value");
            end;
         elsif Is_Row (T, R, "integer_partitions") then
            Ints := Ints + 1;
            declare
               N     : constant Natural := Natural'Value (Arg (T, R, 1));
               Want  : constant Fixture_Reader.String_Vectors.Vector :=
                 Fixture_Reader.Split (Value_Of (T, R), '|');
               Parts : Index_Array (0 .. N - 1) := [others => 0];
               Len   : Natural := 1;
            begin
               Parts (0) := N;
               for I in 1 .. Natural (Want.Length) loop
                  Assert (Image (Parts (0 .. Len - 1)) = Want (I), "parts");
                  declare
                     Step : constant Step_Result :=
                       Next_Integer_Partition (Parts, Len);
                  begin
                     Assert (Step.Ok, "step ok");
                     Assert
                       (Step.Has_Next = (I < Natural (Want.Length)), "last");
                     Len := Step.Length;
                  end;
               end loop;
            end;
         end if;
      end loop;
      Assert (Sets = 278 and then Ints = 9, "partition rows replayed");
   end Replay_Partition;

   --  Rust: next_visits_ranks_and_unrank_recovers_each_string and
   --  ranks_at_the_length_limit.
   procedure Partition_Order_Port is
      use Ricemath_Combinatorics.Partition;
   begin
      for N in 0 .. 8 loop
         declare
            Growth : Index_Array (0 .. N - 1) := [others => 0];
            Buf    : Index_Array (0 .. N - 1);
            Place  : U128 := 0;
            More   : Boolean;
         begin
            loop
               Assert (Set_Partition_Rank (Growth).Value = Place, "rank");
               Buf := [others => Natural'Last];
               Assert (Set_Partition_Unrank (Place, Buf).Ok, "unrank");
               Assert (Buf = Growth, "unrank value");
               Place := Place + 1;
               Next_Set_Partition (Growth, More);
               exit when not More;
            end loop;
            Assert (All_Are (Growth, 0), "wraps to zeros");
            Assert
              (Failed
                 (Set_Partition_Unrank (Place, Growth), Invalid_Input, "rank"),
               "rank limit");
         end;
      end loop;
      for N in 9 .. 25 loop
         declare
            Last  : constant Index_Array := [for I in 0 .. N - 1 => I];
            Final : constant U128 := Set_Partition_Rank (Last).Value;
            Picks : constant U128_List :=
              [0, 1, Final / 2, Final - 1, Final];
            Buf   : Index_Array (0 .. N - 1);
            More  : Boolean;
         begin
            for Place of Picks loop
               Buf := [others => Natural'Last];
               Assert (Set_Partition_Unrank (Place, Buf).Ok, "limit unrank");
               Assert (Set_Partition_Rank (Buf).Value = Place, "limit rank");
               if Place < Final then
                  Next_Set_Partition (Buf, More);
                  Assert (More, "limit next");
                  Assert
                    (Set_Partition_Rank (Buf).Value = Place + 1, "next rank");
               end if;
            end loop;
            Buf := [others => Natural'Last];
            Assert
              (Failed
                 (Set_Partition_Unrank (Final + 1, Buf), Invalid_Input,
                  "rank"),
               "limit rank error");
            Assert (All_Are (Buf, Natural'Last), "limit unchanged");
         end;
      end loop;
   end Partition_Order_Port;

   --  Rust: integer_successors_preserve_sum_and_descend.
   procedure Integer_Successor_Port is
      use Ricemath_Combinatorics.Partition;
      Sizes : constant Index_Array := [0, 10, 11, 12, 16];
   begin
      for N of Sizes loop
         declare
            Parts : Index_Array (0 .. N - 1) := [others => 0];
            Len   : Natural := (if N /= 0 then 1 else 0);
         begin
            if N /= 0 then
               Parts (0) := N;
            end if;
            loop
               declare
                  Before : constant Index_Array := Parts (0 .. Len - 1);
                  Step   : constant Step_Result :=
                    Next_Integer_Partition (Parts, Len);
                  Sum    : Natural := 0;
               begin
                  Assert (Step.Ok, "successor ok");
                  if not Step.Has_Next then
                     Assert (All_Are (Parts (0 .. Len - 1), 1), "all ones");
                     exit;
                  end if;
                  Len := Step.Length;
                  for I in 0 .. Len - 1 loop
                     Sum := Sum + Parts (I);
                     Assert (Parts (I) > 0, "positive");
                     Assert
                       (I = 0 or else Parts (I - 1) >= Parts (I), "descend");
                  end loop;
                  Assert (Sum = N, "sum");
                  Assert (Lex_Less (Parts (0 .. Len - 1), Before), "order");
               end;
            end loop;
         end;
      end loop;
   end Integer_Successor_Port;

   --  Rust: bad_growth_and_ranks_name_the_argument and
   --  integer_input_rules_and_short_buffers_leave_inputs_unchanged.
   procedure Partition_Rules_Port is
      use Ricemath_Combinatorics.Partition;

      procedure Bad_Growth (G : Index_Array) is
         Copy : Index_Array := G;
         More : Boolean;
      begin
         Assert
           (Failed (Set_Partition_Rank (G), Invalid_Input, "growth"),
            "bad growth");
         Next_Set_Partition (Copy, More);
         Assert (not More and then Copy = G, "bad growth next");
      end Bad_Growth;

      procedure Bad_Parts (P : Index_Array) is
         Copy : Index_Array := P;
      begin
         Assert
           (Failed
              (Next_Integer_Partition (Copy, Copy'Length), Invalid_Input,
               "parts"),
            "bad parts");
         Assert (Copy = P, "bad parts unchanged");
      end Bad_Parts;

      Out26 : Index_Array (0 .. 25) := [others => 7];
      Empty : Index_Array (1 .. 0);
      One   : Index_Array (0 .. 0) := [3];
      Two   : Index_Array (0 .. 1) := [Natural'Last, 9];
      Ones  : Index_Array (0 .. 2) := [1, 1, 9];
      Step  : Step_Result;
   begin
      Bad_Growth ([1]);
      Bad_Growth ([0, 2]);
      Bad_Growth ([0, 1, 3]);
      Bad_Growth ([0, Natural'Last]);
      Bad_Growth ([for I in 0 .. 25 => 0]);
      Assert
        (Failed (Set_Partition_Unrank (0, Out26), Invalid_Input, "out"),
         "out too long");
      Assert (All_Are (Out26, 7), "out unchanged");
      Assert
        (Failed (Set_Partition_Unrank (1, Empty), Invalid_Input, "rank"),
         "rank 1 empty");
      Assert
        (Failed
           (Set_Partition_Unrank (U128'Last, Empty), Invalid_Input, "rank"),
         "rank max empty");
      Bad_Parts ([0]);
      Bad_Parts ([1, 2]);
      Bad_Parts ([2, 0]);
      Bad_Parts ([Natural'Last, 0]);
      Assert
        (Failed (Next_Integer_Partition (One, 2), Length, "parts"), "len 2");
      Assert
        (Failed (Next_Integer_Partition (One, Natural'Last), Length, "parts"),
         "len max");
      Step := Next_Integer_Partition (One, 1);
      Assert
        (Failed (Step, Length, "parts")
         and then Step.Failure.Expected = 2
         and then Step.Failure.Found = 1,
         "needs two slots");
      Assert (One = [3], "short buffer unchanged");
      Step := Next_Integer_Partition (Two, 1);
      Assert
        (Step.Ok and then Step.Has_Next and then Step.Length = 2, "max part");
      Assert (Two = [Natural'Last - 1, 1], "max part value");
      Step := Next_Integer_Partition (Ones, 2);
      Assert (Step.Ok and then not Step.Has_Next, "all ones");
      Assert (Ones = [1, 1, 9], "all ones unchanged");
   end Partition_Rules_Port;

   --  Rust: rank_and_unrank_replay_the_fixtures and
   --  next_visits_each_arrangement_one_time.
   procedure Replay_Permutation (T : Fixture_Reader.Table) is
      use Ricemath_Combinatorics.Permutation;
      Ranks : Natural := 0;
      Nexts : Natural := 0;
   begin
      for R in 1 .. T.Rows loop
         if Is_Row (T, R, "permutation_rank") then
            Ranks := Ranks + 1;
            declare
               P    : constant Index_Array := Items_Of (Arg (T, R, 1));
               Want : constant U128 := U128'Value (Value_Of (T, R));
               Buf  : Index_Array (0 .. P'Length - 1) := [others => 0];
            begin
               Assert (Rank (P).Value = Want, "rank");
               Assert (Unrank (Want, Buf).Ok, "unrank");
               Assert (Buf = P, "unrank value");
            end;
         elsif Is_Row (T, R, "next_permutation") then
            Nexts := Nexts + 1;
            declare
               Items : Index_Array := Items_Of (Arg (T, R, 1));
               First : constant Index_Array := Items;
               Want  : constant Fixture_Reader.String_Vectors.Vector :=
                 Fixture_Reader.Split (Value_Of (T, R), '|');
               More  : Boolean;
            begin
               for I in 1 .. Natural (Want.Length) loop
                  Assert (Image (Items) = Want (I), "arrangement");
                  Next_Permutation (Items, More);
                  Assert (More = (I < Natural (Want.Length)), "more");
               end loop;
               Assert (Items = First, "wraps to sorted");
            end;
         end if;
      end loop;
      Assert (Ranks = 158 and then Nexts = 3, "permutation rows replayed");
   end Replay_Permutation;

   --  Rust: input_rules.
   procedure Permutation_Rules_Port is
      use Ricemath_Combinatorics.Permutation;
      Long  : constant Index_Array := [for I in 0 .. 34 => I];
      Max   : constant Index_Array := [for I in 0 .. 33 => I];
      Out3  : Index_Array (0 .. 2) := [9, 9, 9];
      Out35 : Index_Array (0 .. 34) := [others => 9];
      Out34 : Index_Array (0 .. 33);
   begin
      Assert (Failed (Rank ([0, 0]), Invalid_Input, "permutation"), "twice");
      Assert (Failed (Rank ([1, 2]), Invalid_Input, "permutation"), "range");
      Assert (Failed (Rank (Long), Invalid_Input, "permutation"), "35");
      Assert (Failed (Unrank (6, Out3), Invalid_Input, "rank"), "rank 6");
      Assert (Out3 = [9, 9, 9], "out unchanged");
      Assert (Failed (Unrank (0, Out35), Invalid_Input, "out"), "out 35");
      Assert (All_Are (Out35, 9), "out 35 unchanged");
      Assert (Unrank (Rank (Max).Value, Out34).Ok, "34 round trip");
      Assert (Out34 = Max, "34 value");
   end Permutation_Rules_Port;

   --  True when A and B hold the same edges, in any order and direction.
   function Same_Edges (A, B : Index_Array) return Boolean is
      Found : Boolean;
   begin
      if A'Length /= B'Length then
         return False;
      end if;
      for P in 0 .. A'Length / 2 - 1 loop
         Found := False;
         for Q in 0 .. B'Length / 2 - 1 loop
            declare
               X : constant Natural := A (A'First + 2 * P);
               Y : constant Natural := A (A'First + 2 * P + 1);
               U : constant Natural := B (B'First + 2 * Q);
               V : constant Natural := B (B'First + 2 * Q + 1);
            begin
               Found :=
                 Found or else (X = U and Y = V) or else (X = V and Y = U);
            end;
         end loop;
         if not Found then
            return False;
         end if;
      end loop;
      return True;
   end Same_Edges;

   --  Rust: replay_every_fixture.
   procedure Replay_Tree (T : Fixture_Reader.Table) is
      use Ricemath_Combinatorics.Tree;
      Seen : Natural := 0;
   begin
      for R in 1 .. T.Rows loop
         if Is_Row (T, R, "prufer_encode") then
            Seen := Seen + 1;
            declare
               N       : constant Natural := Natural'Value (Arg (T, R, 1));
               Edges   : constant Index_Array := Items_Of (Arg (T, R, 2));
               Code    : constant Index_Array := Items_Of (Value_Of (T, R));
               Work    : Index_Array (0 .. N - 1) := [others => 0];
               Buf     : Index_Array (0 .. N - 3) := [others => Natural'Last];
               Decoded : Index_Array (0 .. 2 * (N - 1) - 1);
            begin
               Assert (Prufer_Encode (N, Edges, Work, Buf).Ok, "encode");
               Assert (Buf = Code, "code");
               Assert (Prufer_Decode (Code, Work, Decoded).Ok, "decode");
               Assert (Same_Edges (Decoded, Edges), "edge set");
            end;
         end if;
      end loop;
      Assert (Seen = 144, "tree rows replayed");
   end Replay_Tree;

   --  Rust: codes_and_edge_sets_round_trip_beyond_fixtures.
   procedure Tree_Round_Trip_Port is
      use Ricemath_Combinatorics.Tree;
      Sizes : constant Index_Array := [2, 6, 7, 12, 33];
   begin
      for N of Sizes loop
         for Seed in 0 .. 49 loop
            declare
               Code    : constant Index_Array :=
                 [for I in 0 .. N - 3 => (Seed + I * I + I * Seed) mod N];
               Work    : Index_Array (0 .. N) := [others => 0];
               Edges   : Index_Array (0 .. 2 * (N - 1) + 1) :=
                 [others => Natural'Last];
               Last    : constant Natural := 2 * (N - 1) - 1;
               Encoded : Index_Array (0 .. N - 1) := [others => Natural'Last];
            begin
               Assert (Prufer_Decode (Code, Work, Edges).Ok, "decode");
               Assert
                 (Edges (Last + 1) = Natural'Last
                  and then Edges (Last + 2) = Natural'Last,
                  "decode tail");
               declare
                  Original : constant Index_Array := Edges (0 .. Last);
                  Reversed : constant Index_Array :=
                    [for I in 0 .. Last => Original (Last - I)];
                  Again    : Index_Array (0 .. Last);
               begin
                  Assert
                    (Prufer_Encode (N, Reversed, Work, Encoded).Ok,
                     "encode");
                  Assert (Encoded (0 .. N - 3) = Code, "code round trip");
                  Assert
                    (All_Are (Encoded (N - 2 .. N - 1), Natural'Last),
                     "encode tail");
                  Assert
                    (Prufer_Decode (Encoded (0 .. N - 3), Work, Again).Ok,
                     "decode again");
                  Assert (Same_Edges (Again, Original), "edges round trip");
               end;
            end;
         end loop;
      end loop;
   end Tree_Round_Trip_Port;

   --  Rust: invalid_trees_codes_and_buffers_name_the_argument and
   --  short_buffers_name_the_argument_and_preserve_output.
   procedure Tree_Rules_Port is
      use Ricemath_Combinatorics.Tree;
      Work  : Index_Array (0 .. 4) := [others => 0];
      Buf   : Index_Array (0 .. 7) := [others => 99];
      None  : Index_Array (1 .. 0);
      Codes : constant Index_Array := [3, Natural'Last];

      procedure Bad_Edges (E : Index_Array) is
      begin
         Assert
           (Failed (Prufer_Encode (5, E, Work, Buf), Invalid_Input, "edges"),
            "bad edges");
         Assert (All_Are (Buf, 99), "bad edges unchanged");
      end Bad_Edges;
   begin
      Bad_Edges ([0, 1, 1, 2, 2, 0, 3, 4]);
      Bad_Edges ([0, 1, 1, 0, 2, 3, 3, 4]);
      Bad_Edges ([0, 0, 0, 1, 1, 2, 2, 3]);
      Bad_Edges ([0, 1, 1, 2, 2, 3, 3, 5]);
      Bad_Edges ([0, 1, 1, 2, 2, 3, 3, Natural'Last]);
      for N in 0 .. 1 loop
         Assert
           (Failed (Prufer_Encode (N, None, Work, Buf), Invalid_Input, "n"),
            "n too small");
      end loop;
      Assert
        (Failed (Prufer_Encode (3, [0, 1, 1], Work, Buf), Length, "edges"),
         "edge count");
      for Code of Codes loop
         Assert
           (Failed (Prufer_Decode ([Code], Work, Buf), Invalid_Input, "code"),
            "bad code");
         Assert (All_Are (Buf, 99), "bad code unchanged");
      end loop;
      for Len in 0 .. 2 loop
         Assert
           (Failed
              (Prufer_Decode ([0], Work (0 .. Len - 1), Buf), Length, "work"),
            "decode short work");
         Assert
           (Failed
              (Prufer_Encode (3, [0, 1, 0, 2], Work (0 .. Len - 1), Buf),
               Length,
               "work"),
            "encode short work");
      end loop;
      for Len in 0 .. 3 loop
         Assert
           (Failed
              (Prufer_Decode ([0], Work, Buf (0 .. Len - 1)), Length, "out"),
            "decode short out");
      end loop;
      Assert
        (Failed
           (Prufer_Encode (3, [0, 1, 0, 2], Work, Buf (0 .. -1)), Length,
            "out"),
         "encode short out");
      Assert (All_Are (Buf, 99), "short buffers unchanged");
      Assert (not Prufer_Encode (Natural'Last, None, Work, Buf).Ok, "huge n");
   end Tree_Rules_Port;

   LF : constant Character := Ada.Characters.Latin_1.LF;

   --  The folder of Cargo.toml, with its last slash.
   function Root return String is
      Arg : constant String := Ada.Command_Line.Argument (1);
   begin
      return Arg (Arg'First .. Arg'Last - 10);
   end Root;

   --  Each public subprogram of the 7 packages has a full section in
   --  docs/ada.md.
   procedure Docs_Port is
      Doc     : constant String := Docs_Check.Read (Root & "docs/ada.md");
      Missing : String (1 .. 600);
      Last    : Natural;
      Count   : Natural;
      Total   : Natural := 0;

      procedure Unit (Name : String) is
      begin
         Docs_Check.Check_Spec
           (Root & "ada/src/ricemath_combinatorics-" & Name & ".ads",
            Doc,
            Missing,
            Last,
            Count);
         Total := Total + Count;
         Assert
           (Last = 0,
            "no full section in docs/ada.md for:" & Missing (1 .. Last));
      end Unit;
   begin
      Unit ("arithmetic");
      Unit ("combination");
      Unit ("gray");
      Unit ("necklace");
      Unit ("partition");
      Unit ("permutation");
      Unit ("tree");
      Assert (Total = 24, "24 public subprograms, found" & Total'Image);
   end Docs_Port;

   Collected : Ada.Strings.Unbounded.Unbounded_String;

   procedure Collect (Line : String) is
   begin
      Ada.Strings.Unbounded.Append (Collected, Line & LF);
   end Collect;

   --  The example code and its output equal the blocks of docs/ada.md. A
   --  changed line fails with a message that names the line.
   procedure Example_Port is
      Doc    : constant String := Docs_Check.Read (Root & "docs/ada.md");
      Source : constant String :=
        Docs_Check.Read (Root & "ada/examples/doc_example.adb");
   begin
      declare
         Code : constant String :=
           Docs_Check.Diff
             (Source,
              Docs_Check.Block
                (Doc, "<!-- source of ada/examples/doc_example.adb -->"));
      begin
         Assert (Code = "", "example code differs from docs/ada.md: " & Code);
      end;
      Collected := Ada.Strings.Unbounded.Null_Unbounded_String;
      Doc_Example.Run (Collect'Access);
      declare
         Output : constant String :=
           Docs_Check.Diff
             (Docs_Check.Block
                (Doc, "<!-- expected output of ada/examples/example.adb -->"),
              Ada.Strings.Unbounded.To_String (Collected));
      begin
         Assert
           (Output = "", "example output differs from docs/ada.md: " & Output);
      end;
      Assert
        (Docs_Check.Diff ("a" & LF & "b" & LF, "a" & LF & "c" & LF)
         = "line 2: expected ""b"" but found ""c""",
         "a changed line is named");
      Assert (Docs_Check.Diff ("a" & LF, "a" & LF) = "", "equal texts");
      Assert
        (Docs_Check.Diff ("a" & LF, "a" & LF & "b" & LF)
         = "line 2: expected """" but found ""b""",
         "an extra line is named");
   end Example_Port;

   --  The Alire manifest has each field that the index shows.
   procedure Alire_Port is
      M    : constant String := LF & Docs_Check.Read (Root & "ada/alire.toml");
      Desc : constant String := Docs_Check.Value_Of (M, "description");
      Tags : constant String := Docs_Check.Value_Of (M, "tags");
      Open : Natural := 0;
      Seen : Natural := 0;
   begin
      Assert (Desc'Length >= 2, "description is set");
      Assert (Desc'Length - 2 <= 72, "description has at most 72 characters");
      Assert (Docs_Check.Value_Of (M, "long-description") /= "", "long text");
      Assert (Docs_Check.Value_Of (M, "website") /= "", "website");
      Assert (Docs_Check.Value_Of (M, "licenses") /= "", "licenses");
      Assert (Tags /= "", "tags");
      Assert
        (Docs_Check.Value_Of (M, "authors") = "[""Kevin J. Rice""]", "authors");
      Assert
        (Docs_Check.Value_Of (M, "maintainers")
         = "[""Kevin J. Rice <info@ricemath.com>""]",
         "maintainers");
      Assert
        (Docs_Check.Value_Of (M, "maintainers-logins") = "[""justanyone""]",
         "maintainers-logins");
      Assert
        (Docs_Check.Has (M, "https://ricemath.com/combinatorics"),
         "link to the page");
      for J in Tags'Range loop
         if Tags (J) = '"' then
            if Open = 0 then
               Open := J;
            else
               Assert (J - Open - 1 <= 15, "each tag has at most 15 characters");
               Seen := Seen + 1;
               Open := 0;
            end if;
         end if;
      end loop;
      Assert (Seen >= 1, "at least one tag");
   end Alire_Port;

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
      Necklace_Case,
      Partition_Case,
      Permutation_Case,
      Tree_Case,
      Docs_Case,
      Example_Case,
      Alire_Case);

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

         when Partition_Case =>
            Replay_Partition (Fixture_Reader.Read (Fixture_Path));
            Partition_Order_Port;
            Integer_Successor_Port;
            Partition_Rules_Port;

         when Permutation_Case =>
            Replay_Permutation (Fixture_Reader.Read (Fixture_Path));
            Permutation_Rules_Port;

         when Tree_Case =>
            Replay_Tree (Fixture_Reader.Read (Fixture_Path));
            Tree_Round_Trip_Port;
            Tree_Rules_Port;

         when Docs_Case =>
            Docs_Port;

         when Example_Case =>
            Example_Port;

         when Alire_Case =>
            Alire_Port;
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
   Part_Test     : aliased Test_Case (Partition_Case);
   Perm_Test     : aliased Test_Case (Permutation_Case);
   Tree_Test     : aliased Test_Case (Tree_Case);
   Docs_Test     : aliased Test_Case (Docs_Case);
   Example_Test  : aliased Test_Case (Example_Case);
   Alire_Test    : aliased Test_Case (Alire_Case);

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
      Result.Add_Test (Part_Test'Unchecked_Access);
      Result.Add_Test (Perm_Test'Unchecked_Access);
      Result.Add_Test (Tree_Test'Unchecked_Access);
      Result.Add_Test (Docs_Test'Unchecked_Access);
      Result.Add_Test (Example_Test'Unchecked_Access);
      Result.Add_Test (Alire_Test'Unchecked_Access);
      return Result;
   end Suite;

   function Run is new AUnit.Run.Test_Runner_With_Status (Suite);

   Reporter : AUnit.Reporter.Text.Text_Reporter;
begin
   if AUnit."/=" (Run (Reporter), AUnit.Success) then
      Ada.Command_Line.Set_Exit_Status (Ada.Command_Line.Failure);
   end if;
end Test_Main;
