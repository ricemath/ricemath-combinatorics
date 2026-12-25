function [result, err] = compose(p, q)
%COMPOSE The product `out[i] = p[q[i]]`. `out_len` must be at least `p_len`.
%   result = ricemath.combinatorics.compose(p, q)
%   [result, err] = ricemath.combinatorics.compose(p, q)
%
%   Inputs are real arrays of whole numbers. Values are converted to double.
%     p: a real vector of whole numbers (may be empty); no unit
%     q: a real vector of whole numbers (may be empty); no unit
%   Output: RESULT is a uint64 column vector; the gateway sizes the buffer.
%   Errors: ricemath:combinatorics:<kind> with the detail text of the C library,
%   where kind is invalid_input, length, overflow, null_pointer or internal.
%   With one more output, ERR is [] on success, and on a C status the call does not
%   throw: the result is [] and ERR has status, kind_name, message, name and reason.
%
%   Copyright (c) 2026 Kevin J. Rice

    [result, err] = ricemath_combinatorics_call(nargout, 1, 'compose', p, q);
end
