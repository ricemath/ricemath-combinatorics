package body Ricemath_Combinatorics
  with SPARK_Mode => Off  --  string building with 'Image is not proved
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

   function Img (N : Natural) return String
   is (Natural'Image (N) (2 .. Natural'Image (N)'Last));

   function Message (E : Error) return String is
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
