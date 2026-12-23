function result = inversions(p)
%INVERSIONS The number of inversions of a permutation.
%   result = ricemath.combinatorics.inversions(p)
%
%   Inputs are real arrays of whole numbers. Values are converted to double.
%     p: a real vector of whole numbers (may be empty); no unit
%   Output: RESULT is a uint64 array, same shape as the broadcast inputs.
%   Errors: ricemath:combinatorics:<kind> with the detail text of the C library,
%   where kind is invalid_input, length, overflow, null_pointer or internal.
%
%   Copyright (c) 2026 Kevin J. Rice

    result = ricemath_combinatorics_call('inversions', p);
end
