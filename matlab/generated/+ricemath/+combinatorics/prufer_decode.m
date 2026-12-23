function [result, err] = prufer_decode(code)
%PRUFER_DECODE The edges of the tree of a Pruefer code. The tree has `code_len + 2` vertices. `work_len` must be at least `code_len + 2` and `out_len` at least `2 (code_len + 1)`.
%   result = ricemath.combinatorics.prufer_decode(code)
%   [result, err] = ricemath.combinatorics.prufer_decode(code)
%
%   Inputs are real arrays of whole numbers. Values are converted to double.
%     code: a real vector of whole numbers (may be empty); no unit
%   Output: RESULT is a uint64 column vector; the gateway sizes the buffer.
%   Errors: ricemath:combinatorics:<kind> with the detail text of the C library,
%   where kind is invalid_input, length, overflow, null_pointer or internal.
%   With one more output, ERR is [] on success, and on a C status the call does not
%   throw: the result is [] and ERR has status, kind_name, message, name and reason.
%
%   Copyright (c) 2026 Kevin J. Rice

    [result, err] = ricemath_combinatorics_call(nargout, 1, 'prufer_decode', code);
end
