function [growth, has_next] = next_set_partition(growth)
%NEXT_SET_PARTITION The next growth string. `has_next` is 0 at the last one.
%   [growth, has_next] = ricemath.combinatorics.next_set_partition(growth)
%
%   Inputs are real arrays of whole numbers. Values are converted to double.
%     growth: a real vector of whole numbers (may be empty); no unit
%   Output: growth is the next value (uint64 column vector); HAS_NEXT is an int32.
%   Errors: ricemath:combinatorics:<kind> with the detail text of the C library,
%   where kind is invalid_input, length, overflow, null_pointer or internal.
%
%   Copyright (c) 2026 Kevin J. Rice

    [growth, has_next] = ricemath_combinatorics_call('next_set_partition', growth);
end
