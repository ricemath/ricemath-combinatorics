# ricemath-combinatorics for Kotlin

**Languages:** [Rust](https://github.com/ricemath/ricemath-combinatorics/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-combinatorics/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-combinatorics/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-combinatorics/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-combinatorics/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/perl.md) | [Java](https://github.com/ricemath/ricemath-combinatorics/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/ada.md) | [Kotlin](https://github.com/ricemath/ricemath-combinatorics/blob/main/kotlin/README.md) | [Fortran](https://github.com/ricemath/ricemath-combinatorics/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-combinatorics/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/matlab.md) | [C# and .NET](https://github.com/ricemath/ricemath-combinatorics/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/excel.md) | [PHP](https://github.com/ricemath/ricemath-combinatorics/blob/main/php/README.md) | [Swift](https://github.com/ricemath/ricemath-combinatorics/blob/main/swift/README.md) | [Visual Basic](https://github.com/ricemath/ricemath-combinatorics/blob/main/vb/README.md) | [Blood](https://github.com/ricemath/ricemath-combinatorics/blob/main/blood/README.md)

This library numbers, lists and counts small collections of objects, such as
orderings, subsets, ways to split a set, rings of beads and trees. It uses exact
whole numbers. The Kotlin package is a thin layer over the Java package. It adds
named arguments, default arguments and results with field names. It does no
calculation of its own. It runs on the desktop and server JVM with Java 22 or
later. It does not run on Android.

## Install

Add the Java package with Maven dependency `com.ricemath:ricemath-combinatorics:0.1.0` or Gradle dependency `com.ricemath:ricemath-combinatorics:0.1.0`.

If the registry does not have this version, build it from the source folder. Use the
full source checkout. Install a JDK 22 or later with `javac` and `java`, the
Kotlin compiler `kotlinc`, plus Rust and Cargo. These commands need no network.

```sh
cargo build --offline --locked --release -p ricemath-combinatorics-capi
mkdir -p target/kotlin/java target/kotlin/main
javac --release 22 -d target/kotlin/java java/src/main/java/com/ricemath/combinatorics/*.java
kotlinc -jvm-target 22 -cp target/kotlin/java -d target/kotlin/main \
  kotlin/src/main/kotlin/com/ricemath/combinatorics/kotlin/*.kt
```

When you run a program, set `ricemath.combinatorics.lib` to the full path of the
C library. The file is `libricemath_combinatorics_capi.so` on Linux,
`libricemath_combinatorics_capi.dylib` on macOS and
`ricemath_combinatorics_capi.dll` on Windows. Put `target/kotlin/main`,
`target/kotlin/java` and `kotlin-stdlib.jar` of your Kotlin install in the class
path. Always pass `--enable-native-access=ALL-UNNAMED` to `java`.

## Complete example

Save this as `Example.kt`. The package name of the library is
`com.ricemath.combinatorics.kotlin`.

```kotlin
import com.ricemath.combinatorics.kotlin.Combinatorics
import com.ricemath.combinatorics.kotlin.CombinatoricsException

fun main() {
    val p = longArrayOf(2, 0, 1)
    println("rank = " + Combinatorics.permutationRank(p))
    println("inverse = " + Combinatorics.inverse(p).contentToString())
    println("necklaces = " + Combinatorics.necklaceCount(length = 4))
    try {
        Combinatorics.permutationRank(longArrayOf(0, 0))
    } catch (error: CombinatoricsException) {
        println(error.kind().toString() + ": " + error.name())
    }
}
```

Compile and run it:

```sh
kotlinc -jvm-target 22 -cp target/kotlin/java:target/kotlin/main -d target/kotlin/example Example.kt
java --enable-native-access=ALL-UNNAMED \
  -Dricemath.combinatorics.lib="$PWD/target/release/libricemath_combinatorics_capi.so" \
  -cp target/kotlin/example:target/kotlin/main:target/kotlin/java:/path/to/kotlin-stdlib.jar ExampleKt
```

Output:

```text
rank = 4
inverse = [1, 2, 0]
necklaces = 6
INVALID_INPUT: permutation
```

## Inputs and results

All labels, lengths, counts and ranks are dimensionless integers. Positions and
ranks start at zero. Arrays use `LongArray`. Each call copies its inputs and
returns new arrays. A function that can reach the end of a list returns `null`
at the end, so its type ends with `?`.

A rank or a count is a `Rank` with the fields `low` and `high`. Each field holds
an unsigned 64-bit word. The value is `high * 2^64 + low`. Use `Rank.of(value)`
to make a rank, `rank.value` for its `BigInteger`, or `toString()` for decimal
text.

Gray codes and the items of `nextPermutation` and `leastRotation` use unsigned
64-bit bit patterns in `Long`. A negative `Long` is a value of at least 2^63.
The library has no floating-point calls. No result has a standard deviation or a
note, and no call has a `bulk` or `batch` form.

## Errors

A rejected call raises `CombinatoricsException`, an unchecked exception.
`kind()` returns `INVALID_INPUT`, `LENGTH`, `OVERFLOW`, `NULL_POINTER` or
`INTERNAL`. `name()` is the name of the argument or function that the C library
reports. `reason()` is the rule that the input broke. `message` has all three.
The example shows how to read the kind and the name.

## Functions

A permutation contains each label from zero through n - 1 once. A subset has
strictly rising labels below n. A restricted growth string starts at zero.
Each later label is at most one plus the largest earlier label.
See the [function guide](../docs/pages/functions.md) for drawings and examples.
All inputs and results have no physical unit.

| Function and inputs | Result |
|---|---|
| `permutationRank(permutation)` | Lexicographic permutation rank as `Rank` |
| `permutationUnrank(rank, size)` | Permutation of `size` labels at that rank |
| `inverse(permutation)` | Inverse permutation: result[p[i]] = i |
| `compose(first, second)` | Permutation with entries first[second[i]]; lengths must match |
| `inversions(permutation)` | Number of pairs i before j with p[i] greater than p[j], as `Long` |
| `isEven(permutation)` | Whether the permutation has an even inversion count |
| `cycleType(permutation)` | Cycle lengths, largest first |
| `order(permutation)` | Least positive power that gives the identity, as `Rank` |
| `combinationRank(n, items)` | Rank of an increasing subset of 0 through n - 1, as `Rank` |
| `combinationUnrank(n, rank, k)` | Subset with k items at that rank |
| `nextCombination(n, items)` | Next increasing subset, or `null` at the end |
| `grayEncode(value)` | Binary Gray code of unsigned 64-bit bits |
| `grayDecode(value)` | Original unsigned 64-bit bits |
| `setPartitionRank(growth)` | Rank of a restricted growth string, as `Rank` |
| `setPartitionUnrank(rank, size)` | Growth string with `size` labels at that rank |
| `nextSetPartition(growth)` | Next restricted growth string, or `null` at the end |
| `nextIntegerPartition(parts)` | Next descending positive integer partition, or `null` at the end |
| `leastRotation(items)` | Start of the least rotation; zero for an empty list |
| `nextPermutation(items)` | Next lexicographic permutation, or `null` at the end |
| `nextNecklace(items, alphabetSize = 2)` | Next necklace over `alphabetSize` symbols, or `null` at the end |
| `necklaceCount(length, symbols = 2)` | Number of necklaces of that length over that many symbols, as `Rank` |
| `braceletCount(length, symbols = 2)` | Number of bracelets of that length over that many symbols, as `Rank` |
| `pruferEncode(n, edges)` | Pruefer code; edges are a flat list of n - 1 vertex pairs, with n at least 2 |
| `pruferDecode(code)` | Flat list of tree edges on code.size + 2 vertices |

Rank inputs must be valid for the object size. Tree labels must be below the
vertex count. Necklace words must be least rotations, with labels below the
alphabet size. `nextIntegerPartition` takes the full array as active parts. Its
entries must be positive and descending. Successor functions leave the input
unchanged.

### Functions that cannot be called

None. All functions in the C header have a Kotlin function. The file
`kotlin/not-in-this-package.tsv` lists a C function that the package does not
have, with the reason. It has no such line now.

## Release notes

The first Kotlin package is a layer over the Java package. It has all the functions of the C header, a test replay of the exact fixtures and a test of the page example. It needs Java 22 or later.

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-combinatorics/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-combinatorics/blob/main/LICENSE-APACHE), at your option.

<!-- user-page -->
