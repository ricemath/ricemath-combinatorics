package body Ricemath_Combinatorics.Tree
  with SPARK_Mode => Off  --  loops over unconstrained arrays are not proved
is

   function Fail (Name, Reason : String) return Unit_Result
   is (Ok => False, Failure => Invalid_Error (Name, Reason));

   --  A Length error when Found < Expected, else Ok.
   function Capacity (Name : String; Found, Expected : Natural)
      return Unit_Result
   is (if Found < Expected
       then (Ok => False, Failure => Length_Error (Name, Expected, Found))
       else (Ok => True));

   function Root (Work : Index_Array; Start : Natural) return Natural;

   function Root (Work : Index_Array; Start : Natural) return Natural is
      Vertex : Natural := Start;
   begin
      while Vertex < Work'Length loop
         declare
            Parent : constant Natural := Work (Work'First + Vertex);
         begin
            exit when Parent = Vertex;
            Vertex := Parent;
         end;
      end loop;
      return Vertex;
   end Root;

   procedure Increment (Work : in out Index_Array; Vertex : Natural);

   procedure Increment (Work : in out Index_Array; Vertex : Natural) is
   begin
      if Vertex < Work'Length then
         Work (Work'First + Vertex) := Work (Work'First + Vertex) + 1;
      end if;
   end Increment;

   procedure Remove_Leaf
     (Work : in out Index_Array; Leaf, Vertex : Natural);

   procedure Remove_Leaf
     (Work : in out Index_Array; Leaf, Vertex : Natural) is
   begin
      if Leaf < Work'Length then
         Work (Work'First + Leaf) := 0;
      end if;
      if Vertex < Work'Length then
         Work (Work'First + Vertex) := Work (Work'First + Vertex) - 1;
      end if;
   end Remove_Leaf;

   --  The first index of Work with degree 1, or -1.
   function First_Leaf (Work : Index_Array) return Integer;

   function First_Leaf (Work : Index_Array) return Integer is
   begin
      for I in 0 .. Work'Length - 1 loop
         if Work (Work'First + I) = 1 then
            return I;
         end if;
      end loop;
      return -1;
   end First_Leaf;

   --  Work is the first N slots. The edges must form a tree.
   function Validate_Tree
     (N : Natural; Edges : Index_Array; Work : in out Index_Array)
      return Unit_Result;

   function Validate_Tree
     (N : Natural; Edges : Index_Array; Work : in out Index_Array)
      return Unit_Result
   is
      F : constant Integer := Edges'First;
   begin
      for I in 0 .. Work'Length - 1 loop
         Work (Work'First + I) := I;
      end loop;
      for P in 0 .. Edges'Length / 2 - 1 loop
         declare
            A : constant Natural := Edges (F + 2 * P);
            B : constant Natural := Edges (F + 2 * P + 1);
         begin
            if A >= N or else B >= N or else A = B then
               return Fail ("edges", "endpoints must be distinct and below n");
            end if;
            declare
               RA : constant Natural := Root (Work, A);
               RB : constant Natural := Root (Work, B);
            begin
               if RA = RB then
                  return
                    Fail
                      ("edges",
                       "must form a tree without cycles or repeated edges");
               end if;
               Work (Work'First + RA) := RB;
            end;
         end;
      end loop;
      return (Ok => True);
   end Validate_Tree;

   --  The vertex joined to Leaf by the first edge whose other end has a
   --  degree above 0, or -1.
   function Neighbor
     (Edges : Index_Array; Work : Index_Array; Leaf : Natural)
      return Integer;

   function Neighbor
     (Edges : Index_Array; Work : Index_Array; Leaf : Natural)
      return Integer
   is
      F : constant Integer := Edges'First;
   begin
      for P in 0 .. Edges'Length / 2 - 1 loop
         declare
            A : constant Natural := Edges (F + 2 * P);
            B : constant Natural := Edges (F + 2 * P + 1);
            Other : Integer := -1;
         begin
            if A = Leaf then
               Other := B;
            elsif B = Leaf then
               Other := A;
            end if;
            if Other >= 0
              and then Other < Work'Length
              and then Work (Work'First + Other) > 0
            then
               return Other;
            end if;
         end;
      end loop;
      return -1;
   end Neighbor;

   function Prufer_Encode
     (N       : Natural;
      Edges   : Index_Array;
      Work    : in out Index_Array;
      Out_Buf : in out Index_Array) return Unit_Result
   is
      Edge_Len : Long_Long_Integer;
      Check    : Unit_Result;
   begin
      if N < 2 then
         return Fail ("n", "must be at least two");
      end if;
      Edge_Len := Long_Long_Integer (N - 1) * 2;
      if Edge_Len > Long_Long_Integer (Natural'Last) then
         return Fail ("n", "edge length must fit usize");
      end if;
      if Edges'Length /= Natural (Edge_Len) then
         return
           (Ok      => False,
            Failure => Length_Error ("edges", Natural (Edge_Len), Edges'Length));
      end if;
      Check := Capacity ("work", Work'Length, N);
      if not Check.Ok then
         return Check;
      end if;
      Check := Capacity ("out", Out_Buf'Length, N - 2);
      if not Check.Ok then
         return Check;
      end if;
      declare
         Active : Index_Array renames Work (Work'First .. Work'First + N - 1);
      begin
         --  With N - 1 edges, absence of cycles also proves connectivity.
         Check := Validate_Tree (N, Edges, Active);
         if not Check.Ok then
            return Check;
         end if;
         Active := [others => 0];
         for P in 0 .. N - 2 loop
            Increment (Active, Edges (Edges'First + 2 * P));
            Increment (Active, Edges (Edges'First + 2 * P + 1));
         end loop;
         for S in 0 .. N - 3 loop
            declare
               Leaf   : constant Integer := First_Leaf (Active);
               Vertex : Integer;
            begin
               if Leaf < 0 then
                  return Fail ("edges", "must form a tree");
               end if;
               Vertex := Neighbor (Edges, Active, Leaf);
               if Vertex < 0 then
                  return Fail ("edges", "must form a tree");
               end if;
               Out_Buf (Out_Buf'First + S) := Vertex;
               Remove_Leaf (Active, Leaf, Vertex);
            end;
         end loop;
      end;
      return (Ok => True);
   end Prufer_Encode;

   function Prufer_Decode
     (Code    : Index_Array;
      Work    : in out Index_Array;
      Out_Buf : in out Index_Array) return Unit_Result
   is
      N        : constant Natural := Code'Length + 2;
      Edge_Len : constant Long_Long_Integer :=
        Long_Long_Integer (Code'Length + 1) * 2;
      Check    : Unit_Result;
      Slot     : Natural := 0;
   begin
      if Edge_Len > Long_Long_Integer (Natural'Last) then
         return Fail ("code", "buffer sizes must fit usize");
      end if;
      for Vertex of Code loop
         if Vertex >= N then
            return Fail ("code", "entries must be below code.len() + 2");
         end if;
      end loop;
      Check := Capacity ("work", Work'Length, N);
      if not Check.Ok then
         return Check;
      end if;
      Check := Capacity ("out", Out_Buf'Length, Natural (Edge_Len));
      if not Check.Ok then
         return Check;
      end if;
      declare
         Active : Index_Array renames Work (Work'First .. Work'First + N - 1);
         O      : constant Integer := Out_Buf'First;
      begin
         Active := [others => 1];
         for Vertex of Code loop
            Increment (Active, Vertex);
         end loop;
         for I in 0 .. Code'Length - 1 loop
            declare
               Leaf   : constant Integer := First_Leaf (Active);
               Vertex : constant Natural := Code (Code'First + I);
            begin
               if Leaf < 0 then
                  return Fail ("code", "must have an available leaf");
               end if;
               Out_Buf (O + 2 * I) := Leaf;
               Out_Buf (O + 2 * I + 1) := Vertex;
               Remove_Leaf (Active, Leaf, Vertex);
            end;
         end loop;
         for V in 0 .. N - 1 loop
            if Active (Active'First + V) = 1 and then Slot < 2 then
               Out_Buf (O + Natural (Edge_Len) - 2 + Slot) := V;
               Slot := Slot + 1;
            end if;
         end loop;
      end;
      return (Ok => True);
   end Prufer_Decode;

end Ricemath_Combinatorics.Tree;
