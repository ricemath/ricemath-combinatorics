function varargout = ricemath_combinatorics_call(name, varargin)
    % RICEMATH_COMBINATORICS_CALL Call the MEX gateway of ricemath.combinatorics.
    %   RESULT = ricemath_combinatorics_call(NAME, ARG1, ...) converts every
    %   numeric input to double and calls the C library through the gateway.
    %   Errors: ricemath:combinatorics:<kind> (see the wrappers).
    %
    %   Copyright (c) 2026 Kevin J. Rice

    args = cell(size(varargin));
    for i = 1:numel(varargin)
        value = varargin{i};
        if isnumeric(value) || islogical(value)
            args{i} = double(value);
        else
            args{i} = value;
        end
    end
    [varargout{1:max(nargout, 1)}] = ricemath_combinatorics_mex(name, args{:});
end
