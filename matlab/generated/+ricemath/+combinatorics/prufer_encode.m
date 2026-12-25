function [result, err] = prufer_encode(n, edges)
%PRUFER_ENCODE The Pruefer code of a tree with n vertices. `edges` has 2 (n - 1) items. `work_len` must be at least n and `out_len` at least n - 2.
%   result = ricemath.combinatorics.prufer_encode(n, edges)
%   [result, err] = ricemath.combinatorics.prufer_encode(n, edges)
%
%   Inputs are real arrays of whole numbers. Values are converted to double.
%     n: whole number from 0 to 2^64 - 1 (a count or a value, no unit)
%     edges: a real vector of whole numbers (may be empty); no unit
%   Output: RESULT is a uint64 column vector; the gateway sizes the buffer.
%   Errors: ricemath:combinatorics:<kind> with the detail text of the C library,
%   where kind is invalid_input, length, overflow, null_pointer or internal.
%   With one more output, ERR is [] on success, and on a C status the call does not
%   throw: the result is [] and ERR has status, kind_name, message, name and reason.
%
%   Copyright (c) 2026 Kevin J. Rice

    [result, err] = ricemath_combinatorics_call(nargout, 1, 'prufer_encode', n, edges);
end
