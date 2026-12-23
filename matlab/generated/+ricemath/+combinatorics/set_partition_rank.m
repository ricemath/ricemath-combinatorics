function result = set_partition_rank(growth)
%SET_PARTITION_RANK The rank of a set partition, given as a restricted growth string of at most 25 items.
%   result = ricemath.combinatorics.set_partition_rank(growth)
%
%   Inputs are real arrays of whole numbers. Values are converted to double.
%     growth: a real vector of whole numbers (may be empty); no unit
%   Output: RESULT is a struct with the uint64 arrays lo and hi (value = hi * 2^64 + lo).
%   Errors: ricemath:combinatorics:<kind> with the detail text of the C library,
%   where kind is invalid_input, length, overflow, null_pointer or internal.
%
%   Copyright (c) 2026 Kevin J. Rice

    result = ricemath_combinatorics_call('set_partition_rank', growth);
end
