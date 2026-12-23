function test_replay()
    % TEST_REPLAY Octave replay of the fixture results of the Rust core (run by run_tests).
    %
    %   The file named by RICEMATH_COMBINATORICS_RESULTS has one R line for each fixture
    %   row and the last line END with the count. Each R line is replayed through the
    %   public wrappers and compared with the status, the result and the detail field.
    %   Integers are compared as decimal text, so every bit of a 128-bit result counts.
    %
    %   Copyright (c) 2026 Kevin J. Rice
end

%!function text = rp_path()
%!  text = getenv('RICEMATH_COMBINATORICS_RESULTS');
%!  if isempty(text)
%!    error('test_replay:unset', ...
%!          'RICEMATH_COMBINATORICS_RESULTS is not set: name the fixture results file');
%!  end
%!endfunction

%!function [rows, total] = rp_read(path)
%!  % The R lines (each a cell of 8 fields) and the count of the END line.
%!  lines = strsplit(fileread(path), "\n");
%!  rows = {};
%!  total = -1;
%!  for i = 1:numel(lines)
%!    fields = strsplit(strtrim(lines{i}), "\t");
%!    if strcmp(fields{1}, 'R') && numel(fields) == 8
%!      rows{end + 1} = fields;
%!    elseif strncmp(lines{i}, 'END', 3)
%!      total = str2double(strtrim(lines{i}(4:end)));
%!    end
%!  end
%!endfunction

%!function list = rp_tokens(text)
%!  % A field '-' is an empty list, not a hex number.
%!  if strcmp(text, '-')
%!    list = {};
%!  else
%!    list = strsplit(text, ',');
%!  end
%!endfunction

%!function [slice, rest] = rp_slice(tokens)
%!  count = str2double(tokens{1}(2:end));
%!  slice = cellfun(@(t) t(2:end), tokens(2:count + 1), 'UniformOutput', false);
%!  rest = tokens(count + 2:end);
%!endfunction

%!function args = rp_args(text)
%!  % Each argument is a decimal string (integer) or a cell of decimal strings (slice).
%!  tokens = rp_tokens(text);
%!  args = {};
%!  while ~isempty(tokens)
%!    if tokens{1}(1) == 'i'
%!      args{end + 1} = tokens{1}(2:end);
%!      tokens(1) = [];
%!    else
%!      [slice, tokens] = rp_slice(tokens);
%!      args{end + 1} = slice;
%!    end
%!  end
%!endfunction

%!function text = rp_u128(value)
%!  % Decimal text of a uint64 value or of a struct with the uint64 fields lo and hi.
%!  if isstruct(value)
%!    parts = [value.hi, value.lo];
%!  else
%!    parts = [uint64(0), value];
%!  end
%!  limbs = zeros(1, 4);
%!  for i = 1:2
%!    limbs(2 * i - 1) = double(bitshift(parts(i), -32));
%!    limbs(2 * i) = double(bitand(parts(i), uint64(4294967295)));
%!  end
%!  text = '';
%!  while any(limbs)
%!    remainder = 0;
%!    for i = 1:4
%!      current = remainder * 4294967296 + limbs(i);
%!      limbs(i) = floor(current / 10);
%!      remainder = current - limbs(i) * 10;
%!    end
%!    text = [char('0' + remainder), text];
%!  end
%!  if isempty(text)
%!    text = '0';
%!  end
%!endfunction

%!function text = rp_list(values)
%!  parts = cell(1, numel(values));
%!  for i = 1:numel(values)
%!    parts{i} = rp_u128(uint64(values(i)));
%!  end
%!  text = strjoin(parts, ',');
%!endfunction

%!function value = rp_vec(slice)
%!  % A column of doubles for a slice (an empty slice is a 0 by 1 array).
%!  value = zeros(numel(slice), 1);
%!  for i = 1:numel(slice)
%!    value(i) = str2double(slice{i});
%!  end
%!endfunction

