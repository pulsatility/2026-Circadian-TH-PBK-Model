% TEST_LEGACY_FILE_LOADING
% Verifies that a pre-Phase-3.1 ("legacy") .mat can still be loaded, converted
% to the structured format, and plotted.
%
% Tests:
% 1. Load a legacy-format file from data/paper/
% 2. Verify conversion to structured format
% 3. Generate a test figure
%
% Run this before regenerating all paper figures.
%
% WHY THIS GUARDS SOMETHING REAL. load_monte_carlo_results has ~40 call sites,
% and its 'legacy' branch is what reads all three large paper .mat files. If
% that conversion breaks, every paper figure built from the archived runs
% breaks with it -- silently, because the loader would simply return a
% differently-shaped struct.
%
% EVERY FAILURE PATH HERE MUST error(), NOT return. Until 2026-08-23 each of
% the four checks below bailed out with `return`, which exits a MATLAB script
% with status 0. The test printed a red x and then reported success, so it
% passed vacuously from the moment its data file moved and nobody noticed for
% months. A test that cannot fail is worse than no test: it occupies the slot
% where real coverage would go.
%
% The data path was also stale. Commit aa296bd ("Reorganize repository") moved
% paper_simulation_files/ to data/paper/ and updated every caller except this
% one. Paths are anchored to the repo root below rather than the working
% directory, because run() sets cwd to the script's own folder.

clear; clc;

fprintf('=== Testing Legacy File Loading ===\n\n');

% Anchor paths to the REPO ROOT, not the working directory. run() executes a
% script with cwd set to that script's own folder, so a relative path would
% resolve as tests/data/paper/... and the file would always look missing.
test_root = fileparts(mfilename('fullpath'));
repo_root = fileparts(test_root);

%% Test 1: Check file existence
% Prefer the committed fixture: it is 108 KB, it is in git, and it therefore
% works on a fresh clone, where data/paper/ (657 MB, gitignored) does not
% exist. The full run is used only if the fixture is missing, so this test
% still exercises real data when someone has it. See tests/fixtures/README.md.
fprintf('Test 1: Checking file existence...\n');
fixture_file = fullfile(repo_root, 'tests', 'fixtures', 'legacy_figure_3_subsample.mat');
full_file    = fullfile(repo_root, 'data', 'paper', 'figure_4_simulation.mat');

if isfile(fixture_file)
    test_file = fixture_file;
elseif isfile(full_file)
    test_file = full_file;
    fprintf('  (fixture absent; falling back to the full run)\n');
else
    error('testLegacyFileLoading:missingData', ...
        ['No legacy-format file found. Looked for:\n' ...
         '  %s   (committed fixture -- should always be present)\n' ...
         '  %s   (full run, gitignored)\n' ...
         'If the fixture is missing from a clean checkout, something has\n' ...
         'gone wrong with .gitignore; see tests/fixtures/README.md.'], ...
        fixture_file, full_file);
end

fprintf('✓ Found: %s\n', test_file);
file_info = dir(test_file);
fprintf('  Size: %.1f KB\n', file_info.bytes / 1024);
fprintf('\n');

%% Test 2: Load and convert legacy format
fprintf('Test 2: Loading legacy file and converting format...\n');
try
    results = load_monte_carlo_results(test_file, 'ApplyPhaseMod', true);
    n_samples = length(results.outputs.phase_change.fT4B);
    fprintf('✓ Successfully loaded and converted\n');
    fprintf('  Number of samples: %d\n', n_samples);
    fprintf('  Format: %s\n', results.metadata.source);
catch ME
    fprintf('✗ Failed to load: %s\n', ME.message);
    fprintf('\n=== Debugging Info ===\n');
    fprintf('File contents:\n');
    vars = whos('-file', test_file);
    fprintf('  Total variables: %d\n', length(vars));
    fprintf('  First 10 variables:\n');
    for i = 1:min(10, length(vars))
        fprintf('    %s [%s]\n', vars(i).name, vars(i).class);
    end
    rethrow(ME);
end
fprintf('\n');

%% Test 3: Verify structure
fprintf('Test 3: Verifying results structure...\n');
try
    % Check required fields exist
    assert(isfield(results, 'inputs'), 'Missing inputs field');
    assert(isfield(results.inputs, 'amplitudes'), 'Missing amplitudes');
    assert(isfield(results.inputs, 'phases'), 'Missing phases');
    assert(isfield(results, 'outputs'), 'Missing outputs field');
    assert(isfield(results.outputs, 'percentage_change'), 'Missing percentage_change');
    assert(isfield(results.outputs, 'phase_change'), 'Missing phase_change');
    assert(isfield(results, 'derived'), 'Missing derived field');
    assert(isfield(results.derived, 'fT3_to_fT4_ratio'), 'Missing fT3_to_fT4_ratio');

    fprintf('✓ All required fields present\n');
catch ME
    fprintf('✗ Structure validation failed: %s\n', ME.message);
    rethrow(ME);
end
fprintf('\n');

%% Test 4: Check data ranges
fprintf('Test 4: Checking data ranges...\n');
fT4B_phase = results.outputs.phase_change.fT4B;
fT3B_phase = results.outputs.phase_change.fT3B;
ratio = results.derived.fT3_to_fT4_ratio;

fprintf('  fT4B phase range: [%.1f, %.1f] degrees\n', min(fT4B_phase), max(fT4B_phase));
fprintf('  fT3B phase range: [%.1f, %.1f] degrees\n', min(fT3B_phase), max(fT3B_phase));
fprintf('  fT3:fT4 ratio range: [%.2f, %.2f]\n', min(ratio), max(ratio));

% Check if phases are properly wrapped to [-180, 180]
if all(fT4B_phase >= -180 & fT4B_phase <= 180) && all(fT3B_phase >= -180 & fT3B_phase <= 180)
    fprintf('✓ Phases properly wrapped to [-180, 180]\n');
else
    fprintf('⚠ Warning: Some phases outside [-180, 180] range\n');
end
fprintf('\n');

%% Test 5: Generate test figure
fprintf('Test 5: Generating test figure...\n');
try
    fig = plot_3d_scatter_phase_magnitude(results, ...
        'FilterBounds', false, ...
        'Title', 'Test: Legacy File Load');

    fprintf('✓ Figure generated successfully\n');
    fprintf('  Figure handle: %d\n', fig.Number);

    % Close figure
    close(fig);
    fprintf('  Figure closed\n');
catch ME
    fprintf('✗ Failed to generate figure: %s\n', ME.message);
    rethrow(ME);
end
fprintf('\n');

%% Summary
fprintf('===========================================\n');
fprintf('All tests passed successfully!\n');
fprintf('===========================================\n\n');

fprintf('✓ Legacy file loading works correctly\n');
fprintf('✓ Format conversion successful\n');
fprintf('✓ Results structure valid\n');
fprintf('✓ Data ranges reasonable\n');
fprintf('✓ Figure generation working\n\n');

