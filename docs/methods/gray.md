# Methods: gray

Both functions are `const fn` on `u64`. They cannot fail and use no loop over data.

## gray_encode

**What it calculates.** The binary reflected Gray code of `value`.

**Equation.** `g = v XOR (v >> 1)`.

**Steps.** One shift and one XOR. Every `u64` is valid. The result has the same bit width.

**Range and errors.** None. Neighbours `v` and `v + 1` give codes that differ in one bit.

**Definition.** The code is this equation, with no other step.

## gray_decode

**What it calculates.** The value whose Gray code is `code`: the inverse of [gray_encode](#gray_encode).

**Equation.** `v_i = g_i XOR g_(i+1) XOR ... XOR g_63` for bit `i`, counted from the lowest bit.

**Steps.** Set `value = code`. For `shift` = 1, 2, 4, 8, 16, 32, set `value = value XOR (value >> shift)`. Return `value`.

**Range and errors.** None; every `u64` is valid.

**Derivation.** Start from the encode equation. For bit `i` it says `g_i = v_i XOR v_(i+1)`, with `v_64 = 0`. Solve from the top: `v_63 = g_63`, and `v_i = g_i XOR v_(i+1)`. Unfolded, `v_i` is the XOR of `g_i` to `g_63`. Now let `w_s` be the value after the steps with shifts below `2^s` (so `w_0` is `code`). Claim: bit `i` of `w_s` is the XOR of `g_i` to `g_(i+2^s-1)`, where bits above 63 are 0. For `s = 0` this is `g_i`. If it holds for `s`, then `w_s XOR (w_s >> 2^s)` at bit `i` is the XOR of the window `i..i+2^s-1` and the window `i+2^s..i+2^(s+1)-1`, which is the window of length `2^(s+1)`. After the shift 32 the window length is 64, which reaches bit 63 from every bit. So the result is `v`.
