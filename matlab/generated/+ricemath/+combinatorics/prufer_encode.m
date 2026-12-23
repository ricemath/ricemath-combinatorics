function result = prufer_encode(n, edges)
%PRUFER_ENCODE The Pruefer code of a tree with n vertices. `edges` has 2 (n - 1) items. `work_len` must be at least n and `out_len` at least n - 2.
%   result = ricemath.combinatorics.prufer_encode(n, edges)
%
%   Inputs are real arrays of whole numbers. Values are converted to double.
%     n: whole number from 0 to 2^64 - 1 (a count or a value, no unit)
%     edges: a real vector of whole numbers (may be empty); no unit
%   Output: RESULT is a uint64 column vector; the gateway sizes the buffer.
%   Errors: ricemath:combinatorics:<kind> with the detail text of the C library,
%   where kind is invalid_input, length, overflow, null_pointer or internal.
%
%   Copyright (c) 2026 Kevin J. Rice

    result = ricemath_combinatorics_call('prufer_encode', n, edges);
end
