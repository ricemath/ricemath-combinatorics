function [result, err] = least_rotation(items)
%LEAST_ROTATION The start of the least rotation of the items.
%   result = ricemath.combinatorics.least_rotation(items)
%   [result, err] = ricemath.combinatorics.least_rotation(items)
%
%   Inputs are real arrays of whole numbers. Values are converted to double.
%     items: a real vector of whole numbers (may be empty); no unit
%   Output: RESULT is a uint64 array, same shape as the broadcast inputs.
%   Errors: ricemath:combinatorics:<kind> with the detail text of the C library,
%   where kind is invalid_input, length, overflow, null_pointer or internal.
%   With one more output, ERR is [] on success, and on a C status the call does not
%   throw: the result is [] and ERR has status, kind_name, message, name and reason.
%
%   Copyright (c) 2026 Kevin J. Rice

    [result, err] = ricemath_combinatorics_call(nargout, 1, 'least_rotation', items);
end
