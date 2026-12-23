--  Test code: the reader of the tab separated fixture files of
--  tests/fixtures. It follows the Go reader: a line that starts with # is
--  skipped, the first other line holds the column names, and an empty field
--  stays empty.
with Ada.Containers.Indefinite_Vectors;

package Fixture_Reader is

   Bad_Row : exception;
   --  The message of Bad_Row is "<name>:<line>: <what is wrong>".

   package String_Vectors is new
     Ada.Containers.Indefinite_Vectors (Positive, String);

   type Table is record
      Columns : String_Vectors.Vector;
      Rows    : Natural := 0;
      Fields  : String_Vectors.Vector;
      --  The fields of all rows, row by row, Columns.Length per row.
   end record;

   --  Split Text at each Sep. An empty Text gives one empty field.
   function Split
     (Text : String; Sep : Character) return String_Vectors.Vector;

   --  Parse the text of a fixture file. Name is used in error messages.
   --  Raises Bad_Row for a row with a wrong field count.
   function Parse (Text : String; Name : String) return Table;

   --  Read and parse a file.
   function Read (Path : String) return Table;

   --  The index (from 1) of a column, or 0 when it is absent.
   function Col (T : Table; Name : String) return Natural;

   --  The field of row Row (from 1) and column Column (from 1).
   function Field (T : Table; Row, Column : Positive) return String;

end Fixture_Reader;
