function result = permutation_rank(p)
%PERMUTATION_RANK The rank of a permutation of `0..p_len`.
%   result = ricemath.combinatorics.permutation_rank(p)
%
%   Inputs are real arrays of whole numbers. Values are converted to double.
%     p: a real vector of whole numbers (may be empty); no unit
%   Output: RESULT is a struct with the uint64 arrays lo and hi (value = hi * 2^64 + lo).
%   Errors: ricemath:combinatorics:<kind> with the detail text of the C library,
%   where kind is invalid_input, length, overflow, null_pointer or internal.
%
%   Copyright (c) 2026 Kevin J. Rice

    result = ricemath_combinatorics_call('permutation_rank', p);
end
