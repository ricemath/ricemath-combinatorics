function result = bracelet_count(n, k)
%BRACELET_COUNT The number of bracelets of length n over k symbols.
%   RESULT = ricemath.combinatorics.bracelet_count(n, k)
%
%   Inputs are real arrays of whole numbers. Scalars broadcast; all other
%   inputs must have the same size. Values are converted to double.
%     n: whole number from 0 to 2^64 - 1 (a count or a value, no unit)
%     k: whole number from 0 to 2^64 - 1 (a count or a value, no unit)
%   Output: RESULT is a struct with the uint64 arrays lo and hi (value = hi * 2^64 + lo).
%   Errors: ricemath:combinatorics:<kind> with the detail text of the C library,
%   where kind is invalid_input, length, overflow, null_pointer or internal.
%
%   Copyright (c) 2026 Kevin J. Rice

    result = ricemath_combinatorics_call('bracelet_count', n, k);
end
