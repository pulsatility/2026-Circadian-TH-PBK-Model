function [results, save_path] = run_monte_carlo(scenario, varargin)
% RUN_MONTE_CARLO Sample circadian inputs and compute the 24 h response of each.
%
% Draws random amplitudes (beta) and phases (alpha) for the circadian inputs
% that a scenario lets oscillate, then reads off the amplitude and phase of
% every model output at the 24 h frequency from the linearised model. This is
% the simulation behind Figures 3-10 and S1-S5.
%
% Syntax:
%   results = run_monte_carlo('figure_6')
%   results = run_monte_carlo('figure_6', 'Samples', 1e4, 'Seed', 1)
%   results = run_monte_carlo('figure_5', 'Samples', 1e4, ...
%       'phase_de_novo_range', [-90 90])   % any generate_monte_carlo_parameters option
%   [results, save_path] = run_monte_carlo(...)
%
% Scenarios (which inputs oscillate):
%   'figure_3'  T3 and T4 de novo synthesis only, one shared phase; only T4's
%               amplitude is sampled (T3's is fixed at 1)
%   'figure_4'  T3 + T4 de novo synthesis and intrathyroidal conversion,
%               de novo and conversion share one phase
%   'figure_5'  as figure_4, with independent phases
%   'figure_6'  every synthesis and conversion process, independent phases
%
% Name-value options:
%   'Samples'  number of parameter sets (default 1e4; the paper used 1e6)
%   'Seed'     random seed (default 1). The same seed, sample count and
%              scenario give bit-identical results on the same MATLAB release.
%   'SaveTo'   .mat path, relative paths resolve against the repo root
%              (default data/current/<scenario>_<samples>_seed<seed>.mat;
%              pass '' to skip saving)
%   Any other name-value pair is passed to generate_monte_carlo_parameters,
%   to build a scenario of your own (see help generate_monte_carlo_parameters).
%
% Outputs:
%   results    struct with .inputs (sampled alpha/beta), .outputs
%              (percentage_change and phase_change per output), .derived and
%              .metadata. Every figure generator accepts it or its .mat path.
%   save_path  where results were saved ('' if not saved)
%
% Runtime scales linearly with Samples: run a small count first and read the
% ETA it prints.
%
% See also: reproduce_paper, generate_monte_carlo_parameters, run_bode_monte_carlo

scenario_keys = struct('figure_3', 'figure3', 'figure_4', 'figure4', ...
                       'figure_5', 'figure5', 'figure_6', 'figure6');
if ~ischar(scenario) && ~isstring(scenario)
    error('run_monte_carlo:scenario', 'Scenario must be text, e.g. ''figure_6''.');
end
scenario = char(scenario);
if ~isfield(scenario_keys, scenario)
    error('run_monte_carlo:scenario', 'Unknown scenario ''%s''. Use one of: %s.', ...
        scenario, strjoin(fieldnames(scenario_keys), ', '));
end

p = inputParser;
p.KeepUnmatched = true;
addParameter(p, 'Samples', 1e4, @(x) isnumeric(x) && isscalar(x) && x >= 1 && x == round(x));
addParameter(p, 'Seed', 1, @(x) isnumeric(x) && isscalar(x));
addParameter(p, 'SaveTo', 'default', @(x) ischar(x) || isstring(x));
parse(p, varargin{:});
n_samples = p.Results.Samples;
seed = p.Results.Seed;
extra = namedargs2cell(p.Unmatched);

save_path = char(p.Results.SaveTo);
if strcmp(save_path, 'default')
    save_path = fullfile('data', 'current', ...
        sprintf('%s_%d_seed%d.mat', scenario, n_samples, seed));
end
if ~isempty(save_path)
    save_path = resolve_output_folder(save_path);
end

%% Model at steady state, linearised
cfg = config_pbk_analysis();
[param, y0] = initialize_pbk_model();
fsolve_options = optimoptions('fsolve', 'Display', 'off', 'MaxIterations', 1000);
[A, C, D, steady_state_level, ref_values, y_ss] = ...
    setup_state_space_matrices(param, y0, fsolve_options);

%% Sample inputs and compute the response
mc_params = generate_monte_carlo_parameters(ref_values, cfg, n_samples, ...
    'scenario', scenario_keys.(scenario), 'seed', seed, extra{:});
results = run_bode_monte_carlo(A, C, D, steady_state_level, mc_params, y_ss, param, cfg);

%% Save
if ~isempty(save_path)
    save_dir = fileparts(save_path);
    if ~exist(save_dir, 'dir')
        mkdir(save_dir);
    end
    save(save_path, 'results', '-v7.3');
    fprintf('Saved %d samples to %s\n', n_samples, save_path);
end
end
