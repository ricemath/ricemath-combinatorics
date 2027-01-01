# ricemath-combinatorics for C# and .NET

**Languages:** [Rust](https://github.com/ricemath/ricemath-combinatorics/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-combinatorics/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-combinatorics/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-combinatorics/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-combinatorics/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/perl.md) | [Java](https://github.com/ricemath/ricemath-combinatorics/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/ada.md) | [Kotlin](https://github.com/ricemath/ricemath-combinatorics/blob/main/kotlin/README.md) | [Fortran](https://github.com/ricemath/ricemath-combinatorics/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-combinatorics/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/matlab.md) | [C# and .NET](https://github.com/ricemath/ricemath-combinatorics/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/excel.md) | [PHP](https://github.com/ricemath/ricemath-combinatorics/blob/main/php/README.md) | [Swift](https://github.com/ricemath/ricemath-combinatorics/blob/main/swift/README.md) | [Visual Basic](https://github.com/ricemath/ricemath-combinatorics/blob/main/vb/README.md) | [Blood](https://github.com/ricemath/ricemath-combinatorics/blob/main/blood/README.md)

This library numbers, lists and counts small collections of objects, such as
orderings, subsets, ways to split a set, rings of beads and trees. It uses exact
whole numbers. The assembly `RiceMath.Combinatorics` calls the C library through
source-generated P/Invoke (`LibraryImport`). It targets `net10.0` and has no
third-party package. You can call it from C#, F# and Visual Basic.

## Install

Install the .NET 10 SDK, Rust and Cargo. Then add the package with this command:

```sh
dotnet add package RiceMath.Combinatorics
```

If the registry does not have this version, build it from the source. Use the
full source checkout. These commands need no network.

```sh
cargo build --release -p ricemath-combinatorics-capi
dotnet build csharp/src/RiceMath.Combinatorics.csproj
dotnet add reference csharp/src/RiceMath.Combinatorics.csproj
```

Run `dotnet add reference` in the folder of your own project. For an offline
build, use these commands instead of the first and second command:

```sh
cargo build --offline --locked --release -p ricemath-combinatorics-capi
dotnet restore csharp/src/RiceMath.Combinatorics.csproj --source /nonexistent
dotnet build csharp/src/RiceMath.Combinatorics.csproj --no-restore
```

Set the environment variable `RICEMATH_COMBINATORICS_LIB` to the full path of the
C library that you built. The assembly finds the C library in this order:

1. The file named by the environment variable `RICEMATH_COMBINATORICS_LIB`.
2. The library of the package, in `runtimes/<platform>/native/` next to your program.
3. The system search path.

When none works, the error message names `RICEMATH_COMBINATORICS_LIB` and the
expected file name. The file is `libricemath_combinatorics_capi.so` on Linux,
`libricemath_combinatorics_capi.dylib` on macOS and
`ricemath_combinatorics_capi.dll` on Windows. The process must be 64-bit.

### From NuGet

The package is built and tested by `csharp/pack.sh` and the workflow `nuget.yml`.
Use this command to install it:

```sh
dotnet add package RiceMath.Combinatorics
```

The package holds the C library in `runtimes/<rid>/native/` for these platforms:

- `linux-x64`
- `linux-arm64`
- `osx-x64`
- `osx-arm64`
- `win-x64`

The platform `win-arm64` is not built: no workflow builds the C library for it. On that platform, set
`RICEMATH_COMBINATORICS_LIB` to a library that you build yourself.

## Complete example

```csharp
using RiceMath.Combinatorics;

ulong[] p = [2, 0, 1];
Console.WriteLine("rank = " + Combinatorics.PermutationRank(p));
Console.WriteLine("inverse = " + string.Join(",", Combinatorics.Inverse(p)));
try
{
    Combinatorics.PermutationRank([0, 0]);
}
catch (CombinatoricsException error)
{
    Console.WriteLine(error.Kind + ": " + error.ArgumentName);
}
```

Output:

```text
rank = 4
inverse = 1,2,0
InvalidInput: permutation
```

The same call in F#:

```fsharp
open RiceMath.Combinatorics

let rank = Combinatorics.PermutationRank([| 2UL; 0UL; 1UL |])
printfn "rank = %O" rank
```

The same call in Visual Basic:

```vb
Imports RiceMath.Combinatorics

Module Example
    Sub Main()
        Dim p As ULong() = {2UL, 0UL, 1UL}
        Console.WriteLine("rank = " & Combinatorics.PermutationRank(p).ToString())
    End Sub
End Module
```

## Inputs and results

All labels, lengths, counts and ranks are dimensionless whole numbers. Positions
and ranks start at zero. A list is a `ReadOnlySpan<ulong>` and a result list is a
new `ulong[]`. Each call copies its inputs. Calls from separate threads are safe.
Permutations have at most 34 labels. Set partitions have at most 25 labels.

Ranks and counts use the `readonly record struct U128(ulong Lo, ulong Hi)`. Its
value is `Hi * 2^64 + Lo`. Use `U128.From(BigInteger)` to make a rank, `Value` to
read a `BigInteger`, and `ToString()` for decimal text. The C library has no
floating-point form, so there is no `float` overload.

## Errors

A rejected call throws `CombinatoricsException`. No numeric status returns to the
caller. `Kind` is the enum `ErrorKind`: `InvalidInput`, `Length`, `Overflow`,
`NullPointer` or `Internal`. `ArgumentName` and `Reason` hold the name and the
rule from the C error detail. `Message` has all three. The process does not stop.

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
| `Inverse(p)` | Inverse permutation: result[p[i]] = i |
| `Compose(p, q)` | Permutation with entries p[q[i]]; lengths must match |
| `Inversions(p)` | Number of pairs i before j with p[i] greater than p[j], as `ulong` |
| `IsEven(p)` | Whether the permutation has an even inversion count |
| `CycleType(p)` | Cycle lengths, largest first |
| `Order(p)` | Least positive power that gives the identity, as `U128` |
| `CombinationRank(n, items)` | Rank of an increasing subset of 0 through n - 1, as `U128` |
| `CombinationUnrank(n, rank, k)` | Subset with k items at that rank |
| `NextCombination(n, items)` | Next increasing subset, or `null` at the end |
| `GrayEncode(value)` | Binary Gray code of a 64-bit value |
| `GrayDecode(code)` | Original 64-bit value |
| `SetPartitionRank(growth)` | Rank of a restricted growth string, as `U128` |
| `SetPartitionUnrank(rank, n)` | Growth string with n labels at that rank |
| `NextSetPartition(growth)` | Next restricted growth string, or `null` at the end |
| `NextIntegerPartition(parts)` | Next descending positive integer partition, or `null` at the end |
| `LeastRotation(items)` | Start of the least rotation; zero for an empty list |
| `NextPermutation(items)` | Next lexicographic permutation, or `null` at the end |
| `NextNecklace(k, items)` | Next necklace over positive alphabet size k, or `null` at the end |
| `NecklaceCount(n, k)` | Number of necklaces of length n over k symbols, as `U128` |
| `BraceletCount(n, k)` | Number of bracelets of length n over k symbols, as `U128` |
| `PruferEncode(n, edges)` | Pruefer code; edges are a flat list of n - 1 vertex pairs, with n at least 2 |
| `PruferDecode(code)` | Flat list of tree edges on code.Length + 2 vertices |

Successor methods return `null` at the end and leave the input unchanged.

### Functions that cannot be called

None. All 24 functions in the C header have C# methods. The header has no
floating-point variants and no callbacks, so no delegate is needed.

## Release notes

The first C# binding includes all 24 C functions, exact fixture replay,
structured errors, a loader and tests with four threads. It targets `net10.0`.

[C# source](https://github.com/ricemath/ricemath-combinatorics/tree/main/csharp)

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-combinatorics/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-combinatorics/blob/main/LICENSE-APACHE), at your option.

<!-- user-page -->
