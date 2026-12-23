function result = gray_decode(code)
%GRAY_DECODE The value of a binary Gray code.
%   RESULT = ricemath.combinatorics.gray_decode(code)
%
%   Inputs are real arrays of whole numbers. Scalars broadcast; all other
%   inputs must have the same size. Values are converted to double.
%     code: whole number from 0 to 2^64 - 1 (a count or a value, no unit)
%   Output: RESULT is a uint64 array, same shape as the broadcast inputs.
%   Errors: ricemath:combinatorics:<kind> with the detail text of the C library,
%   where kind is invalid_input, length, overflow, null_pointer or internal.
%
%   Copyright (c) 2026 Kevin J. Rice

    result = ricemath_combinatorics_call('gray_decode', code);
end
