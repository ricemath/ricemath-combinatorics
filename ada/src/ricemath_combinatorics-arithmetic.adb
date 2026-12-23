package body Ricemath_Combinatorics.Arithmetic
  with SPARK_Mode => Off  --  loops over unconstrained arrays are not proved
is

   function Valid (P : Index_Array) return Boolean;

   function Valid (P : Index_Array) return Boolean is
   begin
      for I in 0 .. P'Length - 1 loop
         declare
            Value : constant Natural := P (P'First + I);
         begin
            if Value >= P'Length then
               return False;
            end if;
            for J in 0 .. I - 1 loop
               if P (P'First + J) = Value then
                  return False;
               end if;
            end loop;
         end;
      end loop;
      return True;
   end Valid;

   function Bad_P (Name : String) return Error
   is (Invalid_Error (Name, "must hold each of 0..n one time"));

   --  The length of the cycle that starts at Start, when Start is its
   --  smallest point; 0 otherwise. The input is valid.
   function Cycle_Length (P : Index_Array; Start : Natural) return Natural;

   function Cycle_Length (P : Index_Array; Start : Natural) return Natural is
      Current : Natural := Start;
      Length  : Natural := 0;
   begin
      while Current < P'Length loop
         Length := Length + 1;
         declare
            Next : constant Natural := P (P'First + Current);
         begin
            if Next <= Start then
               return (if Next = Start then Length else 0);
            end if;
            Current := Next;
         end;
      end loop;
      return 0;
   end Cycle_Length;

   function Cycle_Count (P : Index_Array) return Natural;

   function Cycle_Count (P : Index_Array) return Natural is
      Count : Natural := 0;
   begin
      for Start in 0 .. P'Length - 1 loop
         if Cycle_Length (P, Start) > 0 then
            Count := Count + 1;
         end if;
      end loop;
      return Count;
   end Cycle_Count;

   function Inverse
     (P : Index_Array; Out_Buf : in out Index_Array) return Unit_Result is
   begin
      if not Valid (P) then
         return (Ok => False, Failure => Bad_P ("p"));
      elsif Out_Buf'Length < P'Length then
         return
           (Ok      => False,
            Failure => Length_Error ("out", P'Length, Out_Buf'Length));
      end if;
      for I in 0 .. P'Length - 1 loop
         Out_Buf (Out_Buf'First + P (P'First + I)) := I;
      end loop;
      return (Ok => True);
   end Inverse;

   function Compose
     (P, Q : Index_Array; Out_Buf : in out Index_Array) return Unit_Result is
   begin
      if not Valid (P) then
         return (Ok => False, Failure => Bad_P ("p"));
      elsif Q'Length /= P'Length then
         return
           (Ok => False, Failure => Length_Error ("q", P'Length, Q'Length));
      elsif not Valid (Q) then
         return (Ok => False, Failure => Bad_P ("q"));
      elsif Out_Buf'Length < P'Length then
         return
           (Ok      => False,
            Failure => Length_Error ("out", P'Length, Out_Buf'Length));
      end if;
      for I in 0 .. P'Length - 1 loop
         Out_Buf (Out_Buf'First + I) := P (P'First + Q (Q'First + I));
      end loop;
      return (Ok => True);
   end Compose;

   function Inversions (P : Index_Array) return U64_Result is
      Count : U64 := 0;
   begin
      if not Valid (P) then
         return (Ok => False, Failure => Bad_P ("p"));
      end if;
      for I in 0 .. P'Length - 1 loop
         for J in I + 1 .. P'Length - 1 loop
            if P (P'First + I) > P (P'First + J) then
               if Count = U64'Last then
                  return
                    (Ok => False, Failure => Overflow_Error ("inversions"));
               end if;
               Count := Count + 1;
            end if;
         end loop;
      end loop;
      return (Ok => True, Value => Count);
   end Inversions;

   function Is_Even (P : Index_Array) return Boolean_Result is
   begin
      if not Valid (P) then
         return (Ok => False, Failure => Bad_P ("p"));
      end if;
      return (Ok => True, Value => (P'Length - Cycle_Count (P)) mod 2 = 0);
   end Is_Even;

   --  Insertion sort of the first Count items, largest first.
   procedure Sort_Down
     (Buf : in out Index_Array; First : Natural; Count : Natural);

   procedure Sort_Down
     (Buf : in out Index_Array; First : Natural; Count : Natural) is
   begin
      for I in 1 .. Count - 1 loop
         declare
            Key : constant Natural := Buf (First + I);
            J   : Integer := I - 1;
         begin
            while J >= 0 and then Buf (First + J) < Key loop
               Buf (First + J + 1) := Buf (First + J);
               J := J - 1;
            end loop;
            Buf (First + J + 1) := Key;
         end;
      end loop;
   end Sort_Down;

   function Cycle_Type
     (P : Index_Array; Out_Buf : in out Index_Array) return Natural_Result
   is
      Count : Natural;
      Slot  : Natural := 0;
   begin
      if not Valid (P) then
         return (Ok => False, Failure => Bad_P ("p"));
      end if;
      Count := Cycle_Count (P);
      if Out_Buf'Length < Count then
         return
           (Ok      => False,
            Failure => Length_Error ("out", Count, Out_Buf'Length));
      end if;
      for Start in 0 .. P'Length - 1 loop
         declare
            Length : constant Natural := Cycle_Length (P, Start);
         begin
            if Length > 0 then
               Out_Buf (Out_Buf'First + Slot) := Length;
               Slot := Slot + 1;
            end if;
         end;
      end loop;
      Sort_Down (Out_Buf, Out_Buf'First, Count);
      return (Ok => True, Value => Count);
   end Cycle_Type;

   function Order (P : Index_Array) return U128_Result is
      Result : U128 := 1;
   begin
      if not Valid (P) then
         return (Ok => False, Failure => Bad_P ("p"));
      end if;
      for Start in 0 .. P'Length - 1 loop
         declare
            Length : constant U128 := U128 (Cycle_Length (P, Start));
            A      : U128 := Result;
            B      : U128 := Length;
            T      : U128;
         begin
            if Length > 0 then
               while B /= 0 loop
                  T := A mod B;
                  A := B;
                  B := T;
               end loop;
               if Result / A > U128'Last / Length then
                  return (Ok => False, Failure => Overflow_Error ("order"));
               end if;
               Result := (Result / A) * Length;
            end if;
         end;
      end loop;
      return (Ok => True, Value => Result);
   end Order;

end Ricemath_Combinatorics.Arithmetic;
