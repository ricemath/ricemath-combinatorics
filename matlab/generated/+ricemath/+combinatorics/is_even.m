function result = is_even(p)
%IS_EVEN Whether a permutation is even: 1 for even, 0 for odd.
%   result = ricemath.combinatorics.is_even(p)
%
%   Inputs are real arrays of whole numbers. Values are converted to double.
%     p: a real vector of whole numbers (may be empty); no unit
%   Output: RESULT is an int32 array, same shape as the broadcast inputs.
%   Errors: ricemath:combinatorics:<kind> with the detail text of the C library,
%   where kind is invalid_input, length, overflow, null_pointer or internal.
%
%   Copyright (c) 2026 Kevin J. Rice

    result = ricemath_combinatorics_call('is_even', p);
end
