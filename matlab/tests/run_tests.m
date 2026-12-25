function failures = run_tests()
    % RUN_TESTS Run test() on every test_*.m file of this folder; return the failure count.
    %
    %   Copyright (c) 2026 Kevin J. Rice

    folder = fileparts(mfilename('fullpath'));
    files = dir(fullfile(folder, 'test_*.m'));
    failures = 0;
    for i = 1:numel(files)
        [~, base] = fileparts(files(i).name);
        [passed, total] = test(base, 'quiet');
        printf('%s: %d of %d passed\n', base, passed, total);
        failures = failures + (total - passed);
    end
end
