--  The example of docs/ada.md. Run sends each output line to Say.

package Doc_Example is

   procedure Run (Say : not null access procedure (Line : String));

end Doc_Example;
