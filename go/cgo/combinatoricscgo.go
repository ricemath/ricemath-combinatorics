//go:build cgo

package combinatoricscgo

/*
#cgo CFLAGS: -I${SRCDIR}/../../capi/include
#cgo LDFLAGS: ${SRCDIR}/../../target/release/libricemath_combinatorics_capi.a -ldl -lpthread -lm
#include "ricemath_combinatorics.h"
*/
import "C"

import (
	"fmt"
	"math/big"

	combinatorics "github.com/ricemath/ricemath-combinatorics/go"
)

type detail = C.rm_combinatorics_detail

// sz converts an int to a C size. A negative value becomes a huge size, which
// the C library rejects.
func sz(i int) C.size_t {
	return C.size_t(uint(i)) //nolint:gosec // a negative value must reach the C check as a huge size
}

// buf is a C copy of an int slice. It is never empty, so its pointer is never nil.
type buf struct {
	s []C.size_t
	n int
}

func newBuf(v []int) buf {
	b := buf{s: make([]C.size_t, len(v)+1), n: len(v)}
	for i, x := range v {
		b.s[i] = sz(x)
	}
	return b
}

func (b buf) ptr() *C.size_t { return &b.s[0] }
func (b buf) len() C.size_t  { return C.size_t(b.n) }

// store writes the first n items of the C copy back to dst.
func (b buf) store(dst []int, n int) {
	for i := 0; i < n && i < len(dst); i++ {
		dst[i] = int(b.s[i])
	}
}

func cstr(a []C.char) string {
	b := make([]byte, 0, len(a))
	for _, c := range a {
		if c == 0 {
			break
		}
		b = append(b, byte(c))
	}
	return string(b)
}

// check maps a status and an error record to an error of package combinatorics.
func check(status C.int32_t, d *detail) error {
	name, reason := cstr(d.name[:]), cstr(d.reason[:])
	switch status {
	case C.RM_COMBINATORICS_OK:
		return nil
	case C.RM_COMBINATORICS_INVALID_INPUT:
		return &combinatorics.InvalidInputError{Name: name, Reason: reason}
	case C.RM_COMBINATORICS_LENGTH:
		return &combinatorics.LengthError{Name: name}
	case C.RM_COMBINATORICS_OVERFLOW:
		return &combinatorics.OverflowError{Function: name}
	case C.RM_COMBINATORICS_NULL_POINTER:
		return fmt.Errorf("RM_COMBINATORICS_NULL_POINTER: %s: %s", name, reason)
	default:
		return fmt.Errorf("status %d (RM_COMBINATORICS_INTERNAL or unknown): %s: %s", int(status), name, reason)
	}
}

func toBig(u C.rm_combinatorics_u128) *big.Int {
	v := new(big.Int).SetUint64(uint64(u.hi))
	return v.Lsh(v, 64).Or(v, new(big.Int).SetUint64(uint64(u.lo)))
}

var maxU128 = new(big.Int).Sub(new(big.Int).Lsh(big.NewInt(1), 128), big.NewInt(1))

func fromBig(v *big.Int) (C.rm_combinatorics_u128, error) {
	if v == nil || v.Sign() < 0 || v.Cmp(maxU128) > 0 {
		return C.rm_combinatorics_u128{}, &combinatorics.InvalidInputError{Name: "rank", Reason: "must fit in 128 bits and not be negative"}
	}
	mask := new(big.Int).SetUint64(^uint64(0))
	lo := new(big.Int).And(v, mask).Uint64()
	hi := new(big.Int).Rsh(v, 64).Uint64()
	return C.rm_combinatorics_u128{lo: C.uint64_t(lo), hi: C.uint64_t(hi)}, nil
}

// rankOf is the helper of the functions of one list that give a big integer.
func rankOf(p []int, f func(b buf, out *C.rm_combinatorics_u128, d *detail) C.int32_t) (*big.Int, error) {
	var out C.rm_combinatorics_u128
	var d detail
	if err := check(f(newBuf(p), &out, &d), &d); err != nil {
		return nil, err
	}
	return toBig(out), nil
}

// fillOf is the helper of the functions of one rank that fill a slice.
func fillOf(rank *big.Int, out []int, f func(r C.rm_combinatorics_u128, b buf, d *detail) C.int32_t) error {
	r, err := fromBig(rank)
	if err != nil {
		return err
	}
	b := newBuf(out)
	var d detail
	if err := check(f(r, b, &d), &d); err != nil {
		return err
	}
	b.store(out, len(out))
	return nil
}

// stepOf is the helper of the functions that change a list and tell if there is a next one.
func stepOf(items []int, f func(b buf, has *C.int32_t, d *detail) C.int32_t) (bool, error) {
	b := newBuf(items)
	var has C.int32_t
	var d detail
	if err := check(f(b, &has, &d), &d); err != nil {
		return false, err
	}
	b.store(items, len(items))
	return has != 0, nil
}

