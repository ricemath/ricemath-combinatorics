function [items, has_next, err] = next_combination(n, items)
%NEXT_COMBINATION The next k-subset in lexicographic order. `has_next` is 0 at the last one.
%   [items, has_next] = ricemath.combinatorics.next_combination(n, items)
%   [items, has_next, err] = ricemath.combinatorics.next_combination(n, items)
%
%   Inputs are real arrays of whole numbers. Values are converted to double.
%     n: whole number from 0 to 2^64 - 1 (a count or a value, no unit)
%     items: a real vector of whole numbers (may be empty); no unit
%   Output: items is the next value (uint64 column vector); HAS_NEXT is an int32.
%   Errors: ricemath:combinatorics:<kind> with the detail text of the C library,
%   where kind is invalid_input, length, overflow, null_pointer or internal.
%   With one more output, ERR is [] on success, and on a C status the call does not
%   throw: the result is [] and ERR has status, kind_name, message, name and reason.
%
%   Copyright (c) 2026 Kevin J. Rice

    [items, has_next, err] = ricemath_combinatorics_call(nargout, 2, 'next_combination', n, items);
end
