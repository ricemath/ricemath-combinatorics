package body Ricemath_Combinatorics
  with SPARK_Mode
is

   function To_Text (S : String) return Text is
      Result : Text;
   begin
      Result.Length := S'Length;
      Result.Data (1 .. S'Length) := S;
      return Result;
   end To_Text;

   function Image (T : Text) return String
   is (T.Data (1 .. T.Length));

   function Img (N : Natural) return String;

   function Img (N : Natural) return String is
      pragma SPARK_Mode (Off);  --  'Image has no length bound for the prover
      Full : constant String := Natural'Image (N);
   begin
      return Full (2 .. Full'Last);
   end Img;

   function Message (E : Error) return String is
      pragma SPARK_Mode (Off);  --  it builds text with Img
   begin
      case E.Kind is
         when Invalid_Input =>
            return Image (E.Name) & ": " & Image (E.Reason);

         when Length        =>
            return
              Image (E.Arg_Name)
              & ": length "
              & Img (E.Found)
              & ", expected "
              & Img (E.Expected);

         when Overflow      =>
            return Image (E.Function_Name) & ": the value does not fit";

         when Write         =>
            return "the writer reported an error";
      end case;
   end Message;

end Ricemath_Combinatorics;
