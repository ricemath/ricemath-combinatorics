# ricemath-combinatorics for Java

**Languages:** [Rust](https://github.com/ricemath/ricemath-combinatorics/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-combinatorics/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-combinatorics/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-combinatorics/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-combinatorics/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/perl.md) | [Java](https://github.com/ricemath/ricemath-combinatorics/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/ada.md) | [Kotlin](https://github.com/ricemath/ricemath-combinatorics/blob/main/kotlin/README.md) | [Fortran](https://github.com/ricemath/ricemath-combinatorics/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-combinatorics/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/matlab.md) | [C# and .NET](https://github.com/ricemath/ricemath-combinatorics/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/excel.md) | [PHP](https://github.com/ricemath/ricemath-combinatorics/blob/main/php/README.md) | [Swift](https://github.com/ricemath/ricemath-combinatorics/blob/main/swift/README.md) | [Visual Basic](https://github.com/ricemath/ricemath-combinatorics/blob/main/vb/README.md) | [Blood](https://github.com/ricemath/ricemath-combinatorics/blob/main/blood/README.md)

This library numbers, lists and counts small collections of objects, such as
orderings, subsets, ways to split a set, rings of beads and trees. It uses exact
whole numbers. Java calls the C library through the Foreign Function and Memory
API. It needs Java 22 or later. It has no third-party dependencies and uses no JNI.
The released jar holds the C library for each supported platform, so you add one
dependency and call the library.

## Install

Use this dependency with Maven or Gradle. The package version is 0.1.0.

Maven:

```xml
<dependency>
  <groupId>com.ricemath</groupId>
  <artifactId>ricemath-combinatorics</artifactId>
  <version>0.1.0</version>
</dependency>
```

Gradle:

```groovy
implementation 'com.ricemath:ricemath-combinatorics:0.1.0'
```

If the registry does not have this version, build it from the source. Use the
full source checkout. Install a JDK with `javac`, `java`, `jar` and `javadoc`,
plus Rust and Cargo. These commands need no network.

```sh
cargo build --offline --locked --release -p ricemath-combinatorics-capi
mkdir -p target/java-classes
javac --release 22 -Xlint:all -Werror -d target/java-classes \
  java/src/main/java/com/ricemath/combinatorics/*.java
jar --create --file target/ricemath-combinatorics.jar -C target/java-classes .
```

Set `ricemath.combinatorics.lib` to the shared library's full path when you run
Java. The loader uses this property first. If it is absent or empty, it uses
`RICEMATH_COMBINATORICS_LIB`. If neither is set, it looks in the jar for
`/native/` followed by the platform library file name. It extracts that resource
to a temporary file and removes it when Java exits. If the resource is absent,
it uses the system library path (`java.library.path`). A selected file that
cannot load raises `UnsatisfiedLinkError`. Its message names the property and
the expected file. Fix the selected path before you try again.

The library file is `libricemath_combinatorics_capi.so` on Linux,
`libricemath_combinatorics_capi.dylib` on macOS, and
`ricemath_combinatorics_capi.dll` on Windows. The source jar command above does
not pack a native library. Build the C library for the same platform as Java.

## Dependency

Use this command to install the package:

Maven:

```xml
<dependency>
  <groupId>com.ricemath</groupId>
  <artifactId>ricemath-combinatorics</artifactId>
  <version>VERSION</version>
</dependency>
```

Gradle:

```groovy
implementation 'com.ricemath:ricemath-combinatorics:VERSION'
```

Use the version of `Cargo.toml` for `VERSION`. Platforms in the jar: linux-x86_64,
linux-aarch64, macos-x86_64, macos-aarch64 and windows-x86_64. On another
platform the loader raises an error that names the platform and the
`ricemath.combinatorics.lib` property.

## Complete example

Save this as `Example.java`. Compile and run it with the commands below.

```java
import com.ricemath.combinatorics.Combinatorics;
import com.ricemath.combinatorics.CombinatoricsException;
import java.util.Arrays;

public final class Example {
    private Example() { }
    public static void main(String[] args) {
        long[] p = {2, 0, 1};
        System.out.println("rank = " + Combinatorics.permutationRank(p));
        System.out.println("inverse = " + Arrays.toString(Combinatorics.inverse(p)));
        try {
            Combinatorics.permutationRank(new long[]{0, 0});
        } catch (CombinatoricsException error) {
            System.out.println(error.kind() + ": " + error.name());
        }
    }
}
```

```sh
javac --release 22 -cp target/ricemath-combinatorics.jar Example.java
java --enable-native-access=ALL-UNNAMED \
  -Dricemath.combinatorics.lib="$PWD/target/release/libricemath_combinatorics_capi.so" \
  -cp target/ricemath-combinatorics.jar:. Example
```

Output:

```text
rank = 4
inverse = [1, 2, 0]
INVALID_INPUT: permutation
```

On Windows, use `;` in the class path and the Windows library file name.
Always pass `--enable-native-access=ALL-UNNAMED` when you run the jar.

## Inputs and results

All labels, lengths, counts and ranks are dimensionless integers. Positions and
ranks start at zero. Arrays use `long[]`. Each call copies its inputs and returns
new arrays. No native buffer lives past the call. Calls from separate threads
use separate arenas and error details. Do not change an input array while a call
copies it.

Labels and scalar sizes must be nonnegative and fit C `size_t`. Java array
lengths must fit a nonnegative `int`. Permutations have at most 34 labels. Set
partitions have at most 25 labels. The Java partition helper also requires the
sum of the parts to fit a Java array length.

Ranks and counts use the record `Combinatorics.U128(long lo, long hi)`.
Both fields hold unsigned 64-bit bit patterns. Its value is `hi * 2^64 + lo`,
where both words are unsigned. Use `U128.from(BigInteger)` to make a rank.
Use `value()` for its nonnegative `BigInteger`, or `toString()` for decimal text.
`from` raises `CombinatoricsException` for negative or overlarge input.

Gray codes and items of `nextPermutation` and `leastRotation` use unsigned
64-bit bit patterns in `long`. Negative Java values represent values at least
2^63. Use `Long.parseUnsignedLong` and `Long.toUnsignedString` to read and write
them. All other array labels are nonnegative.

## Errors

A rejected C call raises `CombinatoricsException`, an unchecked exception.
No numeric status returns to the caller. `kind()` returns the enum `Kind`:
`INVALID_INPUT`, `LENGTH`, `OVERFLOW`, `NULL_POINTER` or `INTERNAL`.
`name()` and `reason()` preserve the name and rule from the C error detail.
`getMessage()` includes all three fields. The example above shows how to read
the kind and name. Use `error.reason()` to read the full rule.

Java range checks also raise this exception. Null Java objects raise
`NullPointerException`. Allocation can raise `OutOfMemoryError`. Native loading
fails with `UnsatisfiedLinkError` as described above.

## Functions

A permutation contains each label from zero through n - 1 once. A subset has
strictly rising labels below n. A restricted growth string starts at zero.
Each later label is at most one plus the largest earlier label.
See the [function guide](../docs/pages/functions.md) for drawings and examples.
All inputs and results have no physical unit.

| Method and inputs | Result |
|---|---|
| `permutationRank(p)` | Lexicographic permutation rank as `U128` |
| `permutationUnrank(rank, n)` | Permutation of n labels at that rank |
| `inverse(p)` | Inverse permutation: result[p[i]] = i |
| `compose(p, q)` | Permutation with entries p[q[i]]; lengths must match |
| `inversions(p)` | Number of pairs i before j with p[i] greater than p[j], as `long` |
| `isEven(p)` | Whether the permutation has an even inversion count |
| `cycleType(p)` | Cycle lengths, largest first |
| `order(p)` | Least positive power that gives the identity, as `U128` |
| `combinationRank(n, items)` | Rank of an increasing subset of 0 through n - 1, as `U128` |
| `combinationUnrank(n, rank, k)` | Subset with k items at that rank |
| `nextCombination(n, items)` | Next increasing subset, or `null` at the end |
| `grayEncode(value)` | Binary Gray code of unsigned 64-bit bits |
| `grayDecode(value)` | Original unsigned 64-bit bits |
| `setPartitionRank(growth)` | Rank of a restricted growth string, as `U128` |
| `setPartitionUnrank(rank, n)` | Growth string with n labels at that rank |
| `nextSetPartition(growth)` | Next restricted growth string, or `null` at the end |
| `nextIntegerPartition(parts)` | Next descending positive integer partition, or `null` at the end |
| `leastRotation(items)` | Start of the least rotation; zero for an empty list |
| `nextPermutation(items)` | Next lexicographic permutation, or `null` at the end |
| `nextNecklace(k, items)` | Next necklace over positive alphabet size k, or `null` at the end |
| `necklaceCount(n, k)` | Number of necklaces of length n over k symbols, as `U128` |
| `braceletCount(n, k)` | Number of bracelets of length n over k symbols, as `U128` |
| `pruferEncode(n, edges)` | Pruefer code; edges are a flat list of n - 1 vertex pairs, with n at least 2 |
| `pruferDecode(code)` | Flat list of tree edges on code.length + 2 vertices |

Rank inputs must be valid for the object size. Tree labels must be below the
vertex count. Necklace words must be least rotations, with labels below k.
`nextIntegerPartition` takes the full array as active parts. Its entries must be
positive and descending. An empty partition has no successor. Successor methods
return `null` at the end and leave the input unchanged.

### Functions that cannot be called

None. All 24 functions in the C header have Java methods. The header has no
floating-point variants and no callbacks. Java supplies output and work buffers.

## Release notes

The first Java binding includes all 24 C functions, exact fixture replay,
structured errors, a loader and tests with four threads. It requires Java 22.

[Java source](https://github.com/ricemath/ricemath-combinatorics/tree/main/java)

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-combinatorics/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-combinatorics/blob/main/LICENSE-APACHE), at your option.

<!-- user-page -->
