package combinatorics

// GrayEncode gives the binary reflected Gray code of value: value ^ (value >> 1).
// Two neighbouring numbers differ in one bit. The unit is a bit. It has no errors.
func GrayEncode(value uint64) uint64 {
	return value ^ (value >> 1)
}

// GrayDecode gives the number whose Gray code is code. It is the inverse of
// GrayEncode: the xor of code shifted right by 0, 1, 2, ... bits. The unit is a
// bit. It has no errors.
func GrayDecode(code uint64) uint64 {
	value := code
	for shift := uint(1); shift < 64; shift <<= 1 {
		value ^= value >> shift
	}
	return value
}
