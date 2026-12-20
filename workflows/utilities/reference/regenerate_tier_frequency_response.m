% REGENERATE_TIER_FREQUENCY_RESPONSE
% Driver for analyze_tier_frequency_response -- Figure 10's layout at each
% conversion tier.
%
% NOT A PAPER FIGURE. This was the driver for the tier figures (then numbered
% S3 and S4) while the supplement dropped them; they are now Figures S4 and S5,
% drawn by generate_figure_s4/s5. This is kept as an analysis tool. Edit TIERS below to
% choose which tiers to draw.
%
% Usage:
%   1. (Optionally) change dataset_file or TIERS below
%   2. Run this script (F5 or Run button), or type:
%      regenerate_tier_frequency_response
%   3. Output is saved to outputs/exploratory/tier_frequency_response_<tier>/

clear; clc;

%% Setup MATLAB Paths (Auto-configured)
root_dir = fileparts(fileparts(fileparts(fileparts(mfilename('fullpath')))));  % workflows/utilities/<group>/ -> repo root

addpath(genpath(fullfile(root_dir, 'config')));
addpath(genpath(fullfile(root_dir, 'lib')));
addpath(genpath(fullfile(root_dir, 'models')));
rehash path
fprintf('✓ Paths configured\n\n');

%% Configuration
dataset_file  = fullfile(root_dir, 'data', 'paper', 'figure_6_simulation.mat');
% ABSOLUTE, deliberately. A relative 'outputs' resolves against MATLAB's cwd,
% so running this from workflows/utilities/ silently creates a THIRD outputs
% tree there alongside outputs/ and workflows/outputs/. Anchoring to root_dir
% means the figures land in one predictable place however the script is run.
output_folder = fullfile(root_dir, 'outputs', 'exploratory');
close_figures = false;

% Which tiers to draw. 'balanced' is Figure 10 itself and is omitted by default;
% use reproduce_paper(Figures="10") for the paper figure.
TIERS = {'intra', 'extra'};

%% Generate
fprintf('=== Tier frequency response ===\n\n');
fprintf('Dataset: %s\n\n', dataset_file);

for i = 1:numel(TIERS)
    analyze_tier_frequency_response(dataset_file, ...
        'Tier',         TIERS{i}, ...
        'OutputFolder', output_folder, ...
        'CloseFigures', close_figures);
end

fprintf('\n=== Done ===\n');
for i = 1:numel(TIERS)
    fprintf('  %s\n', fullfile(output_folder, ...
        ['tier_frequency_response_' TIERS{i}]));
end
