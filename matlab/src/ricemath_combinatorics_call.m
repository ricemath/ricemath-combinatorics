function varargout = ricemath_combinatorics_call(varargin)
    % RICEMATH_COMBINATORICS_CALL Call the MEX gateway of ricemath.combinatorics.
    %   RESULT = ricemath_combinatorics_call(NAME, ARG1, ...) converts every
    %   numeric input to double and calls the C library through the gateway.
    %
    %   [OUT..., ERR] = ricemath_combinatorics_call(NARGOUT, NATURAL, NAME, ARG1, ...)
    %   is the form of the wrappers. NARGOUT is the output count of the wrapper and
    %   NATURAL is the number of results of the function. With NARGOUT <= NATURAL a C
    %   status throws the error ricemath:combinatorics:<kind name>. With more outputs
    %   the call never throws for a C status: every result is [] and ERR is a struct
    %   with status, kind_name, message, name and reason. On success ERR is [].
    %
    %   Copyright (c) 2026 Kevin J. Rice

    if ischar(varargin{1})
        old_args = convert(varargin(2:end));
        [varargout{1:max(nargout, 1)}] = ricemath_combinatorics_mex(varargin{1}, old_args{:});
        return
    end
    wrapper_nargout = varargin{1};
    natural = varargin{2};
    name = varargin{3};
    args = convert(varargin(4:end));
    results = cell(1, natural);
    try
        [results{:}] = ricemath_combinatorics_mex(name, args{:});
    catch caught
        kinds = {'invalid_input', 'length', 'overflow', 'null_pointer', 'internal'};
        prefix = 'ricemath:combinatorics:';
        position = find(strcmp(caught.identifier, strcat(prefix, kinds)), 1);
        if wrapper_nargout <= natural || isempty(position)
            rethrow(caught);
        end
        varargout = [cell(1, natural), {error_struct(position, kinds{position}, caught.message)}];
        return
    end
    varargout = [results, {[]}];
end

function args = convert(values)
    args = cell(size(values));
    for i = 1:numel(values)
        value = values{i};
        if isnumeric(value) || islogical(value)
            args{i} = double(value);
        else
            args{i} = value;
        end
    end
end

function err = error_struct(status, kind_name, message)
    % The gateway message is "<name>: <reason>" (Octave puts the name of the MEX file
    % before it); split it at the first colon.
    message = regexprep(message, '^ricemath_combinatorics_mex: ', '');
    split = strfind(message, ': ');
    name = '';
    reason = message;
    if ~isempty(split)
        name = message(1:split(1) - 1);
        reason = message(split(1) + 2:end);
    end
    err = struct('status', status, 'kind_name', kind_name, 'message', message, ...
                 'name', name, 'reason', reason);
end
