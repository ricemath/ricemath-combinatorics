function test_pkg()
    % TEST_PKG Build the Octave package, install it in a temporary prefix and call it.
    %
    %   Copyright (c) 2026 Kevin J. Rice
end

%!test
%! root = fullfile(fileparts(which('run_tests')), '..', '..');
%! [~, before] = system(['git -C "' root '" status --porcelain']);
%! root = make_absolute_filename(root);
%! old_dir = pwd();
%! old_path = path();
%! keep_path = onCleanup(@() path(old_path));
%! keep_dir = onCleanup(@() cd(old_dir));
%! addpath(fullfile(root, 'matlab', 'pkg'));
%! work = tempname();
%! mkdir(work);
%! old_confirm = confirm_recursive_rmdir(false, 'local');
%! keep_confirm = onCleanup(@() confirm_recursive_rmdir(old_confirm, 'local'));
%! cleanup = onCleanup(@() rmdir(work, 's'));
%! mex_file = which('ricemath_combinatorics_mex');
%! assert(~isempty(mex_file));
%! tarball = build_pkg(fullfile(work, 'out'), mex_file);
%! assert(exist(tarball, 'file') == 2);
%! assert(~isempty(regexp(tarball, 'ricemath-combinatorics-.*\.tar\.gz$', 'once')));
%! prefix = fullfile(work, 'prefix');
%! mkdir(prefix);
%! [old_prefix, old_arch] = pkg('prefix');
%! old_list = pkg('local_list');
%! restore_prefix = onCleanup(@() pkg('prefix', old_prefix, old_arch));
%! restore_list = onCleanup(@() pkg('local_list', old_list));
%! pkg('prefix', prefix, prefix);
%! pkg('local_list', fullfile(work, 'octave_packages'));
%! pkg('install', '-local', '-nodeps', tarball);
%! pkg('load', 'ricemath-combinatorics');
%! assert(ricemath.combinatorics.gray_encode(5), uint64(7));
%! pkg('unload', 'ricemath-combinatorics');
%! pkg('uninstall', 'ricemath-combinatorics');
%! [~, after] = system(['git -C "' root '" status --porcelain']);
%! assert(after, before);
