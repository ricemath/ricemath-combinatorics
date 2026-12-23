function test_errors()
    % TEST_ERRORS Octave tests of the two error forms (run by run_tests).
    %
    %   The fixture file holds no error row, so each kind that the wrappers can
    %   raise from the Octave side is made with a bad input.
    %
    %   Copyright (c) 2026 Kevin J. Rice
end

% invalid_input in the throwing form.
%!test
%! id = '';
%! try
%!   ricemath.combinatorics.necklace_count(3, 0);
%! catch caught
%!   id = caught.identifier;
%! end
%! assert(id, 'ricemath:combinatorics:invalid_input');

% invalid_input in the two-output form: no throw, detail fields set.
%!test
%! [r, err] = ricemath.combinatorics.necklace_count(3, 0);
%! assert(isempty(r));
%! assert(err.status, 1);
%! assert(err.kind_name, 'invalid_input');
%! assert(err.name, 'k');
%! assert(err.reason, 'must be positive');
%! assert(err.message, 'k: must be positive');

% length in both forms.
%!test
%! id = '';
%! try
%!   ricemath.combinatorics.bracelet_count([1 2], [1 2 3]);
%! catch caught
%!   id = caught.identifier;
%! end
%! assert(id, 'ricemath:combinatorics:length');
%! [r, err] = ricemath.combinatorics.bracelet_count([1 2], [1 2 3]);
%! assert(isempty(r));
%! assert(err.status, 2);
%! assert(err.kind_name, 'length');
%! assert(err.name, 'bracelet_count');
%! assert(err.reason, 'argument sizes differ');

% overflow in both forms.
%!test
%! id = '';
%! try
%!   ricemath.combinatorics.necklace_count(200, 200);
%! catch caught
%!   id = caught.identifier;
%! end
%! assert(id, 'ricemath:combinatorics:overflow');
%! [r, err] = ricemath.combinatorics.necklace_count(200, 200);
%! assert(isempty(r));
%! assert(err.status, 3);
%! assert(err.kind_name, 'overflow');
%! assert(err.name, 'necklace_count');

% A slice function: invalid_input from the C library, both forms.
%!test
%! id = '';
%! try
%!   ricemath.combinatorics.permutation_rank([0 0 1]);
%! catch caught
%!   id = caught.identifier;
%! end
%! assert(id, 'ricemath:combinatorics:invalid_input');
%! [r, err] = ricemath.combinatorics.permutation_rank([0 0 1]);
%! assert(isempty(r));
%! assert(err.status, 1);
%! assert(err.name, 'permutation');

% A function with two results: the error is the last output.
%!test
%! [a, b, err] = ricemath.combinatorics.next_permutation([0 0 0]);
%! assert(a, uint64([0 0 0])');
%! assert(b, int32(0));
%! assert(isempty(err));
%! [a, b, err] = ricemath.combinatorics.next_permutation([0 -1]);
%! assert(isempty(a));
%! assert(isempty(b));
%! assert(err.kind_name, 'invalid_input');

% The value 2^64 - 1 is not exact as a double: the gateway refuses it, no throw.
%!test
%! [r, err] = ricemath.combinatorics.gray_encode(2^64 - 1);
%! assert(isempty(r));
%! assert(err.kind_name, 'invalid_input');

% Success in the two-output form: err is [].
%!test
%! [r, err] = ricemath.combinatorics.gray_encode(5);
%! assert(r, uint64(7));
%! assert(isempty(err));
%! assert(class(err), 'double');
