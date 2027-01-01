# ricemath-combinatorics for Swift

**Languages:** [Rust](https://github.com/ricemath/ricemath-combinatorics/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-combinatorics/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-combinatorics/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-combinatorics/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-combinatorics/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/perl.md) | [Java](https://github.com/ricemath/ricemath-combinatorics/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/ada.md) | [Kotlin](https://github.com/ricemath/ricemath-combinatorics/blob/main/kotlin/README.md) | [Fortran](https://github.com/ricemath/ricemath-combinatorics/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-combinatorics/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/matlab.md) | [C# and .NET](https://github.com/ricemath/ricemath-combinatorics/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/excel.md) | [PHP](https://github.com/ricemath/ricemath-combinatorics/blob/main/php/README.md) | [Swift](https://github.com/ricemath/ricemath-combinatorics/blob/main/swift/README.md) | [Visual Basic](https://github.com/ricemath/ricemath-combinatorics/blob/main/vb/README.md) | [Blood](https://github.com/ricemath/ricemath-combinatorics/blob/main/blood/README.md)

This library numbers, lists and counts small collections of objects, such as
orderings, subsets, ways to split a set, rings of beads and trees. It uses exact
whole numbers. The Swift package is a thin layer over the C library of this
project. It has throwing functions, default arguments and results with field
names. It does no calculation of its own. This release is for Swift 6 on Linux.
The parts for iPhone and Mac are not in this release.

## Install

The package is not on a package index. Build the C library with Cargo, then use
a path dependency on the `swift/` folder of the source checkout. Install Swift 6
or later, Rust and Cargo. These commands need no network.

```sh
cargo build --release --offline --locked -p ricemath-combinatorics-capi
```

Add the package to the `Package.swift` of your program. Replace the path with the
path of your checkout:

```swift
dependencies: [
    .package(path: "../ricemath-combinatorics/swift"),
],
targets: [
    .executableTarget(name: "MyProgram", dependencies: [
        .product(name: "RiceMathCombinatorics", package: "swift"),
    ]),
]
```

When you build and run, tell the linker where the C library is. The file is
`libricemath_combinatorics_capi.so` in `target/release`:

```sh
swift build -Xlinker -L -Xlinker "$PWD/ricemath-combinatorics/target/release" \
  -Xlinker -rpath -Xlinker "$PWD/ricemath-combinatorics/target/release"
```

## Complete example

Save this as `main.swift` in an executable target.

```swift
import RiceMathCombinatorics

do {
    let p = [2, 0, 1]
    print("rank = \(try Combinatorics.permutationRank(p))")
    print("inverse = \(try Combinatorics.inverse(p))")
    print("necklaces = \(try Combinatorics.necklaceCount(length: 4))")
    _ = try Combinatorics.permutationRank([0, 0])
} catch let error as CombinatoricsError {
    print("\(error.kind): \(error.name)")
}
```

Output:

```text
rank = 4
inverse = [1, 2, 0]
necklaces = 6
invalidInput: permutation
```

## Inputs and results

All labels, lengths, counts and ranks are dimensionless integers. Positions and
ranks start at zero. Lists use `[Int]`. Each call copies its inputs and returns
new arrays. A function that can reach the end of a list returns `nil` at the
end, so its type ends with `?`.

A rank or a count is a `Rank` with the fields `low` and `high`. Each field holds
an unsigned 64-bit word. The value is `high * 2^64 + low`. Use `Rank(value)` to
make a rank from a `UInt128`, `Rank(decimal:)` to read decimal text, `rank.value`
for its `UInt128`, or `description` for decimal text. All result types are
`Sendable`, and all functions are safe to call from many threads.

Gray codes, the items of `nextPermutation` and the items of `leastRotation` are
unsigned 64-bit bit patterns in `UInt64`.

The library has no floating-point calls, so there is no `Float` form. No result
has a standard deviation or a note, and no call has a `bulk` or `batch` form.

## Errors

A rejected call throws a `CombinatoricsError`. Its `kind` is an `ErrorKind`:
`invalidInput`, `length`, `overflow`, `nullPointer` or `internal`. `name` is the
name of the argument or function that the C library reports. `reason` is the
rule that the input broke. `description` has all three. The example shows how to
read the kind and the name.

## Functions

A permutation contains each label from zero through n - 1 once. A subset has
strictly rising labels below n. A restricted growth string starts at zero.
Each later label is at most one plus the largest earlier label.
See the [function guide](../docs/pages/functions.md) for drawings and examples.
All inputs and results have no physical unit.

| Function and inputs | Result |
|---|---|
| `permutationRank(p)` | Lexicographic permutation rank as `Rank` |
| `permutationUnrank(rank, size:)` | Permutation of `size` labels at that rank |
| `inverse(p)` | Inverse permutation: result[p[i]] = i |
| `compose(p, q)` | Permutation with entries p[q[i]]; lengths must match |
| `inversions(p)` | Number of pairs i before j with p[i] greater than p[j], as `UInt64` |
| `isEven(p)` | Whether the permutation has an even inversion count |
| `cycleType(p)` | Cycle lengths, largest first |
| `order(p)` | Least positive power that gives the identity, as `Rank` |
| `combinationRank(n:items:)` | Rank of an increasing subset of 0 through n - 1, as `Rank` |
| `combinationUnrank(n:rank:k:)` | Subset with k items at that rank |
| `nextCombination(n:items:)` | Next increasing subset, or `nil` at the end |
| `grayEncode(value)` | Binary Gray code of unsigned 64-bit bits |
| `grayDecode(code)` | Original unsigned 64-bit bits |
| `setPartitionRank(growth)` | Rank of a restricted growth string, as `Rank` |
| `setPartitionUnrank(rank, size:)` | Growth string with `size` labels at that rank |
| `nextSetPartition(growth)` | Next restricted growth string, or `nil` at the end |
| `nextIntegerPartition(parts)` | Next descending positive integer partition, or `nil` at the end |
| `leastRotation(items)` | Start of the least rotation; zero for an empty list |
| `nextPermutation(items)` | Next lexicographic permutation, or `nil` at the end |
| `nextNecklace(items, alphabetSize:)` | Next necklace over `alphabetSize` symbols (default 2), or `nil` at the end |
| `necklaceCount(length:symbols:)` | Number of necklaces of that length over that many symbols (default 2), as `Rank` |
| `braceletCount(length:symbols:)` | Number of bracelets of that length over that many symbols (default 2), as `Rank` |
| `pruferEncode(n:edges:)` | Pruefer code; edges are a flat list of n - 1 vertex pairs, with n at least 2 |
| `pruferDecode(code)` | Flat list of tree edges on code.count + 2 vertices |

Rank inputs must be valid for the object size. Tree labels must be below the
vertex count. Necklace words must be least rotations, with labels below the
alphabet size. `nextIntegerPartition` takes the full array as active parts. Its
entries must be positive and descending, and their sum must be at most 67108864.
Successor functions leave the input unchanged.

### Functions that cannot be called

None. All functions in the C header have a Swift function. The file
`swift/not-in-this-package.tsv` lists a C function that the package does not
have, with the reason. It has no such line now.

## Release notes

The first Swift package is a layer over the C library. It has all the functions of the C header, a test replay of the exact fixtures and a test of the page example. It needs Swift 6 on Linux.

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-combinatorics/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-combinatorics/blob/main/LICENSE-APACHE), at your option.

<!-- user-page -->
