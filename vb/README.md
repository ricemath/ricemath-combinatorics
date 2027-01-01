# ricemath-combinatorics for Visual Basic

**Languages:** [Rust](https://github.com/ricemath/ricemath-combinatorics/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-combinatorics/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-combinatorics/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-combinatorics/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-combinatorics/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/perl.md) | [Java](https://github.com/ricemath/ricemath-combinatorics/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/ada.md) | [Kotlin](https://github.com/ricemath/ricemath-combinatorics/blob/main/kotlin/README.md) | [Fortran](https://github.com/ricemath/ricemath-combinatorics/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-combinatorics/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/matlab.md) | [C# and .NET](https://github.com/ricemath/ricemath-combinatorics/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/excel.md) | [PHP](https://github.com/ricemath/ricemath-combinatorics/blob/main/php/README.md) | [Swift](https://github.com/ricemath/ricemath-combinatorics/blob/main/swift/README.md) | [Visual Basic](https://github.com/ricemath/ricemath-combinatorics/blob/main/vb/README.md) | [Blood](https://github.com/ricemath/ricemath-combinatorics/blob/main/blood/README.md)

This library numbers, lists and counts small collections of objects, such as
orderings, subsets, ways to split a set, rings of beads and trees. It uses exact
whole numbers. A Visual Basic program calls the assembly `RiceMath.Combinatorics`
of the [C# and .NET](https://github.com/ricemath/ricemath-combinatorics/blob/main/csharp/README.md) page.
The assembly calls the C library. This page is for VB.NET with .NET 10 or newer.
VBA in Office is not covered. For Excel, see the
[Excel](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/excel.md) page.

## Install

Install the .NET 10 SDK, Rust and Cargo. Add the C# package with `dotnet add package RiceMath.Combinatorics`.

If the registry does not have this version, build it from the full source checkout. These commands need no network.

```sh
cargo build --offline --locked --release -p ricemath-combinatorics-capi
dotnet restore csharp/src/RiceMath.Combinatorics.csproj --source /nonexistent
dotnet build csharp/src/RiceMath.Combinatorics.csproj --no-restore
```

Add a project reference to `csharp/src/RiceMath.Combinatorics.csproj` in your
`.vbproj` file:

```xml
<ItemGroup>
  <ProjectReference Include="csharp/src/RiceMath.Combinatorics.csproj" />
</ItemGroup>
```

Set the environment variable `RICEMATH_COMBINATORICS_LIB` to the full path of the
C library that you built. The file is `libricemath_combinatorics_capi.so` on Linux,
`libricemath_combinatorics_capi.dylib` on macOS and
`ricemath_combinatorics_capi.dll` on Windows. The process must be 64-bit.

## Complete example

```vb
Imports System
Imports RiceMath.Combinatorics

Module Example
    Sub Main()
        Dim p As ULong() = {2UL, 0UL, 1UL}
        Console.WriteLine("rank = " & Combinatorics.PermutationRank(p).ToString())
        Console.WriteLine("inverse = " & String.Join(",", Combinatorics.Inverse(p)))
        Try
            Combinatorics.PermutationRank({0UL, 0UL})
        Catch ex As CombinatoricsException
            Console.WriteLine(ex.Kind.ToString() & ": " & ex.ArgumentName)
        End Try
    End Sub
End Module
```

Output:

```text
rank = 4
inverse = 1,2,0
InvalidInput: permutation
```

## Inputs and results

All labels, lengths, counts and ranks are dimensionless whole numbers. Positions
and ranks start at zero. A list is an array of `ULong` and a result list is a
new array of `ULong`. Each call copies its inputs. Permutations have at most 34
labels. Set partitions have at most 25 labels.

Ranks and counts use the structure `U128`. Its value is `Hi * 2 ^ 64 + Lo`. Use
`U128.From(BigInteger)` to make a rank, `Value` to read a `BigInteger`, and
`ToString()` for decimal text. This library has no result with a standard
deviation and no `Single` form.

## Errors

A rejected call throws `CombinatoricsException`. Catch it with `Catch ex As CombinatoricsException`.
`ex.Kind` is the enumeration `ErrorKind`: `InvalidInput`, `Length`, `Overflow`,
`NullPointer` or `Internal`. `ex.ArgumentName` is the name of the input that was
rejected. `ex.Reason` is the rule that the input broke. `ex.Message` has all three.

## Functions

A permutation contains each label from zero through n - 1 once. A subset has
strictly rising labels below n. A restricted growth string starts at zero.
Each later label is at most one plus the largest earlier label.
See the [function guide](../docs/pages/functions.md) for drawings and examples.
All inputs and results have no physical unit.

| Method and inputs | Result |
|---|---|
| `PermutationRank(p)` | Lexicographic permutation rank as `U128` |
| `PermutationUnrank(rank, n)` | Permutation of n labels at that rank |
| `Inverse(p)` | Inverse permutation: result(p(i)) = i |
| `Compose(p, q)` | Permutation with entries p(q(i)); lengths must match |
| `Inversions(p)` | Number of pairs i before j with p(i) greater than p(j), as `ULong` |
| `IsEven(p)` | Whether the permutation has an even inversion count |
| `CycleType(p)` | Cycle lengths, largest first |
| `Order(p)` | Least positive power that gives the identity, as `U128` |
| `CombinationRank(n, items)` | Rank of an increasing subset of 0 through n - 1, as `U128` |
| `CombinationUnrank(n, rank, k)` | Subset with k items at that rank |
| `NextCombination(n, items)` | Next increasing subset, or `Nothing` at the end |
| `GrayEncode(value)` | Binary Gray code of a 64-bit value |
| `GrayDecode(code)` | Original 64-bit value |
| `SetPartitionRank(growth)` | Rank of a restricted growth string, as `U128` |
| `SetPartitionUnrank(rank, n)` | Growth string with n labels at that rank |
| `NextSetPartition(growth)` | Next restricted growth string, or `Nothing` at the end |
| `NextIntegerPartition(parts)` | Next descending positive integer partition, or `Nothing` at the end |
| `LeastRotation(items)` | Start of the least rotation; zero for an empty list |
| `NextPermutation(items)` | Next lexicographic permutation, or `Nothing` at the end |
| `NextNecklace(k, items)` | Next necklace over positive alphabet size k, or `Nothing` at the end |
| `NecklaceCount(n, k)` | Number of necklaces of length n over k symbols, as `U128` |
| `BraceletCount(n, k)` | Number of bracelets of length n over k symbols, as `U128` |
| `PruferEncode(n, edges)` | Pruefer code; edges are a flat list of n - 1 vertex pairs, with n at least 2 |
| `PruferDecode(code)` | Flat list of tree edges on code.Length + 2 vertices |

Successor methods return `Nothing` at the end and leave the input unchanged.

## Release notes

The first Visual Basic page and tests. They use the C# assembly and its 24 functions.

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-combinatorics/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-combinatorics/blob/main/LICENSE-APACHE), at your option.

<!-- user-page -->