%!function out = rp_all(first, step)
%!  % All values of a generator: the first item, then step until there is no next value.
%!  out = {first};
%!  items = first;
%!  while true
%!    [items, has_next] = step(items);
%!    if ~has_next
%!      break
%!    end
%!    out{end + 1} = items;
%!  end
%!endfunction

%!function text = rp_lists(lists)
%!  parts = cell(1, numel(lists));
%!  for i = 1:numel(lists)
%!    parts{i} = rp_list(lists{i});
%!  end
%!  text = strjoin(parts, '|');
%!endfunction

%!function text = rp_expected(tokens, kind)
%!  % The expected result as comparison text: an integer, a list, or lists joined by '|'.
%!  if strcmp(kind, 'int')
%!    text = tokens{1}(2:end);
%!  elseif strcmp(kind, 'list')
%!    text = strjoin(rp_slice(tokens), ',');
%!  else
%!    count = str2double(tokens{1}(2:end));
%!    tokens(1) = [];
%!    parts = cell(1, count);
%!    for i = 1:count
%!      [slice, tokens] = rp_slice(tokens);
%!      parts{i} = strjoin(slice, ',');
%!    end
%!    text = strjoin(parts, '|');
%!  end
%!endfunction

%!function kind = rp_kind(name)
%!  ints = {'bracelet_count', 'necklace_count', 'gray_encode', 'combination_rank', 'order', ...
%!          'permutation_rank', 'inversions', 'least_rotation', 'set_partition_rank'};
%!  lists = {'compose', 'cycle_type', 'inverse', 'prufer_encode'};
%!  if any(strcmp(name, ints))
%!    kind = 'int';
%!  elseif any(strcmp(name, lists))
%!    kind = 'list';
%!  else
%!    kind = 'lists';
%!  end
%!endfunction

%!function text = rp_run_lists(name, args)
%!  switch name
%!    case 'next_permutation'
%!      lists = rp_all(rp_vec(args{1}), @ricemath.combinatorics.next_permutation);
%!    case 'necklaces'
%!      k = str2double(args{2});
%!      lists = rp_all(zeros(str2double(args{1}), 1), ...
%!                     @(x) ricemath.combinatorics.next_necklace(k, x));
%!    case 'integer_partitions'
%!      count = str2double(args{1});
%!      lists = rp_all(count * ones(count > 0, 1), ...
%!                     @ricemath.combinatorics.next_integer_partition);
%!    otherwise
%!      error('test_replay:unknown', 'no wrapper call is known for %s', name);
%!  end
%!  text = rp_lists(lists);
%!endfunction

%!function text = rp_run(name, args)
%!  % Run one row through the public wrappers; the result is comparison text.
%!  full = ['ricemath.combinatorics.' name];
%!  nums = cell(size(args));
%!  for i = 1:numel(args)
%!    if iscell(args{i})
%!      nums{i} = rp_vec(args{i});
%!    else
%!      nums{i} = str2double(args{i});
%!    end
%!  end
%!  switch rp_kind(name)
%!    case 'int'
%!      text = rp_u128(feval(full, nums{:}));
%!    case 'list'
%!      text = rp_list(feval(full, nums{:}));
%!    otherwise
%!      text = rp_run_lists(name, args);
%!  end
%!endfunction

%!function yes = rp_skip(args)
%!  % A decimal integer argument that a double cannot hold exactly cannot pass a wrapper.
%!  yes = false;
%!  for i = 1:numel(args)
%!    if ~iscell(args{i}) && ~strcmp(sprintf('%.0f', str2double(args{i})), args{i})
%!      yes = true;
%!    end
%!  end
%!endfunction

