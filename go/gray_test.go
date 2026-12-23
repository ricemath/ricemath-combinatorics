package combinatorics

import (
	"math"
	"math/bits"
	"strconv"
	"testing"
)

func TestReplayGrayEncodeAndDecode(t *testing.T) {
	replay(t, "gray_encode", func(r row) (string, error) {
		v, err := strconv.ParseUint(r.args[0], 10, 64)
		if err != nil {
			t.Fatal(err)
		}
		g := GrayEncode(v)
		if back := GrayDecode(g); back != v {
			t.Errorf("GrayDecode(%d) = %d, want %d", g, back, v)
		}
		return strconv.FormatUint(g, 10), nil
	})
}

func TestGrayEncodeNeighboursDifferInOneBit(t *testing.T) {
	values := []uint64{math.MaxUint64 - 1, 1<<63 - 1}
	for v := uint64(0); v < 5000; v++ {
		values = append(values, v)
	}
	for _, v := range values {
		if bits.OnesCount64(GrayEncode(v)^GrayEncode(v+1)) != 1 {
			t.Errorf("neighbours of %d differ in more than one bit", v)
		}
		if GrayDecode(GrayEncode(v)) != v {
			t.Errorf("round trip of %d", v)
		}
	}
}

func TestReplayGrayEncodeFloatShape(t *testing.T) {
	rep := replayFloat(t, "gray_encode", func(a []float64) (float64, error) {
		// The value 2^64 - 1 reads as 2^64 in a float: halve it first.
		return float64(GrayEncode(uint64(a[0]/2))) + float64(GrayEncode(uint64(a[0]/2))), nil
	})
	if rep.Rows == 0 || rep.Worst != 0 {
		t.Errorf("rows %d worst %g", rep.Rows, rep.Worst)
	}
}

func TestGrayDecodeKnownValues(t *testing.T) {
	if GrayEncode(3) != 2 || GrayDecode(2) != 3 || GrayDecode(GrayEncode(1000)) != 1000 {
		t.Error("known values")
	}
}
