function test_shapes()
    % TEST_SHAPES Octave tests of the slice, buffer and in-place wrappers (run by run_tests).
    %
    %   Copyright (c) 2026 Kevin J. Rice
end

% Expected values come from one run of the Rust function of the same name (the C library
% calls it); each result is checked by class and by bits, with typecast.

%!function check_bits(actual, expected)
%!  assert(class(actual), 'uint64');
%!  assert(typecast(actual(:), 'uint8'), typecast(uint64(expected(:)), 'uint8'));
%!endfunction

%!function id = id_of(fn, varargin)
%!  id = '';
%!  try
%!    fn(varargin{:});
%!  catch err
%!    id = err.identifier;
%!  end
%!endfunction

%!test
%! r = ricemath.combinatorics.permutation_rank([2 0 1]);
%! assert([r.lo r.hi], uint64([4 0]));
%! check_bits(ricemath.combinatorics.permutation_unrank(4, 3), [2 0 1]);
%! rank = struct('lo', uint64(4), 'hi', uint64(0));
%! check_bits(ricemath.combinatorics.permutation_unrank(rank, 3), [2 0 1]);
%! assert(id_of(@ricemath.combinatorics.permutation_unrank, 6, 3), ...
%!        'ricemath:combinatorics:invalid_input');

%!test
%! [items, has_next] = ricemath.combinatorics.next_permutation([0 1 2]);
%! check_bits(items, [0 2 1]);
%! assert(has_next, int32(1));
%! [items, has_next] = ricemath.combinatorics.next_permutation([2 1 0]);
%! check_bits(items, [0 1 2]);
%! assert(has_next, int32(0));

%!test
%! check_bits(ricemath.combinatorics.inverse([2 0 1]), [1 2 0]);
%! check_bits(ricemath.combinatorics.compose([2 0 1], [1 2 0]), [0 1 2]);
%! assert(size(ricemath.combinatorics.inverse([2 0 1])), [3 1]);
%! assert(size(ricemath.combinatorics.inverse([])), [0 1]);
%! assert(id_of(@ricemath.combinatorics.compose, [2 0 1], [1 0]), 'ricemath:combinatorics:length');

%!test
%! check_bits(ricemath.combinatorics.inversions([2 0 1]), 2);
%! assert(ricemath.combinatorics.is_even([2 0 1]), int32(1));
%! assert(ricemath.combinatorics.is_even([1 0 2]), int32(0));
%! check_bits(ricemath.combinatorics.cycle_type([1 0 3 4 2]), [3 2]);
%! r = ricemath.combinatorics.order([1 0 3 4 2]);
%! assert([r.lo r.hi], uint64([6 0]));
%! assert(id_of(@ricemath.combinatorics.inversions, [0 0]), 'ricemath:combinatorics:invalid_input');

%!test
%! r = ricemath.combinatorics.combination_rank(5, [1 3 4]);
%! assert([r.lo r.hi], uint64([8 0]));
%! check_bits(ricemath.combinatorics.combination_unrank(5, 8, 3), [1 3 4]);
%! [items, has_next] = ricemath.combinatorics.next_combination(5, [0 1 2]);
%! check_bits(items, [0 1 3]);
%! assert(has_next, int32(1));
%! assert(id_of(@ricemath.combinatorics.combination_rank, 3, [0 5]), ...
%!        'ricemath:combinatorics:invalid_input');

%!test
%! assert(ricemath.combinatorics.least_rotation([2 0 1 0]), uint64(1));
%! assert(ricemath.combinatorics.least_rotation([]), uint64(0));
%! [items, has_next] = ricemath.combinatorics.next_necklace(2, [0 0 1]);
%! check_bits(items, [0 1 1]);
%! assert(has_next, int32(1));

%!test
%! r = ricemath.combinatorics.set_partition_rank([0 1 0]);
%! assert([r.lo r.hi], uint64([2 0]));
%! check_bits(ricemath.combinatorics.set_partition_unrank(2, 3), [0 1 0]);
%! [items, has_next] = ricemath.combinatorics.next_set_partition([0 0 1]);
%! check_bits(items, [0 1 0]);
%! assert(has_next, int32(1));
%! assert(id_of(@ricemath.combinatorics.set_partition_rank, [0 2 0]), ...
%!        'ricemath:combinatorics:invalid_input');

%!test
%! [parts, has_next] = ricemath.combinatorics.next_integer_partition([3]);
%! check_bits(parts, [2 1]);
%! assert(has_next, int32(1));
%! [parts, has_next] = ricemath.combinatorics.next_integer_partition([2 1]);
%! check_bits(parts, [1 1 1]);
%! assert(has_next, int32(1));

%!test
%! code = ricemath.combinatorics.prufer_encode(4, [0 1 1 2 2 3]);
%! check_bits(code, [1 2]);
%! assert(size(code), [2 1]);
%! edges = ricemath.combinatorics.prufer_decode([1 2]);
%! assert(numel(edges), 6);
%! assert(class(edges), 'uint64');
%! assert(id_of(@ricemath.combinatorics.prufer_encode, 4, [0 1 1 2]), ...
%!        'ricemath:combinatorics:length');

%!test
%! names = ricemath_combinatorics_mex('functions');
%! assert(numel(names), 24);
