# ricemath-combinatorics for Go

**Languages:** [Rust](https://github.com/ricemath/ricemath-combinatorics/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-combinatorics/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-combinatorics/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-combinatorics/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-combinatorics/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/perl.md) | [Java](https://github.com/ricemath/ricemath-combinatorics/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/ada.md) | [Kotlin (under construction)](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/pages/under-construction.md#kotlin) | [Fortran](https://github.com/ricemath/ricemath-combinatorics/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-combinatorics/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/matlab.md) | [C# and .NET](https://github.com/ricemath/ricemath-combinatorics/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/excel.md) | [PHP (under construction)](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/pages/under-construction.md#php) | [Swift (under construction)](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/pages/under-construction.md#swift) | [Visual Basic (under construction)](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/pages/under-construction.md#vb)

The Go package `combinatorics` numbers, lists and counts small collections of objects. It has the same 24 functions as the Rust library. It uses the Go standard library only.

## Install

You need Go 1.24 or newer. The module path is `ricemath.com/combinatorics`. Add these lines to your `go.mod`, with the path of your clone:

```text
require ricemath.com/combinatorics v0.1.0
replace ricemath.com/combinatorics => ../ricemath-combinatorics/go
```

## Quick start

```go
package main

import (
	"fmt"

	"ricemath.com/combinatorics"
)

func main() {
	out := make([]int, 3)
	err := combinatorics.Inverse([]int{2, 0, 1}, out)
	fmt.Println(out, err)
}
```

It prints `[1 2 0] <nil>`.

## Guide

The [Go guide](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/go.md) lists each Go name, the errors and a checked example.

## Release notes

This version has all 24 functions of the library. Nothing is published yet. See the [change log](https://github.com/ricemath/ricemath-combinatorics/blob/main/CHANGELOG.md) for each change.

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-combinatorics/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-combinatorics/blob/main/LICENSE-APACHE), at your option.

<!-- user-page -->
