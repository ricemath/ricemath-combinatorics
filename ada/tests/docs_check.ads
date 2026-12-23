--  Test code: checks of docs/ada.md, ada/alire.toml and the example. Each
--  function reads a text file or compares two texts.

package Docs_Check is

   --  The whole file as text, with a line feed after each line.
   function Read (Path : String) return String;

   --  The text inside the first code fence that follows Marker in Doc, with
   --  the line feed of its last line. "<no block>" when there is none.
   function Block (Doc, Marker : String) return String;

   --  "" when the texts are equal. Else a message that names the first line
   --  that differs, with the expected and the found text.
   function Diff (Expected, Actual : String) return String;

   --  The names of the public functions and procedures of the spec at Spec
   --  that have no complete section in Doc, each name after a space. Count
   --  gives the number of public subprograms of the spec.
   procedure Check_Spec
     (Spec : String; Doc : String; Missing : out String; Last : out Natural;
      Count : out Natural);

   --  The text of the manifest line "Key = value" (the value, no key).
   function Value_Of (Manifest, Key : String) return String;

   --  True when Part is in Text.
   function Has (Text, Part : String) return Boolean;

end Docs_Check;
