function tarball = build_pkg(out_dir, mex_file)
    % BUILD_PKG Build the Octave package tarball ricemath-combinatorics-<version>.tar.gz.
    %
    %   TARBALL = build_pkg(OUT_DIR, MEX_FILE) copies the sources, the generated package folder,
    %   the MEX file, DESCRIPTION, an INDEX and the licence files into a staging folder under
    %   OUT_DIR, and writes the tarball in OUT_DIR. It writes nothing into the source tree.
    %
    %   Copyright (c) 2026 Kevin J. Rice

    here = fileparts(mfilename('fullpath'));
    root = fullfile(here, '..', '..');
    version = read_version(root, fullfile(here, 'DESCRIPTION'));
    name = ['ricemath-combinatorics-' version];
    stage = fullfile(out_dir, 'stage');
    top = fullfile(stage, name);
    inst = fullfile(top, 'inst');
    mkdir_checked(inst);
    copy_checked(fullfile(here, 'DESCRIPTION'), top);
    copy_checked(fullfile(root, 'LICENSE-MIT'), fullfile(top, 'COPYING'));
    copy_checked(fullfile(root, 'LICENSE-MIT'), top);
    copy_checked(fullfile(root, 'LICENSE-APACHE'), top);
    copy_checked(fullfile(root, 'matlab', 'src', '*.m'), inst);
    copy_checked(fullfile(root, 'matlab', 'generated', '+ricemath'), inst);
    copy_checked(mex_file, inst);
    write_index(root, fullfile(top, 'INDEX'));
    tar(fullfile(out_dir, [name '.tar']), name, stage);
    files = gzip(fullfile(out_dir, [name '.tar']));
    tarball = files{1};
end

function version = read_version(root, description)
    cargo = fileread(fullfile(root, 'Cargo.toml'));
    tok = regexp(cargo, 'version\s*=\s*"([^"]+)"', 'tokens', 'once');
    desc = regexp(fileread(description), 'Version:\s*(\S+)', 'tokens', 'once');
    if isempty(tok) || isempty(desc) || ~strcmp(tok{1}, desc{1})
        error('build_pkg:version', 'DESCRIPTION Version must equal the Cargo.toml version');
    end
    version = tok{1};
end

function mkdir_checked(folder)
    [ok, msg] = mkdir(folder);
    if ~ok
        error('build_pkg:mkdir', 'cannot make %s: %s', folder, msg);
    end
end

function copy_checked(source, target)
    [ok, msg] = copyfile(source, target);
    if ~ok
        error('build_pkg:copy', 'cannot copy %s: %s', source, msg);
    end
end

function write_index(root, index_file)
    script = fullfile(root, 'tools', 'matlab', 'gen_mex.py');
    [status, text] = system(['python3 -I "' script '" --list']);
    if status ~= 0
        error('build_pkg:index', 'gen_mex.py --list failed: %s', text);
    end
    names = strsplit(strtrim(text), "\n");
    fid = fopen(index_file, 'w');
    if fid < 0
        error('build_pkg:index', 'cannot write %s', index_file);
    end
    fprintf(fid, 'ricemath-combinatorics >> Combinatorics\nFunctions\n');
    fprintf(fid, '  ricemath.combinatorics.%s\n', names{:});
    fprintf(fid, '  ricemath.combinatorics.version\n');
    fclose(fid);
end