// Rank is the function permutation::rank of the Rust library.
func Rank(permutation []int) (*big.Int, error) {
	return rankOf(permutation, func(b buf, o *C.rm_combinatorics_u128, d *detail) C.int32_t {
		return C.rm_combinatorics_permutation_rank(b.ptr(), b.len(), o, d)
	})
}

// Unrank is the function permutation::unrank of the Rust library.
func Unrank(rank *big.Int, out []int) error {
	return fillOf(rank, out, func(r C.rm_combinatorics_u128, b buf, d *detail) C.int32_t {
		return C.rm_combinatorics_permutation_unrank(r, b.ptr(), b.len(), d)
	})
}

// NextPermutation is the function permutation::next_permutation of the Rust
// library. It returns false when there is no next one or on an error.
func NextPermutation(items []uint64) bool {
	s := make([]C.uint64_t, len(items)+1)
	for i, x := range items {
		s[i] = C.uint64_t(x)
	}
	var has C.int32_t
	var d detail
	if check(C.rm_combinatorics_next_permutation(&s[0], C.size_t(len(items)), &has, &d), &d) != nil {
		return false
	}
	for i := range items {
		items[i] = uint64(s[i])
	}
	return has != 0
}

// Inverse is the function arithmetic::inverse of the Rust library.
func Inverse(p []int, out []int) error {
	bp, bo := newBuf(p), newBuf(out)
	var d detail
	if err := check(C.rm_combinatorics_inverse(bp.ptr(), bp.len(), bo.ptr(), bo.len(), &d), &d); err != nil {
		return err
	}
	bo.store(out, len(p))
	return nil
}

// Compose is the function arithmetic::compose of the Rust library.
func Compose(p []int, q []int, out []int) error {
	bp, bq, bo := newBuf(p), newBuf(q), newBuf(out)
	var d detail
	if err := check(C.rm_combinatorics_compose(bp.ptr(), bp.len(), bq.ptr(), bq.len(), bo.ptr(), bo.len(), &d), &d); err != nil {
		return err
	}
	bo.store(out, len(p))
	return nil
}

// Inversions is the function arithmetic::inversions of the Rust library.
func Inversions(p []int) (uint64, error) {
	b := newBuf(p)
	var out C.uint64_t
	var d detail
	if err := check(C.rm_combinatorics_inversions(b.ptr(), b.len(), &out, &d), &d); err != nil {
		return 0, err
	}
	return uint64(out), nil
}

// IsEven is the function arithmetic::is_even of the Rust library.
func IsEven(p []int) (bool, error) {
	b := newBuf(p)
	var out C.int32_t
	var d detail
	if err := check(C.rm_combinatorics_is_even(b.ptr(), b.len(), &out, &d), &d); err != nil {
		return false, err
	}
	return out != 0, nil
}

// CycleType is the function arithmetic::cycle_type of the Rust library.
func CycleType(p []int, out []int) (int, error) {
	bp, bo := newBuf(p), newBuf(out)
	var count C.size_t
	var d detail
	if err := check(C.rm_combinatorics_cycle_type(bp.ptr(), bp.len(), bo.ptr(), bo.len(), &count, &d), &d); err != nil {
		return 0, err
	}
	bo.store(out, int(count))
	return int(count), nil
}

// Order is the function arithmetic::order of the Rust library.
func Order(p []int) (*big.Int, error) {
	return rankOf(p, func(b buf, o *C.rm_combinatorics_u128, d *detail) C.int32_t {
		return C.rm_combinatorics_order(b.ptr(), b.len(), o, d)
	})
}

// CombinationRank is the function combination::combination_rank of the Rust library.
func CombinationRank(n int, items []int) (*big.Int, error) {
	return rankOf(items, func(b buf, o *C.rm_combinatorics_u128, d *detail) C.int32_t {
		return C.rm_combinatorics_combination_rank(sz(n), b.ptr(), b.len(), o, d)
	})
}

// CombinationUnrank is the function combination::combination_unrank of the Rust library.
func CombinationUnrank(n int, rank *big.Int, out []int) error {
	return fillOf(rank, out, func(r C.rm_combinatorics_u128, b buf, d *detail) C.int32_t {
		return C.rm_combinatorics_combination_unrank(sz(n), r, b.ptr(), b.len(), d)
	})
}

// NextCombination is the function combination::next_combination of the Rust
// library. It returns false when there is no next one or on an error.
func NextCombination(n int, items []int) bool {
	ok, err := stepOf(items, func(b buf, h *C.int32_t, d *detail) C.int32_t {
		return C.rm_combinatorics_next_combination(sz(n), b.ptr(), b.len(), h, d)
	})
	return err == nil && ok
}

// GrayEncode is the function gray::gray_encode of the Rust library.
func GrayEncode(value uint64) uint64 {
	var out C.uint64_t
	var d detail
	C.rm_combinatorics_gray_encode(C.uint64_t(value), &out, &d)
	return uint64(out)
}

