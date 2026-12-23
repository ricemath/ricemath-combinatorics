// Package combinatoricscgo calls the Rust library through its C library.
//
// It is optional. It needs cgo, a C compiler and the static library
// target/release/libricemath_combinatorics_capi.a, which
// "cargo build --release -p ricemath-combinatorics-capi" builds. With
// CGO_ENABLED=0 only this comment is built and the package has no function.
// The pure Go package combinatorics is the default; choose this package only
// when you need the results of the Rust code itself.
//
// The package has the names and the signatures of package combinatorics for
// these functions: Rank, Unrank, NextPermutation, Inverse, Compose, Inversions,
// IsEven, CycleType, Order, CombinationRank, CombinationUnrank,
// NextCombination, GrayEncode, GrayDecode, SetPartitionRank,
// SetPartitionUnrank, NextSetPartition, NextIntegerPartition, LeastRotation,
// NextNecklace, NecklaceCount, BraceletCount, PruferEncode and PruferDecode.
// NextPermutation takes a slice of uint64, because the C function does. Every
// Rust function has a C function, so none stays in the pure Go package only.
//
// A status of the C library becomes an error of package combinatorics:
// *combinatorics.InvalidInputError, *combinatorics.LengthError or
// *combinatorics.OverflowError, with the name of the error record. The status
// RM_COMBINATORICS_NULL_POINTER and the internal status give an error that
// names the status. The C library gives no expected and found length, so a
// LengthError has these two fields at zero.
package combinatoricscgo
