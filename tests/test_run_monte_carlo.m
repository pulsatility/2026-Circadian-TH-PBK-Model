% TEST_RUN_MONTE_CARLO
% run_monte_carlo is reproducible from its seed and saves a file the figure
% generators can read.
%
% WHY THIS EXISTS. The archived paper runs predate seeding, so they can only be
% reproduced statistically. New runs are meant to be exact: anyone with the
% same scenario, sample count, seed and MATLAB release gets the same numbers.
% This pins that promise, and that a saved run loads back unchanged through
% load_monte_carlo_results, which every generator uses.
%
% Needs no data/ but solves the model to steady state, and the ODE for the
% run's few valid samples (~1-2 min). Slow tier.
%
% Usage:
%   run('tests/test_run_monte_carlo.m')

fprintf('=== run_monte_carlo ===\n\n');

n = 200;
a = run_monte_carlo('figure_6', 'Samples', n, 'Seed', 3, 'SaveTo', '');
b = run_monte_carlo('figure_6', 'Samples', n, 'Seed', 3, 'SaveTo', '');
c = run_monte_carlo('figure_6', 'Samples', n, 'Seed', 4, 'SaveTo', '');

failures = {};
if ~isequal(a.inputs.amplitudes, b.inputs.amplitudes) || ~isequal(a.outputs, b.outputs)
    failures{end+1} = 'same seed gave different samples or outputs';
end
if isequal(a.inputs.amplitudes, c.inputs.amplitudes)
    failures{end+1} = 'different seeds gave identical samples';
end
if numel(a.outputs.percentage_change.fT4B) ~= n
    failures{end+1} = sprintf('expected %d samples, got %d', n, numel(a.outputs.percentage_change.fT4B));
end

% Save and load back through the loader the generators use.
tmp = [tempname '.mat'];
cleanup = onCleanup(@() delete(tmp));
[~, saved] = run_monte_carlo('figure_4', 'Samples', 50, 'Seed', 1, 'SaveTo', tmp);
loaded = load_monte_carlo_results(saved);
if ~isequal(loaded.inputs.metadata.seed, 1) || ~strcmp(loaded.inputs.metadata.scenario, 'figure4')
    failures{end+1} = 'saved run lost its seed or scenario';
end

% Drawing Figure S3 for a new run must leave the deposited ODE cache alone and
% cache the new run in data/current/. It once wrote over data/paper/, which
% replaced the 17,092-sample cache with a 10,000-sample run's 176.
repo = fileparts(fileparts(mfilename('fullpath')));
paper_cache = fullfile(repo, 'data', 'paper', 'figure_s3_ode_cache.mat');
run_cache   = fullfile(repo, 'data', 'current', 'figure_s3_ode_cache.mat');
paper_before = file_bytes(paper_cache);
run_backup = [tempname '.mat'];
had_run_cache = isfile(run_cache);
if had_run_cache
    copyfile(run_cache, run_backup);
end
restore_run_cache = onCleanup(@() restore_file(run_cache, run_backup, had_run_cache));
out_dir = tempname;
cleanup_out = onCleanup(@() rmdir(out_dir, 's'));
generate_figure_s3(a, 'OutputFolder', out_dir, 'CloseFigures', true);
if ~isequal(file_bytes(paper_cache), paper_before)
    failures{end+1} = 'drawing Figure S3 for a new run changed data/paper/figure_s3_ode_cache.mat';
end
if ~isfile(run_cache)
    failures{end+1} = 'the new run''s ODE cache was not written to data/current/';
else
    written = load(run_cache, 'n_samples');
    if written.n_samples ~= n
        failures{end+1} = 'data/current ODE cache does not belong to the new run';
    end
end

% Unknown scenarios are rejected, not silently defaulted.
try
    run_monte_carlo('figure_7', 'Samples', 1, 'SaveTo', '');
    failures{end+1} = 'unknown scenario was accepted';
catch err
    if ~strcmp(err.identifier, 'run_monte_carlo:scenario')
        failures{end+1} = ['unknown scenario raised ' err.identifier];
    end
end

if ~isempty(failures)
    fprintf('  FAIL  %s\n', failures{:});
    error('testRunMonteCarlo:failures', 'TEST_RUN_MONTE_CARLO: %d check(s) failed.', numel(failures));
end
fprintf('TEST_RUN_MONTE_CARLO: PASS\n');

function bytes = file_bytes(path)
% Contents of a file, or [] if it does not exist.
bytes = [];
if isfile(path)
    fid = fopen(path, 'r');
    bytes = fread(fid, Inf, '*uint8');
    fclose(fid);
end
end

function restore_file(path, backup, existed)
% Put back the data/current cache this test displaced.
if existed
    movefile(backup, path, 'f');
elseif isfile(path)
    delete(path);
end
end