// GrayDecode is the function gray::gray_decode of the Rust library.
func GrayDecode(code uint64) uint64 {
	var out C.uint64_t
	var d detail
	C.rm_combinatorics_gray_decode(C.uint64_t(code), &out, &d)
	return uint64(out)
}

// SetPartitionRank is the function partition::set_partition_rank of the Rust library.
func SetPartitionRank(growth []int) (*big.Int, error) {
	return rankOf(growth, func(b buf, o *C.rm_combinatorics_u128, d *detail) C.int32_t {
		return C.rm_combinatorics_set_partition_rank(b.ptr(), b.len(), o, d)
	})
}

// SetPartitionUnrank is the function partition::set_partition_unrank of the Rust library.
func SetPartitionUnrank(rank *big.Int, out []int) error {
	return fillOf(rank, out, func(r C.rm_combinatorics_u128, b buf, d *detail) C.int32_t {
		return C.rm_combinatorics_set_partition_unrank(r, b.ptr(), b.len(), d)
	})
}

// NextSetPartition is the function partition::next_set_partition of the Rust
// library. It returns false when there is no next one or on an error.
func NextSetPartition(growth []int) bool {
	ok, err := stepOf(growth, func(b buf, h *C.int32_t, d *detail) C.int32_t {
		return C.rm_combinatorics_next_set_partition(b.ptr(), b.len(), h, d)
	})
	return err == nil && ok
}

// NextIntegerPartition is the function partition::next_integer_partition of the Rust library.
func NextIntegerPartition(parts []int, length int) (int, bool, error) {
	b := newBuf(parts)
	var newLen C.size_t
	var has C.int32_t
	var d detail
	if err := check(C.rm_combinatorics_next_integer_partition(b.ptr(), b.len(), sz(length), &newLen, &has, &d), &d); err != nil {
		return 0, false, err
	}
	b.store(parts, len(parts))
	if has == 0 {
		return 0, false, nil
	}
	return int(newLen), true, nil
}

// LeastRotation is the function necklace::least_rotation of the Rust library.
// It returns zero on an error.
func LeastRotation(items []int) int {
	s := make([]C.uint64_t, len(items)+1)
	for i, x := range items {
		s[i] = C.uint64_t(sz(x))
	}
	var out C.size_t
	var d detail
	if check(C.rm_combinatorics_least_rotation(&s[0], C.size_t(len(items)), &out, &d), &d) != nil {
		return 0
	}
	return int(out)
}

// NextNecklace is the function necklace::next_necklace of the Rust library.
func NextNecklace(k int, items []int) (bool, error) {
	return stepOf(items, func(b buf, h *C.int32_t, d *detail) C.int32_t {
		return C.rm_combinatorics_next_necklace(sz(k), b.ptr(), b.len(), h, d)
	})
}

func countOf(n, k int, f func(n, k C.size_t, o *C.rm_combinatorics_u128, d *detail) C.int32_t) (*big.Int, error) {
	var out C.rm_combinatorics_u128
	var d detail
	if err := check(f(sz(n), sz(k), &out, &d), &d); err != nil {
		return nil, err
	}
	return toBig(out), nil
}

// NecklaceCount is the function necklace::necklace_count of the Rust library.
func NecklaceCount(n, k int) (*big.Int, error) {
	return countOf(n, k, func(n, k C.size_t, o *C.rm_combinatorics_u128, d *detail) C.int32_t {
		return C.rm_combinatorics_necklace_count(n, k, o, d)
	})
}

// BraceletCount is the function necklace::bracelet_count of the Rust library.
func BraceletCount(n, k int) (*big.Int, error) {
	return countOf(n, k, func(n, k C.size_t, o *C.rm_combinatorics_u128, d *detail) C.int32_t {
		return C.rm_combinatorics_bracelet_count(n, k, o, d)
	})
}

// PruferEncode is the function tree::prufer_encode of the Rust library.
func PruferEncode(n int, edges []int, work []int, out []int) error {
	be, bw, bo := newBuf(edges), newBuf(work), newBuf(out)
	var d detail
	if err := check(C.rm_combinatorics_prufer_encode(sz(n), be.ptr(), be.len(), bw.ptr(), bw.len(), bo.ptr(), bo.len(), &d), &d); err != nil {
		return err
	}
	bo.store(out, len(out))
	return nil
}

// PruferDecode is the function tree::prufer_decode of the Rust library.
func PruferDecode(code []int, work []int, out []int) error {
	bc, bw, bo := newBuf(code), newBuf(work), newBuf(out)
	var d detail
	if err := check(C.rm_combinatorics_prufer_decode(bc.ptr(), bc.len(), bw.ptr(), bw.len(), bo.ptr(), bo.len(), &d), &d); err != nil {
		return err
	}
	bo.store(out, len(out))
	return nil
}
