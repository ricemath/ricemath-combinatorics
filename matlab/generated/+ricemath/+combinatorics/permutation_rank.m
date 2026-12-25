function [result, err] = permutation_rank(p)
%PERMUTATION_RANK The rank of a permutation of `0..p_len`.
%   result = ricemath.combinatorics.permutation_rank(p)
%   [result, err] = ricemath.combinatorics.permutation_rank(p)
%
%   Inputs are real arrays of whole numbers. Values are converted to double.
%     p: a real vector of whole numbers (may be empty); no unit
%   Output: RESULT is a struct with the uint64 arrays lo and hi (value = hi * 2^64 + lo).
%   Errors: ricemath:combinatorics:<kind> with the detail text of the C library,
%   where kind is invalid_input, length, overflow, null_pointer or internal.
%   With one more output, ERR is [] on success, and on a C status the call does not
%   throw: the result is [] and ERR has status, kind_name, message, name and reason.
%
%   Copyright (c) 2026 Kevin J. Rice

    [result, err] = ricemath_combinatorics_call(nargout, 1, 'permutation_rank', p);
end
