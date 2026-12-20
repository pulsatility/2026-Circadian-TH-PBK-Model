function reproduce_paper(options)
% REPRODUCE_PAPER Regenerate the paper's figures.
%
% From the archived simulations (the published figures):
%   reproduce_paper                              % every figure
%   reproduce_paper(Figures=["2" "6" "S1"])      % a subset
%
% From new simulations run on this machine:
%   reproduce_paper(Simulate=true)               % 1e4 samples per scenario
%   reproduce_paper(Simulate=true, Samples=1e6, Seed=7)
%
% Options:
%   Figures       figure labels to draw (default: all). Valid labels:
%                 2-10 and S1-S5.
%   Simulate      false (default): read the archived Monte Carlo runs in
%                 data/paper/. true: run new ones with run_monte_carlo and
%                 draw the figures from those.
%   Samples       samples per scenario when Simulate=true (default 1e4; the
%                 paper used 1e6). Runtime is linear in Samples.
%   Seed          random seed when Simulate=true (default 1)
%   OutputFolder  where figures are written (default: outputs/ in the repo)
%
% Figures are written to OutputFolder/figure_<label>/ as .fig, .png and .tif.
%
% Archived runs are not in git (about 870 MB). Download them from the
% dataset DOI in README.md into data/paper/ before the first run.
%
% See also: run_monte_carlo, build_figure_2_panels

arguments
    options.Figures (1,:) string = all_figure_labels()
    options.Simulate (1,1) logical = false
    options.Samples (1,1) double {mustBeInteger, mustBePositive} = 1e4
    options.Seed (1,1) double = 1
    options.OutputFolder (1,:) char = 'outputs'
end

root = fileparts(mfilename('fullpath'));
addpath(genpath(fullfile(root, 'config')));
addpath(genpath(fullfile(root, 'lib')));
addpath(genpath(fullfile(root, 'models')));

check_requirements();

% The archived runs did not store the liver T4 phase separately; the loader
% fills it from the RB phase, which was one shared draw (see data/README.md).
% That is known and expected here, so it is not repeated for every figure.
warning_state = warning('off', 'convert_legacy_results:inferredAlphaT4Liver');
restore_warning = onCleanup(@() warning(warning_state));

labels = upper(options.Figures);
unknown = setdiff(labels, all_figure_labels());
if ~isempty(unknown)
    error('reproduce_paper:figure', 'Unknown figure label(s): %s. Valid: %s.', ...
        strjoin(unknown, ', '), strjoin(all_figure_labels(), ', '));
end

plan = figure_plan();
plan = plan(ismember([plan.label], labels));

%% Locate or create the simulations these figures are drawn from
needed = unique([plan.scenarios]);
data = struct();
for k = 1:numel(needed)
    scenario = char(needed(k));
    if options.Simulate
        data.(scenario) = simulated_file(scenario, options.Samples, options.Seed);
    else
        data.(scenario) = archived_file(root, scenario);
    end
end

%% Draw
started = tic;
for f = plan
    fprintf('\n===== Figure %s =====\n', f.label);
    t = tic;
    args = {'OutputFolder', options.OutputFolder, 'CloseFigures', true};
    if f.uses_figure_4
        args = [args, {'Fig4DataPath', data.figure_4}]; %#ok<AGROW>
    end
    source = '';
    if f.scenario ~= ""
        source = data.(char(f.scenario));
    end
    f.generator(source, args{:});
    close all force;
    fprintf('Figure %s done in %.0f s\n', f.label, toc(t));
end
fprintf('\nAll %d figure(s) written under %s in %.1f min.\n', ...
    numel(plan), resolve_output_folder(options.OutputFolder), toc(started) / 60);
end

%% ------------------------------------------------------------------------
function labels = all_figure_labels()
labels = ["2" "3" "4" "5" "6" "7" "8" "9" "10" "S1" "S2" "S3" "S4" "S5"];
end

%% ------------------------------------------------------------------------
function plan = figure_plan()
% One row per figure: label, generator, the simulation it is drawn from, and
% whether it also reads the Figure 4 run (Figures 4, 5, 6 and S1 colour points
% by that run's fT4B phase range). Figure 2 needs no simulation.
rows = {
    "2",  @draw_figure_2,      "",         false
    "3",  @generate_figure_3,  "figure_3", false
    "4",  @generate_figure_4,  "figure_4", true
    "5",  @generate_figure_5,  "figure_5", true
    "6",  @generate_figure_6,  "figure_6", true
    "7",  @generate_figure_7,  "figure_6", false
    "8",  @generate_figure_8,  "figure_6", false
    "9",  @generate_figure_9,  "figure_6", false
    "10", @generate_figure_10, "figure_6", false
    "S1", @generate_figure_s1, "figure_6", true
    "S2", @generate_figure_s2, "figure_6", false
    "S3", @generate_figure_s3, "figure_6", false
    "S4", @generate_figure_s4, "figure_6", false
    "S5", @generate_figure_s5, "figure_6", false
};
plan = cell2struct(rows, {'label', 'generator', 'scenario', 'uses_figure_4'}, 2)';
for k = 1:numel(plan)
    scenarios = plan(k).scenario;
    if plan(k).uses_figure_4
        scenarios = [scenarios, "figure_4"]; %#ok<AGROW>
    end
    plan(k).scenarios = unique(scenarios(scenarios ~= ""));
end
end

%% ------------------------------------------------------------------------
function draw_figure_2(~, varargin)
% Figure 2 needs no Monte Carlo: its panels come from a deterministic sweep.
% The tiles go beside the figures, in OutputFolder/figure_2_compass/.
opts = struct(varargin{:});
compass_folder = fullfile(resolve_output_folder(opts.OutputFolder), 'figure_2_compass');
build_figure_2_panels(compass_folder);
generate_figure_2(varargin{:}, 'CompassFolder', compass_folder);
end

%% ------------------------------------------------------------------------
function path = archived_file(root, scenario)
path = fullfile(root, 'data', 'paper', [scenario '_simulation.mat']);
if ~isfile(path)
    error('reproduce_paper:missingData', ...
        ['Archived simulation not found:\n  %s\n' ...
         'Download the dataset (DOI in README.md) into data/paper/, ' ...
         'or run with Simulate=true to create new runs.'], path);
end
end

%% ------------------------------------------------------------------------
function path = simulated_file(scenario, n_samples, seed)
% Reuse a run with the same scenario, sample count and seed if one exists.
path = resolve_output_folder(fullfile('data', 'current', ...
    sprintf('%s_%d_seed%d.mat', scenario, n_samples, seed)));
if isfile(path)
    fprintf('Using existing run %s\n', path);
else
    fprintf('\n===== Simulating %s: %d samples, seed %d =====\n', scenario, n_samples, seed);
    [~, path] = run_monte_carlo(scenario, 'Samples', n_samples, ...
        'Seed', seed, 'SaveTo', path);
end
end

%% ------------------------------------------------------------------------
function check_requirements()
required = {
    'Control System Toolbox', 'Control_Toolbox', 'ss, bode'
    'Optimization Toolbox',   'Optimization_Toolbox', 'fsolve'
};
installed = {ver().Name};
missing = {};
for k = 1:size(required, 1)
    if ~ismember(required{k, 1}, installed) || ~license('test', required{k, 2})
        missing{end+1} = sprintf('  %s (for %s)', required{k, 1}, required{k, 3}); %#ok<AGROW>
    end
end
if ~isempty(missing)
    error('reproduce_paper:toolbox', 'Missing MATLAB toolboxes:\n%s', strjoin(missing, newline));
end
end
