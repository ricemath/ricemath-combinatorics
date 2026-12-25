function [result, err] = cycle_type(p)
%CYCLE_TYPE The cycle lengths, largest first, in `out`. `count` gets the number of cycles.
%   result = ricemath.combinatorics.cycle_type(p)
%   [result, err] = ricemath.combinatorics.cycle_type(p)
%
%   Inputs are real arrays of whole numbers. Values are converted to double.
%     p: a real vector of whole numbers (may be empty); no unit
%   Output: RESULT is a uint64 column vector; the gateway sizes the buffer.
%   Errors: ricemath:combinatorics:<kind> with the detail text of the C library,
%   where kind is invalid_input, length, overflow, null_pointer or internal.
%   With one more output, ERR is [] on success, and on a C status the call does not
%   throw: the result is [] and ERR has status, kind_name, message, name and reason.
%
%   Copyright (c) 2026 Kevin J. Rice

    [result, err] = ricemath_combinatorics_call(nargout, 1, 'cycle_type', p);
end
