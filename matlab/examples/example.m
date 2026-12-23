% EXAMPLE Typical calls of ricemath.combinatorics, with fixed output text.
%
%   Copyright (c) 2026 Kevin J. Rice

code = ricemath.combinatorics.gray_encode(5);
fprintf('gray_encode(5) = %.12g\n', double(code));
count = ricemath.combinatorics.necklace_count(6, 2);
fprintf('necklace_count(6, 2) = %.12g\n', double(count.lo));
rk = ricemath.combinatorics.permutation_rank([2 0 1]);
fprintf('permutation_rank([2 0 1]) = %.12g\n', double(rk.lo));
[items, has_next] = ricemath.combinatorics.next_permutation([1 1 2]);
fprintf('next_permutation([1 1 2]) = %s, has_next = %d\n', mat2str(double(items')), has_next);
cycles = ricemath.combinatorics.cycle_type([1 0 2]);
fprintf('cycle_type([1 0 2]) = %s\n', mat2str(double(cycles')));
[result, err] = ricemath.combinatorics.necklace_count(3, 0);
fprintf('error: status = %d, kind = %s, result empty = %d\n', ...
        err.status, err.kind_name, isempty(result));
