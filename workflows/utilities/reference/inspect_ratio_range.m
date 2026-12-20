% INSPECT_RATIO_RANGE
% Diagnostic script to determine the actual range of fT3:fT4 ratio
% in Monte Carlo results to set appropriate z-axis limits
%
% Usage:
%   1. Edit dataset_file below to point to your data
%   2. Run this script
%   3. Use suggested z-limits in plotting functions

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

fprintf('=== Inspecting fT3:fT4 Ratio Range ===\n\n');

%% Configuration
% Choose which dataset to inspect (using absolute path from root)
dataset_file = fullfile(root_dir, 'data', 'paper', 'figure_4_simulation.mat');

%% Load data
fprintf('Loading: %s\n', dataset_file);
try
    results = load_monte_carlo_results(dataset_file, 'ApplyPhaseMod', false);
    fprintf('✓ Loaded successfully\n\n');
catch ME
    fprintf('✗ Failed to load: %s\n', ME.message);
    return;
end

%% Extract ratio data
if isfield(results, 'derived') && isfield(results.derived, 'fT3_to_fT4_ratio')
    ratio = results.derived.fT3_to_fT4_ratio;
else
    % Calculate from percentage changes
    fT3B_pct = results.outputs.percentage_change.fT3B;
    fT4B_pct = results.outputs.percentage_change.fT4B;
    ratio = fT3B_pct ./ fT4B_pct;
end

n_samples = length(ratio);
fprintf('Total samples: %d\n\n', n_samples);

%% Remove invalid values (NaN, Inf, zero, negative)
valid_mask = isfinite(ratio) & ratio > 0;
n_invalid = sum(~valid_mask);

if n_invalid > 0
    fprintf('⚠ Warning: %d invalid values (NaN, Inf, ≤0) removed\n', n_invalid);
    ratio = ratio(valid_mask);
    fprintf('  Valid samples: %d (%.1f%%)\n\n', length(ratio), 100*length(ratio)/n_samples);
end

%% Calculate statistics
min_ratio = min(ratio);
max_ratio = max(ratio);
median_ratio = median(ratio);
mean_ratio = mean(ratio);

% Percentiles
p1 = prctile(ratio, 1);
p5 = prctile(ratio, 5);
p25 = prctile(ratio, 25);
p75 = prctile(ratio, 75);
p95 = prctile(ratio, 95);
p99 = prctile(ratio, 99);

%% Display statistics
fprintf('=== Ratio Statistics ===\n');
fprintf('Minimum:     %.6e\n', min_ratio);
fprintf('1st %%ile:    %.6e\n', p1);
fprintf('5th %%ile:    %.6e\n', p5);
fprintf('25th %%ile:   %.6e\n', p25);
fprintf('Median:      %.6e\n', median_ratio);
fprintf('Mean:        %.6e\n', mean_ratio);
fprintf('75th %%ile:   %.6e\n', p75);
fprintf('95th %%ile:   %.6e\n', p95);
fprintf('99th %%ile:   %.6e\n', p99);
fprintf('Maximum:     %.6e\n\n', max_ratio);

%% Calculate range in orders of magnitude
orders_of_mag = log10(max_ratio) - log10(min_ratio);
fprintf('Range: %.1f orders of magnitude\n\n', orders_of_mag);

%% Suggest z-limits
% For log scale, use nice round powers of 10
log_min = floor(log10(min_ratio));
log_max = ceil(log10(max_ratio));

% Add some padding
log_min_padded = log_min - 1;
log_max_padded = log_max + 1;

suggested_zlim = [10^log_min_padded, 10^log_max_padded];
tight_zlim = [10^log_min, 10^log_max];

fprintf('=== Suggested Z-Limits for Log Scale ===\n');
fprintf('Tight (exact range):     [%.0e, %.0e]\n', tight_zlim(1), tight_zlim(2));
fprintf('Padded (recommended):    [%.0e, %.0e]\n', suggested_zlim(1), suggested_zlim(2));
fprintf('99%% coverage:            [%.0e, %.0e]\n\n', 10^floor(log10(p1)), 10^ceil(log10(p99)));

%% Check physiological filtering bounds
physio_min = 1/3;
physio_max = 3;

n_within_physio = sum(ratio >= physio_min & ratio <= physio_max);
pct_within_physio = 100 * n_within_physio / length(ratio);

fprintf('=== Physiological Bounds [%.3f, %.1f] ===\n', physio_min, physio_max);
fprintf('Samples within bounds: %d / %d (%.1f%%)\n\n', ...
    n_within_physio, length(ratio), pct_within_physio);

%% Visualization
figure('Position', [100 100 1200 400]);

% Histogram on linear scale
subplot(1, 3, 1);
histogram(ratio, 50);
xlabel('fT3:fT4 Ratio');
ylabel('Count');
title('Linear Scale');
grid on;

% Histogram on log scale
subplot(1, 3, 2);
histogram(log10(ratio), 50);
xlabel('log_{10}(fT3:fT4 Ratio)');
ylabel('Count');
title('Log Scale Distribution');
grid on;

% Cumulative distribution
subplot(1, 3, 3);
sorted_ratio = sort(ratio);
cdf_values = (1:length(sorted_ratio)) / length(sorted_ratio);
semilogx(sorted_ratio, cdf_values, 'LineWidth', 2);
hold on;
plot([physio_min physio_min], [0 1], 'r--', 'LineWidth', 1.5);
plot([physio_max physio_max], [0 1], 'r--', 'LineWidth', 1.5);
xlabel('fT3:fT4 Ratio (log scale)');
ylabel('Cumulative Probability');
title('CDF');
legend('Data', 'Physio bounds', 'Location', 'southeast');
grid on;

%% Summary recommendation
fprintf('=== Recommendation ===\n');
fprintf('For Figure 4a (full space):\n');
fprintf('  zlim([%.0e, %.0e])\n', suggested_zlim(1), suggested_zlim(2));
fprintf('  set(gca, ''ZScale'', ''log'')\n\n');

fprintf('For Figure 4b (filtered space):\n');
fprintf('  zlim([%.2f, %.1f])  %% or [1/3, 3]\n', physio_min, physio_max);
fprintf('  set(gca, ''ZScale'', ''log'')\n\n');

fprintf('Copy these values to config_filtering_bounds.m:\n');
fprintf('  bounds.ratio_limits_log = [%.0e, %.0e];\n', suggested_zlim(1), suggested_zlim(2));
