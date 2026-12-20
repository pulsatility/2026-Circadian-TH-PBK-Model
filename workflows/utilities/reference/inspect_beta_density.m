% INSPECT_BETA_DENSITY
% Utility script: 2D histogram (density) view of Figure 6 panels G, H and I.
%
% Figure 6 G/H/I are log-log scatters of the three pairwise beta amplitudes,
% split into Royal Blue (T4 phase within the Figure 4 T4 phase range) and
% Forest Green (outside it). At a million samples those two clouds overplot:
% whichever is drawn last hides the other, and the dense core saturates. This
% script re-bins the SAME points with histcounts2 in log10 space and draws each
% group as its own density map, so relative occupancy is visible where the
% scatter is opaque. It also prints per-panel bin occupancy.
%
% This is a diagnostic/inspection view, not a paper panel -- Figure 6 itself is
% unchanged. Output goes to outputs/beta_density/.
%
% Usage:
%   1. (Optionally) edit the configuration block below
%   2. Run this script (F5 or Run button), or type: inspect_beta_density

clear; clc;

%% Setup MATLAB Paths (Auto-configured)
% Get root directory (works for scripts, unlike mfilename)
% Anchored to this file's own location, not pwd. The old form walked up one
% level from pwd, which is correct from workflows/ but leaves root_dir at
% workflows/ when the script is run from the repo root -- every path built
% from it then pointed at workflows/data/, workflows/outputs/ and so on.
root_dir = fileparts(fileparts(fileparts(fileparts(mfilename('fullpath')))));

% Add all necessary folders to path
addpath(genpath(fullfile(root_dir, 'config')));
addpath(genpath(fullfile(root_dir, 'lib')));
addpath(genpath(fullfile(root_dir, 'models')));
rehash path  % Force MATLAB to update function cache
fprintf('✓ Paths configured\n\n');

fprintf('=== Beta Amplitude Density (Figure 6 G/H/I) ===\n\n');

%% Configuration

% Figure 6 data (all processes oscillate) -- the same dataset the panels use
dataset_file = fullfile(root_dir, 'data', 'paper', 'figure_6_simulation.mat');

% Which group to render:
%   'both'    - blue and green density maps side by side per panel
%   'within'  - only points inside the Figure 4 T4 phase range
%   'outside' - only points outside it
group_mode = 'both';

% Bins per axis. 60 resolves the wedge without leaving most bins empty at 1M
% samples; raise it for a finer map, lower it for a smoother one.
n_bins = 60;

% Save the panels to outputs/beta_density/?
save_figures = true;

% Close the figures after saving?
close_figures = false;

%% Load data
fprintf('Loading: %s\n', dataset_file);
if ~exist(dataset_file, 'file')
    error('inspect_beta_density:DatasetNotFound', ...
        'Dataset not found: %s', dataset_file);
end

% ApplyPhaseMod wraps phases exactly once (PHASE_MOD is not idempotent).
results = load_monte_carlo_results(dataset_file, 'ApplyPhaseMod', true);
fprintf('✓ Loaded successfully\n\n');

%% Build the density panels
cfg = config_beta_density();
cfg.bins.n_bins = n_bins;

[figG, figH, figI, stats] = plot_beta_density(results, ...
    'Config', cfg, ...
    'Group', group_mode);

%% Report
fprintf('\n=== Summary ===\n');
fprintf('Valid points:          %d\n', stats.n_valid);
fprintf('Within Fig 4 T4 range: %d (%.1f%%)\n', ...
    stats.n_within, 100 * stats.n_within / stats.n_valid);
fprintf('Outside Fig 4 range:   %d (%.1f%%)\n', ...
    stats.n_outside, 100 * stats.n_outside / stats.n_valid);
fprintf('Fig 4 T4 phase range:  [%.2f°, %.2f°]\n', ...
    stats.fig4_T4_range(1), stats.fig4_T4_range(2));
fprintf('Bins per axis:         %d\n\n', stats.n_bins);

for ip = 1:numel(stats.panels)
    panel = stats.panels(ip);
    fprintf('Panel %s:\n', panel.letter);
    for ig = 1:numel(panel.groups)
        g = panel.groups(ig);
        fprintf('  %-26s %8d points, %5d/%d bins (%.1f%%), max bin %d\n', ...
            g.name, g.n_points, g.n_occupied_bins, g.n_total_bins, ...
            100 * g.n_occupied_bins / g.n_total_bins, g.max_bin_count);
    end
end

%% Save
if save_figures
    % outputs/ subfolders are created just-in-time, not pre-created.
    output_folder = fullfile(root_dir, 'outputs', 'exploratory', 'beta_density');
    if ~exist(output_folder, 'dir')
        mkdir(output_folder);
    end

    fprintf('\nSaving to: %s\n', output_folder);

    % 'both' puts two maps AND two colorbars side by side, which does not fit the
    % single-column default width -- the decade tick labels collide. Export at
    % double-column width in that mode; a single group keeps the standard width.
    if strcmp(group_mode, 'both')
        width_args = {'WidthIn', 7.09};   % 180 mm double column
    else
        width_args = {};                  % config default (88 mm single column)
    end

    panel_figs = {figG, figH, figI};
    panel_names = {'Figure_6G_beta_density', ...
                   'Figure_6H_beta_density', ...
                   'Figure_6I_beta_density'};
    for k = 1:numel(panel_figs)
        export_figure_publication(panel_figs{k}, ...
            fullfile(output_folder, panel_names{k}), ...
            'PanelType', 'landscape', 'Format', 'both', width_args{:});
    end
end

if close_figures
    close([figG figH figI]);
end

fprintf('\n=== Done ===\n');
