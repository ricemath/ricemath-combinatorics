# Go package

**Languages:** [Rust](../README.md) · [C](c-api.md) · [Go](go.md) · [Python](../python/README.md) · [JavaScript and TypeScript](../wasm/js/README.md) · [Java](../java/README.md)

The Go package `combinatorics` numbers, lists and counts small collections of objects. It has the same 24 functions as the Rust library. See [the function guide](pages/functions.md) for plain words on each function.

## Status

| Part | Content | State |
| --- | --- | --- |
| 1 | Errors, arithmetic, Gray code | done |
| 2 | Combination and necklace | done |
| 3 | Partition, permutation and tree | done |
| 4 | This document and the checked example | done |
| 5 | cgo package | done |

## Use

- Module path: `github.com/ricemath/ricemath-combinatorics/go`.
- Package name: `combinatorics`.
- You need Go 1.24 or newer. The package uses the standard library only.
- The package is not published. Use it from a clone. Add a `replace` line to your `go.mod`:

```text
require github.com/ricemath/ricemath-combinatorics/go v0.0.0
replace github.com/ricemath/ricemath-combinatorics/go => ../ricemath-combinatorics/go
```

## API

An exported Go name does not start with the package name. Each doc comment names the Rust function. Items are `int` values. A rank is a `*big.Int`. The unit of each value is in the doc comment of its function.

| Rust function | Go name |
| --- | --- |
| `permutation::rank` | `Rank` |
| `permutation::unrank` | `Unrank` |
| `permutation::next_permutation` | `NextPermutation` |
| `arithmetic::inverse` | `Inverse` |
| `arithmetic::compose` | `Compose` |
| `arithmetic::inversions` | `Inversions` |
| `arithmetic::is_even` | `IsEven` |
| `arithmetic::cycle_type` | `CycleType` |
| `arithmetic::order` | `Order` |
| `combination::combination_rank` | `CombinationRank` |
| `combination::combination_unrank` | `CombinationUnrank` |
| `combination::next_combination` | `NextCombination` |
| `gray::gray_encode` | `GrayEncode` |
| `gray::gray_decode` | `GrayDecode` |
| `partition::set_partition_rank` | `SetPartitionRank` |
| `partition::set_partition_unrank` | `SetPartitionUnrank` |
| `partition::next_set_partition` | `NextSetPartition` |
| `partition::next_integer_partition` | `NextIntegerPartition` |
| `necklace::least_rotation` | `LeastRotation` |
| `necklace::next_necklace` | `NextNecklace` |
| `necklace::necklace_count` | `NecklaceCount` |
| `necklace::bracelet_count` | `BraceletCount` |
| `tree::prufer_encode` | `PruferEncode` |
| `tree::prufer_decode` | `PruferDecode` |
| `Error::InvalidInput` | `InvalidInputError`, `ErrInvalidInput` |
| `Error::Length` | `LengthError`, `ErrLength` |
| `Error::Overflow` | `OverflowError`, `ErrOverflow` |
| `Error::Write` | `WriteError`, `ErrWrite` |

## Errors

The package has 4 sentinel errors and 4 error types. Each type answers `errors.Is` for its sentinel. Use `errors.As` to read the fields.

| Sentinel | Type | Text of the Rust `Display` |
| --- | --- | --- |
| `ErrInvalidInput` | `InvalidInputError` | `<name>: <reason>` |
| `ErrLength` | `LengthError` | `<name>: length <found>, expected <expected>` |
| `ErrOverflow` | `OverflowError` | `<function>: the value does not fit` |
| `ErrWrite` | `WriteError` | `the writer reported an error` |

## Results

The Go functions take the steps of the Rust code, with the same integer and float types. The Go tests replay the same fixture rows as the Rust tests.

## Tests

The Go tests replay `tests/fixtures/values.tsv`. The Go steps of `tools/gate.sh` run these commands:

- `gofumpt -l` and `goimports -l`: they print nothing.
- `go vet ./...`
- `staticcheck ./...`
- `golangci-lint run` with `go/.golangci.yml`.
- `go test -race ./...`
- Cross builds: `GOOS=linux GOARCH=arm64`, `GOOS=darwin GOARCH=arm64`, `GOOS=windows GOARCH=amd64`, `GOOS=js GOARCH=wasm` and `GOOS=linux GOARCH=s390x` (big-endian).

## Example

Call `Inverse` and read the result:

```go
p := []int{0}
out := make([]int, len(p))
if err := combinatorics.Inverse(p, out); err != nil {
	fmt.Printf("error: %v\n", err)
	return
}
fmt.Printf("inverse of %v is %v\n", p, out)
```

Read an error:

```go
out := make([]int, 2)
err := combinatorics.Inverse([]int{0, 0}, out)
fmt.Printf("is invalid input: %t\n", errors.Is(err, combinatorics.ErrInvalidInput))
var bad *combinatorics.InvalidInputError
if errors.As(err, &bad) {
	fmt.Printf("name: %s\n", bad.Name)
	fmt.Printf("text: %v\n", err)
}
```

<!-- expected output of go/example_test.go -->
```text
inverse of [0] is [0]
is invalid input: true
name: p
text: p: must hold each of 0..n one time
```

Go checks `ExampleSetPartitionRank` in the same way. It prints `rank of [0] is 0`.

## cgo package

The import path is `github.com/ricemath/ricemath-combinatorics/go/cgo` (package `combinatoricscgo`). It calls the Rust code itself through the C library of `capi/`. It has the names and signatures of package `combinatorics` for all 24 functions. `NextPermutation` takes a slice of `uint64`, because the C function does.

Build the static library first:

```text
cargo build --release -p ricemath-combinatorics-capi
```

The package needs cgo and a C compiler. With `CGO_ENABLED=0` only its package comment is built, so the cross builds of the gate pass. A status of the C library becomes the error of package `combinatorics` with the same type and input name. A `LengthError` from this package has `Expected` and `Found` at zero.

The test `TestAgreementOnFixtureRows` runs each row of `tests/fixtures/values.tsv` on both packages. They give the same value or the same error kind on every row.

One run of `go test -bench . -benchtime 200000x ./cgo/` on an Intel Xeon E5-2699 v4:

| Benchmark | ns/op |
| --- | --- |
| `BenchmarkInverseGo` | 7.5 |
| `BenchmarkInverseCgo` | 1019 |
| `BenchmarkSetPartitionRankGo` | 529 |
| `BenchmarkSetPartitionRankCgo` | 1833 |

Each cgo call copies its arguments to C memory and crosses the cgo boundary, so the pure Go package is faster for small inputs. Use the pure Go package by default. Use the cgo package only when you need the results of the Rust code itself.

[https://justanyone.com](https://justanyone.com)

<!-- user-page -->
