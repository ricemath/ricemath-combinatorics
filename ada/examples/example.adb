with Ada.Text_IO;
with Doc_Example;

procedure Example is

   procedure Say (Line : String) is
   begin
      Ada.Text_IO.Put_Line (Line);
   end Say;

begin
   Doc_Example.Run (Say'Access);
end Example;
