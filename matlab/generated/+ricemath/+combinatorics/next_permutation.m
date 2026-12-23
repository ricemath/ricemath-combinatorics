function [items, has_next] = next_permutation(items)
%NEXT_PERMUTATION The next permutation of the items in lexicographic order. `has_next` is 0 at the last one.
%   [items, has_next] = ricemath.combinatorics.next_permutation(items)
%
%   Inputs are real arrays of whole numbers. Values are converted to double.
%     items: a real vector of whole numbers (may be empty); no unit
%   Output: items is the next value (uint64 column vector); HAS_NEXT is an int32.
%   Errors: ricemath:combinatorics:<kind> with the detail text of the C library,
%   where kind is invalid_input, length, overflow, null_pointer or internal.
%
%   Copyright (c) 2026 Kevin J. Rice

    [items, has_next] = ricemath_combinatorics_call('next_permutation', items);
end
