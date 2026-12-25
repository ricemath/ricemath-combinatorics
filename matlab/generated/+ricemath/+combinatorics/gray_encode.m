function [result, err] = gray_encode(value)
%GRAY_ENCODE The binary Gray code of a value.
%   RESULT = ricemath.combinatorics.gray_encode(value)
%   [RESULT, ERR] = ricemath.combinatorics.gray_encode(value)
%
%   Inputs are real arrays of whole numbers. Scalars broadcast; all other
%   inputs must have the same size. Values are converted to double.
%     value: whole number from 0 to 2^64 - 1 (a count or a value, no unit)
%   Output: RESULT is a uint64 array, same shape as the broadcast inputs.
%   Errors: ricemath:combinatorics:<kind> with the detail text of the C library,
%   where kind is invalid_input, length, overflow, null_pointer or internal.
%   With two outputs, ERR is [] on success, and on a C status the call does not
%   throw: RESULT is [] and ERR has status, kind_name, message, name and reason.
%
%   Copyright (c) 2026 Kevin J. Rice

    [result, err] = ricemath_combinatorics_call(nargout, 1, 'gray_encode', value);
end
