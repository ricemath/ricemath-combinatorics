function test_docs()
    % TEST_DOCS Keep docs/matlab.md equal to matlab/examples/example.m and its output.
    %
    %   Copyright (c) 2026 Kevin J. Rice
end

%!function lines = read_lines(file)
%!  lines = strsplit(fileread(file), "\n", 'CollapseDelimiters', false);
%!endfunction

%!function text = doc_block(lines, start, fence)
%!  text = '';
%!  first = 0;
%!  for i = start:numel(lines)
%!    if strcmp(lines{i}, ['```' fence])
%!      first = i + 1;
%!      break;
%!    end
%!  end
%!  assert(first > 0, 'docs/matlab.md has no %s block', fence);
%!  last = first;
%!  while ~strcmp(lines{last}, '```')
%!    last = last + 1;
%!  end
%!  text = strjoin(lines(first:last - 1), "\n");
%!endfunction

%!test
%! root = fullfile(fileparts(which('run_tests')), '..', '..');
%! lines = read_lines(fullfile(root, 'docs', 'matlab.md'));
%! marker = find(strcmp(lines, '<!-- expected output of matlab/examples/example.m -->'));
%! assert(numel(marker) == 1, 'the marker line must be in docs/matlab.md one time');
%! expected = doc_block(lines, marker, 'text');
%! actual = strtrim(evalc('source(fullfile(root, ''matlab'', ''examples'', ''example.m''))'));
%! want = strsplit(expected, "\n", 'CollapseDelimiters', false);
%! got = strsplit(actual, "\n", 'CollapseDelimiters', false);
%! for i = 1:max(numel(want), numel(got))
%!   w = ''; g = '';
%!   if i <= numel(want), w = want{i}; end
%!   if i <= numel(got), g = got{i}; end
%!   assert(g, w, sprintf('output line %d differs from docs/matlab.md', i));
%! end

%!test
%! root = fullfile(fileparts(which('run_tests')), '..', '..');
%! lines = read_lines(fullfile(root, 'docs', 'matlab.md'));
%! marker = find(strcmp(lines, '<!-- expected output of matlab/examples/example.m -->'));
%! script = strtrim(fileread(fullfile(root, 'matlab', 'examples', 'example.m')));
%! start = find(strcmp(lines, '## Example'));
%! assert(numel(start) == 1);
%! assert(start < marker);
%! assert(doc_block(lines, start, 'matlab'), script);

%!test
%! root = fullfile(fileparts(which('run_tests')), '..', '..');
%! doc = fileread(fullfile(root, 'docs', 'matlab.md'));
%! script = fullfile(root, 'tools', 'matlab', 'gen_mex.py');
%! [status, text] = system(['python3 -I "' script '" --list']);
%! assert(status, 0);
%! names = strsplit(strtrim(text), "\n");
%! assert(numel(names) >= 24);
%! for i = 1:numel(names)
%!   assert(~isempty(strfind(doc, ['### `' names{i} '`'])), 'docs/matlab.md misses %s', names{i});
%! end
