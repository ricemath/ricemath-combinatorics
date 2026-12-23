function result = combination_rank(n, items)
%COMBINATION_RANK The rank of a k-subset of `0..n`.
%   result = ricemath.combinatorics.combination_rank(n, items)
%
%   Inputs are real arrays of whole numbers. Values are converted to double.
%     n: whole number from 0 to 2^64 - 1 (a count or a value, no unit)
%     items: a real vector of whole numbers (may be empty); no unit
%   Output: RESULT is a struct with the uint64 arrays lo and hi (value = hi * 2^64 + lo).
%   Errors: ricemath:combinatorics:<kind> with the detail text of the C library,
%   where kind is invalid_input, length, overflow, null_pointer or internal.
%
%   Copyright (c) 2026 Kevin J. Rice

    result = ricemath_combinatorics_call('combination_rank', n, items);
end
