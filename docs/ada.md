# Ada library

**Languages:** [Rust](https://github.com/ricemath/ricemath-combinatorics/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-combinatorics/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-combinatorics/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-combinatorics/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-combinatorics/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/perl.md) | [Java](https://github.com/ricemath/ricemath-combinatorics/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/ada.md) | [Kotlin (under construction)](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/pages/under-construction.md#kotlin) | [Fortran](https://github.com/ricemath/ricemath-combinatorics/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-combinatorics/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/matlab.md) | [C# and .NET](https://github.com/ricemath/ricemath-combinatorics/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/excel.md) | [PHP (under construction)](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/pages/under-construction.md#php) | [Swift (under construction)](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/pages/under-construction.md#swift) | [Visual Basic (under construction)](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/pages/under-construction.md#vb)

The Ada crate `ricemath_combinatorics` numbers, lists and counts small collections of objects, such as orderings, subsets, ways to split a set, rings of beads and trees. It has the same 24 functions as the Rust library. It uses exact whole numbers and never allocates memory. Each function returns a value: it does not raise an exception. See [the function guide](pages/functions.md) for plain words on each function.

**What you can do with it:**

- Turn an ordering of `0 .. n - 1` into one number, and back: `Rank` and `Unrank`.
- Visit every ordering, one after the other: `Next_Permutation`.
- Combine, undo and describe orderings: `Compose`, `Inverse`, `Cycle_Type`, `Order`.
- Count how far an ordering is from sorted, or tell if it is even or odd: `Inversions`, `Is_Even`.
- Number and list the subsets of a given size: `Combination_Rank`, `Combination_Unrank`, `Next_Combination`.
- Count and list the ways to split a set into groups, or to write a number as a sum: `Set_Partition_Rank`, `Next_Set_Partition`, `Next_Integer_Partition`.
- Count and list rings of coloured beads: `Necklace_Count`, `Bracelet_Count`, `Next_Necklace`.
- Convert between numbers and Gray codes, or between trees and short codes: `Gray_Encode`, `Gray_Decode`, `Prufer_Encode`, `Prufer_Decode`.

## Install

- You need a GNAT compiler for Ada 2022 (GNAT 14 or newer) and `gprbuild`.
- With Alire, add the crate to your project: `alr with ricemath_combinatorics`.
- From a clone of the repository, add the project file to your own project file: `with "ricemath-combinatorics/ada/ricemath_combinatorics.gpr";`.
- The crate is not published yet. Use it from a clone until the Alire index lists it.
- To build and run the checked example: `gprbuild -P ada/examples/examples.gpr` and then run `example` in the current folder.

## Quick start

The program below is `ada/examples/doc_example.adb`. Its main program is `ada/examples/example.adb`. The test `Docs_Test` in `ada/tests/test_main.adb` keeps this code and its output equal to the files.

<!-- source of ada/examples/doc_example.adb -->

```ada
with Ada.Strings;
with Ada.Strings.Fixed;
with Ricemath_Combinatorics;              use Ricemath_Combinatorics;
with Ricemath_Combinatorics.Arithmetic;
with Ricemath_Combinatorics.Gray;
with Ricemath_Combinatorics.Necklace;
with Ricemath_Combinatorics.Permutation;

package body Doc_Example is

   function Img (Value : Natural) return String
   is (Ada.Strings.Fixed.Trim (Natural'Image (Value), Ada.Strings.Left));

   function Img (Value : U128) return String
   is (Ada.Strings.Fixed.Trim (U128'Image (Value), Ada.Strings.Left));

   function Img (Value : U64) return String
   is (Ada.Strings.Fixed.Trim (U64'Image (Value), Ada.Strings.Left));

   function Img (Items : Index_Array) return String is
      Text : String (1 .. 2 * Items'Length) := [others => ' '];
   begin
      for I in Items'Range loop
         Text (2 * (I - Items'First) + 1) := Img (Items (I)) (1);
      end loop;
      return Ada.Strings.Fixed.Trim (Text, Ada.Strings.Both);
   end Img;

   procedure Run (Say : not null access procedure (Line : String)) is
      Perm     : constant Index_Array := [2, 0, 3, 1];
      Inv      : Index_Array (0 .. 3) := [others => 0];
      Walk     : Index_Array := [0, 1, 2];
      Has_Next : Boolean;
      Done     : Unit_Result;
      Ranked   : U128_Result;
      Counted  : U128_Result;
      Bad      : Index_Array (0 .. 1) := [others => 0];
   begin
      Done := Arithmetic.Inverse (Perm, Inv);
      if Done.Ok then
         Say ("inverse: " & Img (Inv));
      end if;
      Say ("gray_encode(5): " & Img (Gray.Gray_Encode (5)));
      Counted := Necklace.Necklace_Count (4, 2);
      if Counted.Ok then
         Say ("necklace_count(4, 2): " & Img (Counted.Value));
      end if;
      Ranked := Permutation.Rank ([1, 0, 2]);
      if Ranked.Ok then
         Say ("rank([1, 0, 2]): " & Img (Ranked.Value));
      end if;
      Permutation.Next_Permutation (Walk, Has_Next);
      Say ("next_permutation: " & Img (Walk) & " " & Boolean'Image (Has_Next));
      Done := Arithmetic.Inverse ([0, 0], Bad);
      if not Done.Ok then
         Say ("error: " & Message (Done.Failure));
      end if;
   end Run;

end Doc_Example;
```

<!-- expected output of ada/examples/example.adb -->

```text
inverse: 1 3 0 2
gray_encode(5): 7
necklace_count(4, 2): 6
rank([1, 0, 2]): 2
next_permutation: 0 2 1 TRUE
error: p: must hold each of 0..n one time
```

The first five lines show success. The last line shows an error: `Inverse` gets a list that is not a permutation, and the result holds `Ok = False`. The function `Message` gives the text of the error.

## Functions

An array of indexes is an `Index_Array`. It starts at index 0. A function that writes an array takes a buffer that you own, and it never allocates. A result is a record with a field `Ok`. When `Ok` is True, read `Value` (or nothing, for a `Unit_Result`). When `Ok` is False, read `Failure`. The units are in the table of each function. A rank is a `U128` counted from 0. The examples below are blocks: put each one in a procedure with `with Ada.Text_IO;`, `with Ricemath_Combinatorics; use Ricemath_Combinatorics;` and a `with` line for the child package. Each value is printed with `'Image`, so a number has a space before it.

| Function | Package | Result |
| --- | --- | --- |
| [`Rank`](#rank) | `Permutation` | `U128_Result`: the rank |
| [`Unrank`](#unrank) | `Permutation` | `Unit_Result`: `Out_Buf` holds the permutation |
| [`Next_Permutation`](#next_permutation) | `Permutation` | `Has_Next` flag; `Items` changes |
| [`Inverse`](#inverse) | `Arithmetic` | `Unit_Result`: `Out_Buf` holds the inverse |
| [`Compose`](#compose) | `Arithmetic` | `Unit_Result`: `Out_Buf` holds `P (Q (I))` |
| [`Inversions`](#inversions) | `Arithmetic` | `U64_Result`: the number of inversions |
| [`Is_Even`](#is_even) | `Arithmetic` | `Boolean_Result`: even or odd |
| [`Cycle_Type`](#cycle_type) | `Arithmetic` | `Natural_Result`: the number of cycles |
| [`Order`](#order) | `Arithmetic` | `U128_Result`: the order |
| [`Combination_Rank`](#combination_rank) | `Combination` | `U128_Result`: the rank |
| [`Combination_Unrank`](#combination_unrank) | `Combination` | `Unit_Result`: `Out_Buf` holds the subset |
| [`Next_Combination`](#next_combination) | `Combination` | `Has_Next` flag; `Items` changes |
| [`Gray_Encode`](#gray_encode) | `Gray` | `U64`: the Gray code |
| [`Gray_Decode`](#gray_decode) | `Gray` | `U64`: the number |
| [`Set_Partition_Rank`](#set_partition_rank) | `Partition` | `U128_Result`: the rank |
| [`Set_Partition_Unrank`](#set_partition_unrank) | `Partition` | `Unit_Result`: `Out_Buf` holds the string |
| [`Next_Set_Partition`](#next_set_partition) | `Partition` | `Has_Next` flag; `Growth` changes |
| [`Next_Integer_Partition`](#next_integer_partition) | `Partition` | `Step_Result`: the new length |
| [`Least_Rotation`](#least_rotation) | `Necklace` | `Natural`: the start index |
| [`Next_Necklace`](#next_necklace) | `Necklace` | `Boolean_Result`: moved or not |
| [`Necklace_Count`](#necklace_count) | `Necklace` | `U128_Result`: the count |
| [`Bracelet_Count`](#bracelet_count) | `Necklace` | `U128_Result`: the count |
| [`Prufer_Encode`](#prufer_encode) | `Tree` | `Unit_Result`: `Out_Buf` holds the code |
| [`Prufer_Decode`](#prufer_decode) | `Tree` | `Unit_Result`: `Out_Buf` holds the edges |

Each package is a child of `Ricemath_Combinatorics`: write `Permutation.Rank` after `with Ricemath_Combinatorics.Permutation;` and `use Ricemath_Combinatorics;`.

### `Rank`

**In plain words:** Gives the position of a permutation in the dictionary order of all permutations. Use it to turn an arrangement of `0 .. n - 1` into one number.

**Call:** `Permutation.Rank (Items)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `Items` | `Index_Array` | index | The arrangement to number | Each of 0 .. n - 1 once; n at most 34 |

**Result:** A `U128_Result`. `Value` is the rank, counted from 0.

**Errors:** `Invalid_Input` named `permutation`: Items is not a permutation of `0 .. n - 1`, or n is above 34. Fix: pass each index one time.

**Example:**

```ada
declare
   R : constant U128_Result := Permutation.Rank ([2, 0, 1]);
begin
   if R.Ok then Ada.Text_IO.Put_Line (R.Value'Image); end if;
end;
```

It prints:

```text
 4
```

**Method:** It counts, for each item, how many smaller unused items remain, and combines these counts with factorial weights.

### `Unrank`

**In plain words:** Builds the permutation of `0 .. n - 1` that sits at a given position in dictionary order.

**Call:** `Permutation.Unrank (Rank, Out_Buf)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `Rank` | `U128` | position | The place in dictionary order, from 0 | Below n! |
| `Out_Buf` | `Index_Array` | index | Buffer that the function fills; its length is n | At most 34 items |

**Result:** A `Unit_Result`. `Out_Buf` holds the permutation.

**Errors:** `Invalid_Input` named `out`: Out_Buf has more than 34 items. `Invalid_Input` named `rank`: Rank is not below n!. Fix: use a shorter buffer or a smaller rank. On an error `Out_Buf` does not change.

**Example:**

```ada
declare
   Out_Buf : Index_Array (0 .. 2) := [others => 0];
   Done : constant Unit_Result := Permutation.Unrank (4, Out_Buf);
begin
   if Done.Ok then for V of Out_Buf loop Ada.Text_IO.Put (V'Image); end loop; Ada.Text_IO.New_Line; end if;
end;
```

It prints:

```text
 2 0 1
```

**Method:** It divides the rank by factorials, one position at a time, and picks the matching unused item.

### `Next_Permutation`

**In plain words:** Rearranges items into the next arrangement in dictionary order. Use it in a loop to visit every arrangement one time.

**Call:** `Permutation.Next_Permutation (Items, Has_Next)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `Items` | `Index_Array` | index | The arrangement to change | Equal items are allowed |
| `Has_Next` | `Boolean` | flag | Out: True when a next arrangement exists | None |

**Result:** `Has_Next` is True and `Items` holds the next arrangement. `Has_Next` is False and `Items` is sorted when it was the last one.

**Errors:** None. The procedure has no error case.

**Example:**

```ada
declare
   Items    : Index_Array := [1, 1, 2];
   Has_Next : Boolean;
begin
   Permutation.Next_Permutation (Items, Has_Next);
   for V of Items loop Ada.Text_IO.Put (V'Image); end loop; Ada.Text_IO.New_Line;
   Ada.Text_IO.Put_Line (Has_Next'Image);
end;
```

It prints:

```text
 1 2 1
TRUE
```

**Method:** Find the last place where an item is smaller than its right neighbour, swap it with the next larger item to its right, and reverse the tail.

### `Inverse`

**In plain words:** Writes the permutation that undoes `P`. Use it to go back from where each item went to where it came from.

**Call:** `Arithmetic.Inverse (P, Out_Buf)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `P` | `Index_Array` | index | The permutation | Each of 0 .. n - 1 once |
| `Out_Buf` | `Index_Array` | index | Buffer that the function fills | At least n items |

**Result:** A `Unit_Result`. `Out_Buf (P (I))` is `I`. Items after `P'Length` do not change.

**Errors:** `Invalid_Input` named `p`: P is not a permutation. `Length` named `out`: Out_Buf is too short. Fix: pass a real permutation and a buffer of n items. On an error `Out_Buf` does not change.

**Example:**

```ada
declare
   Out_Buf : Index_Array (0 .. 2) := [others => 0];
   Done    : constant Unit_Result :=
     Arithmetic.Inverse ([2, 0, 1], Out_Buf);
begin
   if Done.Ok then for V of Out_Buf loop Ada.Text_IO.Put (V'Image); end loop; Ada.Text_IO.New_Line; end if;
end;
```

It prints:

```text
 1 2 0
```

**Method:** For each position `I`, it writes `I` into the slot `P (I)`.

### `Compose`

**In plain words:** Combines two permutations of the same length into one: apply `Q`, then look up `P`. Use it to chain rearrangements.

**Call:** `Arithmetic.Compose (P, Q, Out_Buf)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `P` | `Index_Array` | index | The outer permutation | Each of 0 .. n - 1 once |
| `Q` | `Index_Array` | index | The inner permutation | Same length as P |
| `Out_Buf` | `Index_Array` | index | Buffer that the function fills | At least n items |

**Result:** A `Unit_Result`. `Out_Buf (I)` is `P (Q (I))`.

**Errors:** `Invalid_Input` named `p` or `q`: the input is not a permutation. `Length` named `q`: Q has another length than P. `Length` named `out`: Out_Buf is too short. Fix: pass two permutations of one length and a large buffer.

**Example:**

```ada
declare
   Out_Buf : Index_Array (0 .. 2) := [others => 0];
   Done    : constant Unit_Result :=
     Arithmetic.Compose ([2, 0, 1], [1, 0, 2], Out_Buf);
begin
   if Done.Ok then for V of Out_Buf loop Ada.Text_IO.Put (V'Image); end loop; Ada.Text_IO.New_Line; end if;
end;
```

It prints:

```text
 0 2 1
```

**Method:** One pass: for each `I`, it reads `Q (I)` and then `P (Q (I))`.

### `Inversions`

**In plain words:** Counts how many pairs of items are in the wrong order. Use it as a measure of how far a permutation is from sorted.

**Call:** `Arithmetic.Inversions (P)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `P` | `Index_Array` | index | The permutation | Each of 0 .. n - 1 once |

**Result:** A `U64_Result`. `Value` is the number of pairs `I < J` with `P (I) > P (J)`. The empty input gives 0.

**Errors:** `Invalid_Input` named `p`: P is not a permutation. `Overflow` named `inversions`: the count does not fit in `U64`. Fix: pass a real permutation.

**Example:**

```ada
declare
   R : constant U64_Result := Arithmetic.Inversions ([2, 0, 1]);
begin
   if R.Ok then Ada.Text_IO.Put_Line (R.Value'Image); end if;
end;
```

It prints:

```text
 2
```

**Method:** It compares every pair of items and counts the pairs that are out of order.

### `Is_Even`

**In plain words:** Tells whether a permutation is even or odd. Use it when a rule depends on the sign of a permutation.

**Call:** `Arithmetic.Is_Even (P)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `P` | `Index_Array` | index | The permutation | Each of 0 .. n - 1 once |

**Result:** A `Boolean_Result`. `Value` is True when the number of inversions is even. The empty input is even.

**Errors:** `Invalid_Input` named `p`: P is not a permutation. Fix: pass a real permutation.

**Example:**

```ada
declare
   R : constant Boolean_Result := Arithmetic.Is_Even ([1, 0, 2]);
begin
   if R.Ok then Ada.Text_IO.Put_Line (R.Value'Image); end if;
end;
```

It prints:

```text
FALSE
```

**Method:** It finds the cycles and checks the parity of the length minus the number of cycles.

### `Cycle_Type`

**In plain words:** Lists the lengths of the cycles of a permutation, longest first. Use it to see the shape of a permutation.

**Call:** `Arithmetic.Cycle_Type (P, Out_Buf)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `P` | `Index_Array` | index | The permutation | Each of 0 .. n - 1 once |
| `Out_Buf` | `Index_Array` | count | Buffer for the cycle lengths | At least as many items as cycles |

**Result:** A `Natural_Result`. `Value` is the number of cycles. The first `Value` items of `Out_Buf` hold the lengths, largest first. Fixed points have length 1.

**Errors:** `Invalid_Input` named `p`: P is not a permutation. `Length` named `out`: Out_Buf has fewer items than cycles. Fix: pass a buffer of n items.

**Example:**

```ada
declare
   Out_Buf : Index_Array (0 .. 2) := [others => 0];
   R       : constant Natural_Result :=
     Arithmetic.Cycle_Type ([1, 0, 2], Out_Buf);
begin
   if R.Ok then Ada.Text_IO.Put_Line (R.Value'Image); for V of Out_Buf loop Ada.Text_IO.Put (V'Image); end loop; Ada.Text_IO.New_Line; end if;
end;
```

It prints:

```text
 2
 2 1 0
```

**Method:** It follows each cycle from its smallest item, and sorts the lengths.

### `Order`

**In plain words:** Finds how many times you must repeat a permutation to get back the identity. Use it to find the period of a shuffle.

**Call:** `Arithmetic.Order (P)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `P` | `Index_Array` | index | The permutation | Each of 0 .. n - 1 once |

**Result:** A `U128_Result`. `Value` is the least common multiple of the cycle lengths. The empty input gives 1.

**Errors:** `Invalid_Input` named `p`: P is not a permutation. `Overflow` named `order`: the value does not fit in `U128`. Fix: pass a real permutation of at most 34 items.

**Example:**

```ada
declare
   R : constant U128_Result := Arithmetic.Order ([1, 2, 0, 4, 3]);
begin
   if R.Ok then Ada.Text_IO.Put_Line (R.Value'Image); end if;
end;
```

It prints:

```text
 6
```

**Method:** It takes the least common multiple of the cycle lengths, with checked multiplication.

### `Combination_Rank`

**In plain words:** Gives the position of a subset in the dictionary order of all subsets of the same size. Use it to turn a subset of `0 .. n - 1` into one number.

**Call:** `Combination.Combination_Rank (N, Items)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `N` | `Natural` | count | Size of the set `0 .. N - 1` | Each item below N |
| `Items` | `Index_Array` | index | The subset, in rising order | Strictly rising |

**Result:** A `U128_Result`. `Value` is the rank, counted from 0.

**Errors:** `Invalid_Input` named `items`: the items do not rise strictly, or one is not below N. `Overflow` named `combination`: a binomial number does not fit in `U128`. Fix: sort the items and keep them below N.

**Example:**

```ada
declare
   R : constant U128_Result :=
     Combination.Combination_Rank (4, [2, 3]);
begin
   if R.Ok then Ada.Text_IO.Put_Line (R.Value'Image); end if;
end;
```

It prints:

```text
 5
```

**Method:** It counts the subsets that come after `Items`, with binomial coefficients, and subtracts from the total.

### `Combination_Unrank`

**In plain words:** Builds the subset of `0 .. n - 1` that sits at a given position in dictionary order. The size of the subset is the length of `Out_Buf`.

**Call:** `Combination.Combination_Unrank (N, Rank, Out_Buf)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `N` | `Natural` | count | Size of the set `0 .. N - 1` | None |
| `Rank` | `U128` | position | The place in dictionary order, from 0 | Below C (n, k) |
| `Out_Buf` | `Index_Array` | index | Buffer that the function fills; its length is k | At most N items |

**Result:** A `Unit_Result`. `Out_Buf` holds the subset in rising order.

**Errors:** `Invalid_Input` named `out`: Out_Buf is longer than N. `Invalid_Input` named `rank`: Rank is not below C (n, k). `Overflow` named `combination`: a binomial number does not fit in `U128`. Fix: use a smaller k or rank.

**Example:**

```ada
declare
   Out_Buf : Index_Array (0 .. 1) := [others => 0];
   Done    : constant Unit_Result :=
     Combination.Combination_Unrank (4, 5, Out_Buf);
begin
   if Done.Ok then for V of Out_Buf loop Ada.Text_IO.Put (V'Image); end loop; Ada.Text_IO.New_Line; end if;
end;
```

It prints:

```text
 2 3
```

**Method:** For each position, it skips blocks of subsets by their binomial size until the rank fits.

### `Next_Combination`

**In plain words:** Changes a subset into the next subset of the same size in dictionary order. Use it in a loop to visit every subset one time.

**Call:** `Combination.Next_Combination (N, Items, Has_Next)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `N` | `Natural` | count | Size of the set `0 .. N - 1` | None |
| `Items` | `Index_Array` | index | The subset, in rising order | Strictly rising, below N |
| `Has_Next` | `Boolean` | flag | Out: True when a next subset exists | None |

**Result:** `Has_Next` is True and `Items` holds the next subset. At the last subset `Has_Next` is False and `Items` holds `0, 1, ...`. When `Items` is not a valid subset, `Has_Next` is False and `Items` does not change.

**Errors:** None. The procedure has no error case.

**Example:**

```ada
declare
   Items    : Index_Array := [0, 3];
   Has_Next : Boolean;
begin
   Combination.Next_Combination (4, Items, Has_Next);
   for V of Items loop Ada.Text_IO.Put (V'Image); end loop; Ada.Text_IO.New_Line;
   Ada.Text_IO.Put_Line (Has_Next'Image);
end;
```

It prints:

```text
 1 2
TRUE
```

**Method:** It finds the rightmost item that can grow, raises it by one, and refills the items after it with the smallest rising run.

### `Gray_Encode`

**In plain words:** Turns a number into its Gray code. In a Gray code, two neighbouring numbers differ in exactly one bit.

**Call:** `Gray.Gray_Encode (Value)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `Value` | `U64` | number | The number to encode | Any 64-bit value |

**Result:** A `U64`: the Gray code.

**Errors:** None. The function has no error case.

**Example:**

```ada
declare
   Code : constant U64 := Gray.Gray_Encode (3);
begin
   Ada.Text_IO.Put_Line (Code'Image);
end;
```

It prints:

```text
 2
```

**Method:** It computes `Value xor (Value / 2)`: the number XOR the number shifted right by one bit.

### `Gray_Decode`

**In plain words:** Turns a Gray code back into the number it stands for.

**Call:** `Gray.Gray_Decode (Code)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `Code` | `U64` | number | The Gray code | Any 64-bit value |

**Result:** A `U64`: the number whose Gray code is `Code`.

**Errors:** None. The function has no error case.

**Example:**

```ada
declare
   Value : constant U64 := Gray.Gray_Decode (2);
begin
   Ada.Text_IO.Put_Line (Value'Image);
end;
```

It prints:

```text
 3
```

**Method:** It folds the code with XOR and right shifts of 1, 2, 4, 8, 16 and 32 bits.

### `Set_Partition_Rank`

**In plain words:** Gives the position of a way to split a set into groups, in dictionary order. The split is a restricted growth string: the first item is 0, and each next item is at most one above the largest item before it.

**Call:** `Partition.Set_Partition_Rank (Growth)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `Growth` | `Index_Array` | group | The restricted growth string | At most 25 items |

**Result:** A `U128_Result`. `Value` is the rank, counted from 0. The empty string has rank 0.

**Errors:** `Invalid_Input` named `growth`: the string is not valid, or it has more than 25 items. Fix: start with 0 and raise by at most 1.

**Example:**

```ada
declare
   R : constant U128_Result := Partition.Set_Partition_Rank ([0, 1, 0]);
begin
   if R.Ok then Ada.Text_IO.Put_Line (R.Value'Image); end if;
end;
```

It prints:

```text
 2
```

**Method:** It builds a table of how many completions each prefix has, and adds up the skipped blocks.

### `Set_Partition_Unrank`

**In plain words:** Builds the restricted growth string at a given position in dictionary order. It writes one way to split a set into groups.

**Call:** `Partition.Set_Partition_Unrank (Rank, Out_Buf)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `Rank` | `U128` | position | The place in dictionary order, from 0 | Below the number of set partitions |
| `Out_Buf` | `Index_Array` | group | Buffer that the function fills; its length is the set size | At most 25 items |

**Result:** A `Unit_Result`. `Out_Buf` holds the string.

**Errors:** `Invalid_Input` named `out`: Out_Buf has more than 25 items. `Invalid_Input` named `rank`: Rank is too large. Fix: use a shorter buffer or a smaller rank. On an error `Out_Buf` does not change.

**Example:**

```ada
declare
   Out_Buf : Index_Array (0 .. 2) := [others => 0];
   Done    : constant Unit_Result :=
     Partition.Set_Partition_Unrank (2, Out_Buf);
begin
   if Done.Ok then for V of Out_Buf loop Ada.Text_IO.Put (V'Image); end loop; Ada.Text_IO.New_Line; end if;
end;
```

It prints:

```text
 0 1 0
```

**Method:** At each position, it uses the table of completions to choose the smallest group number whose block holds the rank.

### `Next_Set_Partition`

**In plain words:** Changes a restricted growth string into the next one in dictionary order. Use it in a loop to visit every way to split a set.

**Call:** `Partition.Next_Set_Partition (Growth, Has_Next)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `Growth` | `Index_Array` | group | The restricted growth string | At most 25 items |
| `Has_Next` | `Boolean` | flag | Out: True when a next string exists | None |

**Result:** `Has_Next` is True and `Growth` holds the next string. At the last string `Has_Next` is False and `Growth` is all zeros. An invalid or too long string gives False and does not change.

**Errors:** None. The procedure has no error case.

**Example:**

```ada
declare
   Growth   : Index_Array := [0, 0, 1];
   Has_Next : Boolean;
begin
   Partition.Next_Set_Partition (Growth, Has_Next);
   for V of Growth loop Ada.Text_IO.Put (V'Image); end loop; Ada.Text_IO.New_Line;
   Ada.Text_IO.Put_Line (Has_Next'Image);
end;
```

It prints:

```text
 0 1 0
TRUE
```

**Method:** It finds the rightmost item that can grow, raises it by one, and sets the items after it to 0.

### `Next_Integer_Partition`

**In plain words:** Changes a list of parts that add up to `n` into the next one, from largest to smallest in dictionary order. Use it in a loop to visit every way to write `n` as a sum.

**Call:** `Partition.Next_Integer_Partition (Parts, Len)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `Parts` | `Index_Array` | part | Buffer with the parts; the first Len items are active | Positive, not rising |
| `Len` | `Natural` | count | Number of active parts | At most Parts'Length |

**Result:** A `Partition.Step_Result`. `Has_Next` is True and `Length` is the new active length. `Has_Next` is False when all parts are 1 or Len is 0.

**Errors:** `Length` named `parts`: Len is above `Parts'Length`, or the next partition needs more space. `Invalid_Input` named `parts`: a part is 0, or the parts rise. Fix: pass a valid prefix and a large buffer. On an error `Parts` does not change.

**Example:**

```ada
declare
   Parts : Index_Array := [4, 0, 0, 0];
   R     : constant Partition.Step_Result :=
     Partition.Next_Integer_Partition (Parts, 1);
begin
   if R.Ok then Ada.Text_IO.Put_Line (R.Length'Image); for V of Parts loop Ada.Text_IO.Put (V'Image); end loop; Ada.Text_IO.New_Line; end if;
end;
```

It prints:

```text
 2
 3 1 0 0
```

**Method:** It lowers the last part that is above 1 by one, and refills the tail with the largest allowed parts.

### `Least_Rotation`

**In plain words:** Finds where the smallest rotation of a list starts. Use it to give each necklace one standard form.

**Call:** `Necklace.Least_Rotation (Items)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `Items` | `Index_Array` | symbol | The ring, as a list | None |

**Result:** A `Natural`: the start index of the least rotation. On a tie it is the first one. The empty input gives 0.

**Errors:** None. The function has no error case.

**Example:**

```ada
declare
   Start : constant Natural := Necklace.Least_Rotation ([1, 0, 1, 0]);
begin
   Ada.Text_IO.Put_Line (Start'Image);
end;
```

It prints:

```text
 1
```

**Method:** It keeps two candidate starts and compares the rotations from them, to drop one candidate at each mismatch.

### `Next_Necklace`

**In plain words:** Steps to the next necklace in dictionary order. A necklace is a ring of symbols, written from its smallest rotation.

**Call:** `Necklace.Next_Necklace (K, Items, Result)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `K` | `Natural` | count | Number of symbols; the symbols are `0 .. K - 1` | At least 1 |
| `Items` | `Index_Array` | symbol | The necklace, from its least rotation | Each symbol below K |
| `Result` | `Boolean_Result` | flag | Out: the outcome | None |

**Result:** `Result.Value` is True and `Items` holds the next necklace. At the last necklace `Result.Value` is False and `Items` is all zeros.

**Errors:** `Invalid_Input` named `k`: K is 0. `Invalid_Input` named `items`: a symbol is not below K, or Items is not a least rotation. Fix: pass a valid necklace.

**Example:**

```ada
declare
   Items : Index_Array := [0, 0, 0];
   R     : Boolean_Result;
begin
   Necklace.Next_Necklace (2, Items, R);
   if R.Ok then for V of Items loop Ada.Text_IO.Put (V'Image); end loop; Ada.Text_IO.New_Line; Ada.Text_IO.Put_Line (R.Value'Image); end if;
end;
```

It prints:

```text
 0 0 1
TRUE
```

**Method:** It raises the last symbol that can grow, repeats the prefix over the rest, and tries again until the result is a necklace.

### `Necklace_Count`

**In plain words:** Counts the necklaces of length `n` that use `k` symbols, when turning a necklace does not make a new one.

**Call:** `Necklace.Necklace_Count (N, K)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `N` | `Natural` | count | Number of beads | Below 256 |
| `K` | `Natural` | count | Number of symbols | At least 1 |

**Result:** A `U128_Result`. `Value` is the count. The empty ring counts as one.

**Errors:** `Invalid_Input` named `k`: K is 0. `Overflow` named `necklace_count`: N is 256 or more, or the value does not fit in `U128`. Fix: use a smaller N or K.

**Example:**

```ada
declare
   R : constant U128_Result := Necklace.Necklace_Count (6, 2);
begin
   if R.Ok then Ada.Text_IO.Put_Line (R.Value'Image); end if;
end;
```

It prints:

```text
 14
```

**Method:** It sums `phi (d) * k ** (n / d)` over the divisors `d` of `n` and divides by `n`, with exact arithmetic.

### `Bracelet_Count`

**In plain words:** Counts the bracelets of length `n` that use `k` symbols. A bracelet is a necklace that you may also flip over.

**Call:** `Necklace.Bracelet_Count (N, K)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `N` | `Natural` | count | Number of beads | Below 256 |
| `K` | `Natural` | count | Number of symbols | At least 1 |

**Result:** A `U128_Result`. `Value` is the count. The empty ring counts as one.

**Errors:** `Invalid_Input` named `k`: K is 0. `Overflow` named `bracelet_count`: N is 256 or more, or the value does not fit in `U128`. Fix: use a smaller N or K.

**Example:**

```ada
declare
   R : constant U128_Result := Necklace.Bracelet_Count (6, 2);
begin
   if R.Ok then Ada.Text_IO.Put_Line (R.Value'Image); end if;
end;
```

It prints:

```text
 13
```

**Method:** It uses the divisor sum of Burnside plus the terms for the `n` reflections, and divides by `2 n`.

### `Prufer_Encode`

**In plain words:** Turns a labelled tree into a short list of numbers, its Pruefer code. Use it to store or number trees.

**Call:** `Tree.Prufer_Encode (N, Edges, Work, Out_Buf)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `N` | `Natural` | vertex | Number of vertices | At least 2 |
| `Edges` | `Index_Array` | vertex | Flat list of N - 1 edge pairs | Endpoints below N; a tree |
| `Work` | `Index_Array` | slot | Scratch space | At least N items |
| `Out_Buf` | `Index_Array` | vertex | Buffer for the code | At least N - 2 items |

**Result:** A `Unit_Result`. `Out_Buf` holds the code of N - 2 numbers. Items after the code do not change.

**Errors:** `Invalid_Input` named `n`: N is below 2. `Invalid_Input` named `edges`: an endpoint is out of range, or the edges have a loop, a cycle or a repeated edge. `Length` named `edges`, `work` or `out`: a wrong edge count or a short buffer. Fix: pass a real tree and large buffers. On an error `Out_Buf` does not change.

**Example:**

```ada
declare
   Work    : Index_Array (0 .. 3) := [others => 0];
   Out_Buf : Index_Array (0 .. 1) := [others => 0];
   Done    : constant Unit_Result :=
     Tree.Prufer_Encode (4, [0, 1, 1, 2, 1, 3], Work, Out_Buf);
begin
   if Done.Ok then for V of Out_Buf loop Ada.Text_IO.Put (V'Image); end loop; Ada.Text_IO.New_Line; end if;
end;
```

It prints:

```text
 1 1
```

**Method:** It removes the smallest leaf `N - 2` times and writes down the neighbour of each leaf.

### `Prufer_Decode`

**In plain words:** Turns a Pruefer code back into the edges of the labelled tree that it describes.

**Call:** `Tree.Prufer_Decode (Code, Work, Out_Buf)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `Code` | `Index_Array` | vertex | The Pruefer code | Each entry in 0 .. Code'Length + 1 |
| `Work` | `Index_Array` | slot | Scratch space | At least Code'Length + 2 items |
| `Out_Buf` | `Index_Array` | vertex | Buffer for the flat edge pairs | At least 2 * (Code'Length + 1) items |

**Result:** A `Unit_Result`. `Out_Buf` holds the edge pairs of a tree on `Code'Length + 2` vertices. The empty code gives the edge `0 1`.

**Errors:** `Invalid_Input` named `code`: an entry is out of range. `Length` named `work` or `out`: a buffer is short. Fix: use entries in range and large buffers. On an error `Out_Buf` does not change.

**Example:**

```ada
declare
   Work    : Index_Array (0 .. 3) := [others => 0];
   Out_Buf : Index_Array (0 .. 5) := [others => 0];
   Done    : constant Unit_Result :=
     Tree.Prufer_Decode ([1, 1], Work, Out_Buf);
begin
   if Done.Ok then for V of Out_Buf loop Ada.Text_IO.Put (V'Image); end loop; Ada.Text_IO.New_Line; end if;
end;
```

It prints:

```text
 0 1 2 1 1 3
```

**Method:** It counts how often each vertex occurs, then takes the smallest leaf at each step, joins it to the next code entry, and joins the last two vertices.

## Errors

An error is a value of the type `Error` in the field `Failure` of a result. It has 4 kinds. The function `Message` gives the same text as the Rust `Display`.

| Kind | Fields | Text of `Message` |
| --- | --- | --- |
| `Invalid_Input` | `Name`, `Reason` | `<name>: <reason>` |
| `Length` | `Arg_Name`, `Expected`, `Found` | `<name>: length <found>, expected <expected>` |
| `Overflow` | `Function_Name` | `<function>: the value does not fit` |
| `Write` | none | `the writer reported an error` |

Read the text of a field with `Image`. An error leaves the output buffer unchanged, unless the function says otherwise.

## Number types

| Type | Meaning |
| --- | --- |
| `Natural` | A count or an index. |
| `Index_Array` | An array of `Natural` that starts at 0. |
| `U64` | An unsigned 64-bit number (`mod 2**64`). |
| `U128` | An unsigned 128-bit number (`mod 2**128`). A rank or a count. |
| `Text` | A text of at most 64 characters, for names in errors. |

## Accuracy

All results are exact whole numbers. The library uses no floating-point numbers for its results. When a value does not fit in its type, the function returns an `Overflow` error and never a wrong number. The Ada tests replay the same fixture rows as the Rust tests, and a value must equal the fixture.

## Release notes

- 0.1.0: first version. It has the 24 functions of the Rust library, the example of this page and the Alire manifest. It is not published.

## Help

- Read [the function guide](pages/functions.md) for plain words on each function.
- Write to `info@ricemath.com` for a question or a fault report.
- Website: <https://ricemath.com/combinatorics>.

## Technical notes

- The Ada code follows the Rust code in `src/`. The units are `Ricemath_Combinatorics.Arithmetic`, `.Combination`, `.Gray`, `.Necklace`, `.Partition`, `.Permutation` and `.Tree`.
- The code is Ada 2022. It builds with warnings as errors, and the proof tool `gnatprove` checks the root package at level 2, mode silver.
- The checks are in `tools/gate.sh`: `gprbuild`, `gnatformat --check`, `gnatcheck`, `gnatprove` and the AUnit tests.
- The test `Docs_Test` checks that each public function of the 7 packages has a section on this page with all the parts. The test `Example_Test` checks the example. A changed output line fails the test, and the message names the line.
- The test `Alire_Test` reads `ada/alire.toml`. The description has at most 72 characters and each tag has at most 15.

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-combinatorics/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-combinatorics/blob/main/LICENSE-APACHE), at your option.

<!-- user-page -->
