function result = version()
%VERSION The version of the library, from Cargo.toml.
%   RESULT = ricemath.combinatorics.version() returns a character vector.
%   Errors: none.
%
%   Copyright (c) 2026 Kevin J. Rice

    result = ricemath_combinatorics_call('version');
end
