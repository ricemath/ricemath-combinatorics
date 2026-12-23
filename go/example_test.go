package combinatorics_test

import (
	"errors"
	"fmt"

	combinatorics "github.com/ricemath/ricemath-combinatorics/go"
)

func ExampleInverse() {
	// docs:start
	p := []int{0}
	out := make([]int, len(p))
	if err := combinatorics.Inverse(p, out); err != nil {
		fmt.Printf("error: %v\n", err)
		return
	}
	fmt.Printf("inverse of %v is %v\n", p, out)
	// docs:end
	// Output:
	// inverse of [0] is [0]
}

func ExampleSetPartitionRank() {
	rank, err := combinatorics.SetPartitionRank([]int{0})
	if err != nil {
		fmt.Printf("error: %v\n", err)
		return
	}
	fmt.Printf("rank of [0] is %s\n", rank.String())
	// Output:
	// rank of [0] is 0
}

func Example_errors() {
	// docs:start
	out := make([]int, 2)
	err := combinatorics.Inverse([]int{0, 0}, out)
	fmt.Printf("is invalid input: %t\n", errors.Is(err, combinatorics.ErrInvalidInput))
	var bad *combinatorics.InvalidInputError
	if errors.As(err, &bad) {
		fmt.Printf("name: %s\n", bad.Name)
		fmt.Printf("text: %v\n", err)
	}
	// docs:end
	// Output:
	// is invalid input: true
	// name: p
	// text: p: must be a permutation of 0..len(p)
}
