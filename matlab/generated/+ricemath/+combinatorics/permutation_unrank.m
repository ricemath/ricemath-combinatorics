function [result, err] = permutation_unrank(rank, n)
%PERMUTATION_UNRANK The permutation of `0..out_len` with the given rank.
%   result = ricemath.combinatorics.permutation_unrank(rank, n)
%   [result, err] = ricemath.combinatorics.permutation_unrank(rank, n)
%
%   Inputs are real arrays of whole numbers. Values are converted to double.
%     rank: a whole number, or a struct with the uint64 fields lo and hi
%     n: whole number from 0 to 2^64 - 1 (a count or a value, no unit)
%   Output: RESULT is a uint64 column vector; the gateway sizes the buffer.
%   Errors: ricemath:combinatorics:<kind> with the detail text of the C library,
%   where kind is invalid_input, length, overflow, null_pointer or internal.
%   With one more output, ERR is [] on success, and on a C status the call does not
%   throw: the result is [] and ERR has status, kind_name, message, name and reason.
%
%   Copyright (c) 2026 Kevin J. Rice

    [result, err] = ricemath_combinatorics_call(nargout, 1, 'permutation_unrank', rank, n);
end
