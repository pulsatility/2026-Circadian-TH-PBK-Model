% TEST_OUTPUT_PATH_RESOLUTION
% Output folders must resolve against the repo root, never the working
% directory.
%
% This pins the bug that split the repo in two. Every generator defaults
% 'OutputFolder' to the relative 'outputs', and the old code resolved it with
% fullfile(pwd, output_folder). Run a workflow from the repo root and figures
% landed in outputs/. Run the same script from workflows/ and the SAME call
% wrote workflows/outputs/ instead.
% Two trees both claiming to hold "the" figures, drifting apart silently.
%
% The checks below deliberately cd somewhere else before resolving, because a
% test that only ever runs from the repo root cannot tell the two behaviours
% apart -- pwd and the repo root are the same folder there, so the old broken
% code would have passed too.
%
% Fails by throwing (a bare `return` would exit 0 and report success).

root_dir = fileparts(fileparts(mfilename('fullpath')));
addpath(genpath(fullfile(root_dir, 'config')));
addpath(genpath(fullfile(root_dir, 'lib')));
addpath(genpath(fullfile(root_dir, 'models')));

fprintf('=== Output path resolution ===\n\n');

results = cell(0, 2);
original_dir = pwd;
cleanup = onCleanup(@() cd(original_dir));

expected = fullfile(root_dir, 'outputs');

%% 1. Relative paths ignore pwd
% Resolve the same relative folder from several working directories. Every
% answer must be the repo-root outputs/, not a folder under the cwd.
probe_dirs = {root_dir, fullfile(root_dir, 'workflows'), ...
              fullfile(root_dir, 'lib'), tempdir};

for k = 1:numel(probe_dirs)
    probe = probe_dirs{k};
    if ~exist(probe, 'dir')
        continue
    end
    cd(probe);
    got = resolve_output_folder('outputs');
    results(end+1, :) = { ...
        sprintf('relative ''outputs'' from %s', shorten(probe, root_dir)), ...
        strcmp(clean_path(got), clean_path(expected))}; %#ok<SAGROW>
end

cd(original_dir);

%% 2. repo_root is itself pwd-independent
cd(tempdir);
root_from_temp = repo_root();
cd(original_dir);
results(end+1, :) = {'repo_root() is the same from tempdir', ...
    strcmp(clean_path(root_from_temp), clean_path(root_dir))};

%% 3. Absolute paths pass through untouched
% A caller who asks for a specific folder must still get exactly that folder.
abs_in = fullfile(tempdir, 'pbk_abs_probe');
results(end+1, :) = {'absolute path is returned unchanged', ...
    strcmp(clean_path(resolve_output_folder(abs_in)), clean_path(abs_in))};

%% 4. Empty input is preserved
% Callers opt out by passing '', and that must not become the repo root.
results(end+1, :) = {'empty input stays empty', ...
    isempty(resolve_output_folder(''))};

%% 5. The nested figure subfolder lands under the repo root
% This is the shape the generators actually build: <OutputFolder>/figure_N.
cd(fullfile(root_dir, 'workflows'));
nested = fullfile(resolve_output_folder('outputs'), 'figure_3');
cd(original_dir);
results(end+1, :) = {'nested figure_3 folder is under the repo root', ...
    strcmp(clean_path(nested), clean_path(fullfile(expected, 'figure_3')))};

%% 6. No stray workflows/outputs/ is left in the repo
% The old behaviour recreated this folder on any run from workflows/.
results(end+1, :) = {'no workflows/outputs/ directory exists', ...
    ~exist(fullfile(root_dir, 'workflows', 'outputs'), 'dir')};

%% Report
n_pass = 0;
for i = 1:size(results, 1)
    if results{i, 2}
        fprintf('  PASS  %s\n', results{i, 1});
        n_pass = n_pass + 1;
    else
        fprintf('  FAIL  %s\n', results{i, 1});
    end
end

n_total = size(results, 1);
fprintf('\n=== %d passed, %d failed ===\n', n_pass, n_total - n_pass);

if n_pass < n_total
    error('test_output_path_resolution:Failed', ...
        '%d of %d output-path checks failed.', n_total - n_pass, n_total);
end

fprintf('TEST_OUTPUT_PATH_RESOLUTION: PASS\n');


function out = clean_path(p)
% CLEAN_PATH Strip a trailing filesep so path comparisons are not tripped by it.
out = char(p);
if ~isempty(out) && out(end) == filesep
    out = out(1:end-1);
end
end


function out = shorten(p, root_dir)
% SHORTEN Render a probe directory compactly for the result line.
if strncmp(p, root_dir, numel(root_dir))
    tail = p(numel(root_dir)+1:end);
    if isempty(tail)
        out = '<root>';
    else
        out = ['<root>' tail];
    end
else
    out = p;
end
end
