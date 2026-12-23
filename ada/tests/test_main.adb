--  The AUnit harness. The first argument is the path of Cargo.toml.
with Ada.Command_Line;
with Ada.Text_IO;
with AUnit.Assertions;
with AUnit.Reporter.Text;
with AUnit.Run;
with AUnit.Simple_Test_Cases;
with AUnit.Test_Suites;
with Ricemath_Combinatorics;
with Ricemath_Combinatorics.Generic_Core;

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

   type Case_Kind is (Version_Case, Error_Case, Constant_Case);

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
      end case;
   end Run_Test;

   Version_Test  : aliased Test_Case (Version_Case);
   Error_Test    : aliased Test_Case (Error_Case);
   Constant_Test : aliased Test_Case (Constant_Case);

   function Suite return AUnit.Test_Suites.Access_Test_Suite is
      Result : constant AUnit.Test_Suites.Access_Test_Suite :=
        new AUnit.Test_Suites.Test_Suite;
   begin
      --  The tests live as long as the program, so this access is safe.
      Result.Add_Test (Version_Test'Unchecked_Access);
      Result.Add_Test (Error_Test'Unchecked_Access);
      Result.Add_Test (Constant_Test'Unchecked_Access);
      return Result;
   end Suite;

   function Run is new AUnit.Run.Test_Runner_With_Status (Suite);

   Reporter : AUnit.Reporter.Text.Text_Reporter;
begin
   if AUnit."/=" (Run (Reporter), AUnit.Success) then
      Ada.Command_Line.Set_Exit_Status (Ada.Command_Line.Failure);
   end if;
end Test_Main;
