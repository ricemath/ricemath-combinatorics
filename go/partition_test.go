package combinatorics

import (
	"math"
	"math/big"
	"slices"
	"strconv"
	"strings"
	"testing"
)

func TestReplaySetPartitionRank(t *testing.T) {
	rep := replay(t, "set_partition_rank", func(r row) (string, error) {
		growth := list[int](t, r.args[0])
		v, err := SetPartitionRank(growth)
		if err != nil {
			return "", err
		}
		// The inverse must give the string back.
		back := make([]int, len(growth))
		mustNil(t, SetPartitionUnrank(v, back))
		if !slices.Equal(back, growth) && len(growth) > 0 {
			t.Errorf("unrank %v gave %v", growth, back)
		}
		return v.String(), nil
	})
	t.Logf("%+v", rep)
}

func TestReplayIntegerPartitions(t *testing.T) {
	replay(t, "integer_partitions", func(r row) (string, error) {
		n := atoi(t, r.args[0])
		parts := make([]int, n)
		parts[0] = n
		length := 1
		var seen []string
		for {
			seen = append(seen, joinInts(parts[:length]))
			next, ok, err := NextIntegerPartition(parts, length)
			if err != nil {
				return "", err
			}
			if !ok {
				break
			}
			length = next
		}
		return strings.Join(seen, "|"), nil
	})
}

func joinInts(v []int) string {
	s := make([]string, len(v))
	for i, x := range v {
		s[i] = strconv.Itoa(x)
	}
	return strings.Join(s, ",")
}

func TestNextVisitsRanksAndUnrankRecoversEachString(t *testing.T) {
	for n := 0; n <= 8; n++ {
		growth := make([]int, n)
		total := new(big.Int)
		if n > 0 {
			total.SetInt64(0)
		}
		count := 0
		for {
			rank, err := SetPartitionRank(growth)
			mustNil(t, err)
			if rank.Int64() != int64(count) {
				t.Fatalf("n=%d %v: rank %v, want %d", n, growth, rank, count)
			}
			back := make([]int, n)
			mustNil(t, SetPartitionUnrank(rank, back))
			assertInts(t, back, growth)
			count++
			if !NextSetPartition(growth) {
				break
			}
		}
		for _, v := range growth {
			if v != 0 {
				t.Fatalf("n=%d: last successor must reset to zeros: %v", n, growth)
			}
		}
		bell := []int{1, 1, 2, 5, 15, 52, 203, 877, 4140}
		if count != bell[n] && n > 0 {
			t.Errorf("n=%d: visited %d, want %d", n, count, bell[n])
		}
	}
}

func TestRanksAtTheLengthLimit(t *testing.T) {
	for _, n := range []int{24, 25} {
		first := make([]int, n)
		rank, err := SetPartitionRank(first)
		mustNil(t, err)
		if rank.Sign() != 0 {
			t.Errorf("n=%d: first rank %v", n, rank)
		}
		last := make([]int, n)
		for i := range last {
			last[i] = i
		}
		rank, err = SetPartitionRank(last)
		mustNil(t, err)
		bell := map[int]string{24: "445958869294805288", 25: "4638590332229999352"}
		if rank.String() != bell[n] {
			t.Errorf("n=%d: last rank %v, want %s", n, rank, bell[n])
		}
		out := make([]int, n)
		mustNil(t, SetPartitionUnrank(rank, out))
		assertInts(t, out, last)
		over := new(big.Int).Add(rank, big.NewInt(1))
		assertArgument(t, SetPartitionUnrank(over, out), "rank")
	}
}

func TestIntegerSuccessorsPreserveSumAndDescend(t *testing.T) {
	for _, n := range []int{0, 10, 11, 12, 16} {
		parts := make([]int, n)
		length := 0
		if n != 0 {
			parts[0] = n
			length = 1
		}
		for {
			before := slices.Clone(parts[:length])
			next, ok, err := NextIntegerPartition(parts, length)
			mustNil(t, err)
			if !ok {
				for _, p := range parts[:length] {
					if p != 1 {
						t.Fatalf("n=%d: stop before all ones: %v", n, parts[:length])
					}
				}
				break
			}
			length = next
			sum := 0
			for i, p := range parts[:length] {
				sum += p
				if p <= 0 || (i > 0 && parts[i-1] < p) {
					t.Fatalf("n=%d: bad partition %v", n, parts[:length])
				}
			}
			if sum != n || slices.Compare(parts[:length], before) >= 0 {
				t.Fatalf("n=%d: %v after %v", n, parts[:length], before)
			}
		}
	}
}

func TestBadGrowthAndRanksNameTheArgument(t *testing.T) {
	bad := [][]int{{1}, {0, 2}, {0, 1, 3}, {0, math.MaxInt}, {0, -1}, make([]int, 26)}
	for _, growth := range bad {
		_, err := SetPartitionRank(growth)
		assertArgument(t, err, "growth")
		before := slices.Clone(growth)
		if NextSetPartition(growth) {
			t.Errorf("%v: next must be false", before)
		}
		assertInts(t, growth, before)
	}
	out := slices.Repeat([]int{7}, 26)
	assertArgument(t, SetPartitionUnrank(big.NewInt(0), out), "out")
	assertInts(t, out, slices.Repeat([]int{7}, 26))
	huge := new(big.Int).Lsh(big.NewInt(1), 130)
	for _, rank := range []*big.Int{big.NewInt(1), huge, big.NewInt(-1)} {
		assertArgument(t, SetPartitionUnrank(rank, nil), "rank")
	}
	if NextSetPartition(nil) {
		t.Error("the empty string has no successor")
	}
}

func TestIntegerInputRulesAndShortBuffersLeaveInputsUnchanged(t *testing.T) {
	for _, parts := range [][]int{{0}, {1, 2}, {2, 0}, {math.MaxInt, 0}, {-1}} {
		before := slices.Clone(parts)
		_, _, err := NextIntegerPartition(parts, len(parts))
		assertArgument(t, err, "parts")
		assertInts(t, parts, before)
	}
	parts := []int{3}
	_, _, err := NextIntegerPartition(parts, 2)
	assertArgument(t, err, "parts")
	_, _, err = NextIntegerPartition(parts, math.MaxInt)
	assertArgument(t, err, "parts")
	// All ones with a full buffer: no successor, but a short one for value 1 is fine.
	ones := []int{1, 1}
	if _, ok, err := NextIntegerPartition(ones, 2); ok || err != nil {
		t.Errorf("all ones: ok %v err %v", ok, err)
	}
	// [2, 2] in a buffer of 2 would need 3 slots for 2,1,1.
	short := []int{2, 2}
	_, _, err = NextIntegerPartition(short, 2)
	assertArgument(t, err, "parts")
	assertInts(t, short, []int{2, 2})
	if _, ok, err := NextIntegerPartition(nil, 0); ok || err != nil {
		t.Errorf("empty prefix: ok %v err %v", ok, err)
	}
	_, _, err = NextIntegerPartition(parts, -1)
	assertArgument(t, err, "len")
}