%!function note = rp_check(fields, args)
%!  % Replay one row; the note is '' when it matches the Rust core.
%!  name = strtok(fields{4}, ':');
%!  status = str2double(fields{7});
%!  note = '';
%!  if ~any(strcmp(fields{2}, {'text'}))
%!    note = sprintf('type %s is not replayed', fields{2});
%!    return
%!  end
%!  try
%!    got = rp_run(name, args);
%!  catch caught
%!    kinds = {'invalid_input', 'length', 'overflow', 'null_pointer', 'internal'};
%!    want = ['ricemath:combinatorics:' kinds{max(status, 1)}];
%!    if status == 0 || ~strcmp(caught.identifier, want)
%!      note = ['error ' caught.identifier ': ' caught.message];
%!    elseif any(strcmp(fields{8}, {'name', 'function'})) && isempty(strfind(caught.message, ': '))
%!      note = 'the detail field is empty';
%!    end
%!    return
%!  end
%!  if status ~= 0
%!    note = sprintf('status %d expected, none raised', status);
%!  else
%!    want = rp_expected(rp_tokens(fields{6}), rp_kind(name));
%!    if ~strcmp(got, want)
%!      note = sprintf('got %s, want %s', got(1:min(end, 60)), want(1:min(end, 60)));
%!    end
%!  end
%!endfunction

%!function [rows, total] = rp_load()
%!  [rows, total] = rp_read(rp_path());
%!endfunction

%!test
%! % The unset variable fails with a message that names it.
%! saved = getenv('RICEMATH_COMBINATORICS_RESULTS');
%! setenv('RICEMATH_COMBINATORICS_RESULTS', '');
%! message = '';
%! try
%!   rp_load();
%! catch caught
%!   message = caught.message;
%! end
%! setenv('RICEMATH_COMBINATORICS_RESULTS', saved);
%! assert(~isempty(strfind(message, 'RICEMATH_COMBINATORICS_RESULTS')));

%!test
%! % Every R line has the same status, result and detail field through the wrappers.
%! started = tic();
%! [rows, total] = rp_load();
%! replayed = 0;
%! skipped = {};
%! differences = {};
%! for i = 1:numel(rows)
%!   args = rp_args(rows{i}{5});
%!   if rp_skip(args)
%!     skipped{end + 1} = rows{i}{4};
%!     continue
%!   end
%!   note = rp_check(rows{i}, args);
%!   replayed = replayed + 1;
%!   if ~isempty(note)
%!     differences{end + 1} = sprintf('line %d, %s: %s', i, rows{i}{4}, note);
%!   end
%! end
%! printf('replayed %d, skipped %d, differences %d, END %d, %.1f s\n', replayed, ...
%!        numel(skipped), numel(differences), total, toc(started));
%! for i = 1:min(10, numel(differences))
%!   printf('difference: %s\n', differences{i});
%! end
%! assert(numel(differences), 0);
%! assert(replayed + numel(skipped), total);
%! assert(numel(rows), total);

%!test
%! % The rows with an argument above 2^53 that is not exact are skipped by this exact rule.
%! [rows, ~] = rp_load();
%! skipped = {};
%! for i = 1:numel(rows)
%!   if rp_skip(rp_args(rows{i}{5}))
%!     skipped{end + 1} = rows{i}{4};
%!   end
%! end
%! assert(skipped, {'gray_encode:787'});

%!test
%! % The bound functions that no fixture row runs. This list fails when it changes.
%! [rows, ~] = rp_load();
%! seen = cell(1, numel(rows));
%! for i = 1:numel(rows)
%!   seen{i} = strtok(rows{i}{4}, ':');
%! end
%! bound = ricemath_combinatorics_mex('functions')';
%! covered = [seen, {'next_integer_partition', 'next_necklace'}];
%! missing = sort(bound(~ismember(bound, covered)));
%! assert(missing, {'combination_unrank', 'gray_decode', 'is_even', 'next_combination', ...
%!                  'next_set_partition', 'permutation_unrank', 'prufer_decode', ...
%!                  'set_partition_unrank'});
