--  Test code: the replay helper. It has the rules of the Rust replay in
--  tests/common/mod.rs: pick the rows of one function, check that each row is
--  whole, and compare a value with the fixture. The tolerance of each row is
--  0.0, as in the Rust and Go replays: a value must equal the fixture.
with Fixture_Reader;

package Replay is

   type Fixture_Row is record
      Args  : Fixture_Reader.String_Vectors.Vector;
      Error : Fixture_Reader.String_Vectors.Vector;
      --  Empty, or one item: the kind of the error.
      Value : Fixture_Reader.String_Vectors.Vector;
      --  Empty, or one item: the expected value.
      Scale : Fixture_Reader.String_Vectors.Vector;
      --  Empty, or one item: the size for an error limit.
   end record;

   type Row_Array is array (Positive range <>) of Fixture_Row;

   Row_Tolerance : constant Long_Float := 0.0;

   --  The number of rows of one function.
   function Count (T : Fixture_Reader.Table; Function_Name : String)
      return Natural;

   --  The text of column Name in row Row of T ("" for an empty field).
   function Text (T : Fixture_Reader.Table; Row : Positive; Name : String)
      return String;

   --  Check each row of Function_Name. Raises Fixture_Reader.Bad_Row when the
   --  function has no row, a row has no argument, a row has both an error and
   --  a value, or a scale holds a semicolon.
   procedure Check_Rows (T : Fixture_Reader.Table; Function_Name : String);

   --  |Got - Want| / max (|Want|, 1); 0 when equal (also infinities); NaN
   --  against a number gives Long_Float'Last.
   function Relative_Error (Got, Want : Long_Float) return Long_Float;

   --  True when the error is not larger than Row_Tolerance.
   function Within (Got, Want : Long_Float) return Boolean;

   --  Parse a fixture float: NaN, inf, +inf, -inf, or a decimal number.
   function Parse_Float (Field : String) return Long_Float;

end Replay;
