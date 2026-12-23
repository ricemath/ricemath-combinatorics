function test_part1()
    % TEST_PART1 Octave tests of the MEX gateway (run by run_tests).
    %
    %   Copyright (c) 2026 Kevin J. Rice
end

% Expected values come from one run of the Rust crate: gray_encode(5) = 7,
% necklace_count(6, 2) = 14, bracelet_count(6, 2) = 13. Bits are compared with typecast.
%!test
%! r = ricemath.combinatorics.gray_encode(5);
%! assert(class(r), 'uint64');
%! assert(typecast(r, 'uint8'), typecast(uint64(7), 'uint8'));
%! assert(ricemath.combinatorics.gray_decode(7), uint64(5));

%!test
%! r = ricemath.combinatorics.necklace_count(6, 2);
%! assert(r.lo, uint64(14));
%! assert(r.hi, uint64(0));
%! assert(typecast(r.lo, 'uint8'), typecast(uint64(14), 'uint8'));

%!test
%! r = ricemath.combinatorics.bracelet_count(6, 2);
%! assert(r.lo, uint64(13));

%!test
%! r = ricemath.combinatorics.gray_encode([0 1; 2 3]);
%! assert(size(r), [2 2]);
%! assert(r, uint64([0 1; 3 2]));
%! r = ricemath.combinatorics.necklace_count([1 2 3]', 2);
%! assert(size(r.lo), [3 1]);

%!test
%! id = '';
%! try
%!   ricemath.combinatorics.necklace_count(3, 0);
%! catch err
%!   id = err.identifier;
%! end
%! assert(id, 'ricemath:combinatorics:invalid_input');

%!test
%! id = '';
%! try
%!   ricemath.combinatorics.gray_encode(-1);
%! catch err
%!   id = err.identifier;
%! end
%! assert(id, 'ricemath:combinatorics:invalid_input');

%!test
%! text = fileread(fullfile(fileparts(which('run_tests')), '..', '..', 'Cargo.toml'));
%! tok = regexp(text, 'version\s*=\s*"([^"]+)"', 'tokens', 'once');
%! assert(ricemath.combinatorics.version(), tok{1});

%!test
%! names = ricemath_combinatorics_mex('functions');
%! assert(numel(names) >= 4);
%! for i = 1:numel(names)
%!   assert(~isempty(which(['ricemath.combinatorics.' names{i}])));
%! end
