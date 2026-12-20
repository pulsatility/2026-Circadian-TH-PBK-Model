function fig = generate_figure_5(results, varargin)
% GENERATE_FIGURE_5 Assemble Figure 5 as ONE composite at the paper width
%
% Builds a single figure containing all Figure 5 panels (independent phases
% scenario) at the paper width (6.93 in), at a fixed PHYSICAL size
% so it pastes into PowerPoint as one object with zero manual resizing and fonts
% stay locked at their point size.
%
% Layout (3 rows x 2 columns, read by rows -- outcome, then who makes the
% fT3 rhythm, then the parameters behind it):
%   A polar projection (light, out-of-PAR points hidden) | B fT4B phase histogram
%   C share of the fT3B rhythm made by IC                | D fT4B phase, DNS-led (top) vs IC-led (bottom)
%   E beta IC vs beta T4 DNS (plot_beta_pair)            | F share vs alpha difference (plot_alpha_vs_conv_share)
%
% Current as of 2026-11-19 (the v2 layout first mocked up by
% a layout preview since removed). From 2026-10-08 to then it
% was an asymmetric two-column figure: A polar, B fT4 histogram and C phase
% relationship on the left, today's C and D stacked on the right. Before
% 2026-10-08 the right column was a five-panel alpha/beta stack
% (since removed).
%
% Each panel renders into a provided tile via the 'ParentAxes' option on the
% underlying plot function (plot_polar_projection, plot_phase_histograms,
% plot_fT3_source_share, plot_fT4_phase_by_fT3_source, plot_beta_pair,
% plot_alpha_vs_conv_share).
%
% Syntax:
%   fig = generate_figure_5(results)
%   fig = generate_figure_5(results, 'OutputFolder', 'my_outputs')
%   generate_figure_5('data.mat')  % Can also accept a filename
%
% Inputs:
%   results - Monte Carlo results structure OR filename of .mat file
%
% Optional Name-Value Pairs:
%   'OutputFolder' - Output folder (default: 'outputs'); subfolder 'figure_5/'
%                    is created within it
%   'SaveFormat'   - 'fig_png' (default): saves .fig + .png. Vector PDF is
%                    intentionally not written (million-point scatters make it
%                    huge and slow; export a PDF from PowerPoint at submission).
%   'Bounds'       - Bounds structure (default: config_filtering_bounds())
%   'Fig4DataPath' - Path to Figure 4 data used for cross-scenario coloring
%                    (default: 'data/paper/figure_4_simulation.mat')
%   'CloseFigures' - Close the composite figure after saving (default: false)
%
% Outputs:
%   fig - Figure handle of the combined composite
%
% Saved files (OutputFolder/figure_5/):
%   - Figure_5_combined.fig  (editable MATLAB figure)
%   - Figure_5_combined.png  (up to 600 dpi, long side capped at 4096 px; paste into PowerPoint)
%
% Example:
%   generate_figure_5(fullfile('data','paper','figure_5_simulation.mat'));
%
% See also: reproduce_paper, generate_figure_4, generate_figure_6,
%           plot_polar_projection, plot_phase_histograms,
%           plot_fT3_source_share, plot_fT4_phase_by_fT3_source,
%           plot_beta_pair, plot_alpha_vs_conv_share

%% Parse inputs
p = inputParser;
addRequired(p, 'results');  % Can be struct or filename
addParameter(p, 'OutputFolder', 'outputs', @ischar);
addParameter(p, 'SaveFormat', 'fig_png', @(x) ismember(x, {'fig_png', 'all'}));  % .fig + .png (PDF intentionally skipped)
addParameter(p, 'Bounds', [], @(x) isempty(x) || isstruct(x));
addParameter(p, 'Fig4DataPath', 'data/paper/figure_4_simulation.mat', @ischar);
addParameter(p, 'CloseFigures', false, @islogical);
parse(p, results, varargin{:});

%% Load results if filename provided (same pattern as generate_figure_4/5)
if ischar(results) || isstring(results)
    fprintf('Loading results from: %s\n', results);
    results = load_monte_carlo_results(results, 'ApplyPhaseMod', true);
else
    fprintf('Applying phase modulation to results...\n');
    phase_fields = fieldnames(results.outputs.phase_change);
    for i = 1:length(phase_fields)
        field = phase_fields{i};
        results.outputs.phase_change.(field) = ...
            arrayfun(@PHASE_MOD, results.outputs.phase_change.(field));
    end
end

%% Load global config (publication sizing / fonts) and filtering bounds
cfg = config_pbk_analysis();

if isempty(p.Results.Bounds)
    bounds = config_filtering_bounds();
else
    bounds = p.Results.Bounds;
end

% Resolve the Figure 4 data path (cross-scenario coloring) to absolute.
fig4_path = p.Results.Fig4DataPath;
if strcmp(fig4_path, 'data/paper/figure_4_simulation.mat')
    % Anchored to this file's own location, not pwd: this is a function, so
    % pwd is the caller's directory. The old form walked up one level from
    % anything containing 'workflows', landing on workflows/ rather than the
    % root when called from workflows/utilities/.
    root_dir = fileparts(fileparts(fileparts(mfilename('fullpath'))));
    fig4_path = fullfile(root_dir, 'data', 'paper', 'figure_4_simulation.mat');
end

%% Create output folder (just-in-time)
output_folder = p.Results.OutputFolder;
% Relative folders resolve against the REPO ROOT, not pwd -- see
% resolve_output_folder. Absolute paths from a caller pass through.
output_folder = resolve_output_folder(output_folder);
if ~exist(output_folder, 'dir')
    fprintf('Creating output folder: %s\n', output_folder);
    [success, msg] = mkdir(output_folder);
    if ~success
        error('Failed to create output folder: %s\nError: %s', output_folder, msg);
    end
end
output_folder = fullfile(output_folder, 'figure_5');
if ~exist(output_folder, 'dir')
    fprintf('Creating figure subfolder: %s\n', output_folder);
    [success, msg] = mkdir(output_folder);
    if ~success
        error('Failed to create figure subfolder: %s\nError: %s', output_folder, msg);
    end
end

%% Create ONE figure at the paper width (6.93 in, every paper figure)
% Three rows of roughly square tiles; 0.20 in on top for the panel letters.
fig_height_in = 7.30;
top_strip_in  = 0.20;
fig = new_paper_figure(fig_height_in, cfg);
fig_width_in = cfg.visualization.figure_width_in;

%% 3x2 tiled layout, read by rows: A B / C D / E F
tl = tiledlayout(fig, 3, 2, 'TileSpacing', 'loose', 'Padding', 'compact');
tl.Units = 'inches';
tl.OuterPosition = [0, 0, fig_width_in, fig_height_in - top_strip_in];

%% Panel A (tile 1) - Polar Projection (POLAR axes pinned to the tile)
fprintf('\nGenerating Figure 5 panel A (Polar Projection)...\n');
cfg_polarA = config_polar_projection();
cfg_polarA.radial.reference_offset = 3;
cfg_polarA.labels.radial_fontsize = cfg.visualization.font.tick_size;   % 8 pt
cfg_polarA.labels.hour_fontsize   = cfg.visualization.font.tick_size;   % 8 pt
paxA = polaraxes(tl);
paxA.Layout.Tile = 1;
% Light (out-of-PAR) points are left out from Figure 5 on (2026-11-19);
% Figure 4 still shows them.
plot_polar_projection(results, ...
    'FilterBounds', true, ...
    'Bounds', bounds, ...
    'Config', cfg_polarA, ...
    'Title', '', ...
    'Fig4ColorCoding', true, ...
    'Fig4DataPath', fig4_path, ...
    'ShowNonPhysiological', false, ...
    'ParentAxes', paxA);
% Radial-label cleanup: interior powers of 10 as 10^X, hide PAR=1, and -- since
% this panel spans many decades -- show only EVERY OTHER decade so the labels
% don't overlap on the spoke.
rticks = paxA.RTick;
current = paxA.RTickLabel;
labels = cell(1, numel(rticks));
for i = 1:numel(rticks)
    if i <= numel(current) && isempty(strtrim(current{i}))
        labels{i} = '';
    else
        log_val = rticks(i) - cfg_polarA.radial.reference_offset;
        if log_val == 0 || mod(log_val, 2) ~= 0
            labels{i} = '';   % hide PAR=1 and odd decades
        else
            labels{i} = sprintf('10^{%d}', log_val);
        end
    end
end
paxA.RTickLabel = labels;
% Radial tick labels horizontal, so the 10^X powers read left to right
try
    paxA.RAxis.TickLabelRotation = 0;   %#ok<TRYNC> (older releases lack this)
catch
    try, paxA.RTickLabelRotation = 0; catch, end
end

%% Panel B (tile 2) - fT4B Phase Histogram
fprintf('\nGenerating Figure 5 panel B (fT4B Phase Histogram)...\n');
axB = nexttile(tl, 2);
plot_phase_histograms(results, ...
    'Bounds', bounds, ...
    'Fig4ColorCoding', true, ...
    'Fig4DataPath', fig4_path, ...
    'ParentAxes', axB);

%% Panel C (tile 3) - Share of the fT3B rhythm made by IC
fprintf('\nGenerating Figure 5 panel C (fT3 source share)...\n');
axC = nexttile(tl, 3);
plot_fT3_source_share(results, 'Bounds', bounds, 'ParentAxes', axC, ...
    'Fig4ColorCoding', true, 'Fig4DataPath', fig4_path);

%% Panel D (tile 4) - fT4B phase, DNS-led (top) vs IC-led (bottom)
fprintf('\nGenerating Figure 5 panel D (fT4B by fT3 source)...\n');
tlD = tiledlayout(tl, 2, 1, 'TileSpacing', 'tight', 'Padding', 'tight');
tlD.Layout.Tile = 4;
axD = [nexttile(tlD, 1), nexttile(tlD, 2)];
plot_fT4_phase_by_fT3_source(results, 'Bounds', bounds, 'ParentAxes', axD, ...
    'Fig4DataPath', fig4_path);

%% Panel E (tile 5) - beta IC vs beta T4 DNS
fprintf('\nGenerating Figure 5 panel E (beta pair)...\n');
axE = nexttile(tl, 5);
plot_beta_pair(results, 'Bounds', bounds, 'ParentAxes', axE, 'Fig4DataPath', fig4_path);

%% Panel F (tile 6) - share vs alpha difference
fprintf('\nGenerating Figure 5 panel F (share vs alpha)...\n');
axF = nexttile(tl, 6);
plot_alpha_vs_conv_share(results, 'Bounds', bounds, 'ParentAxes', axF, ...
    'Fig4DataPath', fig4_path, 'ConversionLabel', 'IC');

%% Typography, panel letters, save
% D is a nested layout; passing it whole gives D's letter the top of its
% upper axes, in line with C (same row) and B/F (same column).
apply_figure_typography(fig, cfg);
place_panel_letters(fig, {'A', paxA; 'B', axB; 'C', axC; 'D', tlD; 'E', axE; 'F', axF}, cfg);
filepath = fullfile(output_folder, 'Figure_5_combined');
save_figure_composite(fig, filepath, cfg);

if p.Results.CloseFigures
    close(fig);
end

fprintf('\n=== Figure 5 combined (3x2 composite) generated successfully ===\n');
fprintf('Output folder: %s\n', output_folder);

end

%% ------------------------------------------------------------------------
function result = isAbsolutePath(pathStr)
% ISABSOLUTEPATH Check if a path is absolute (matches generate_figure_4/5)
if ispc
    result = ~isempty(regexp(pathStr, '^[A-Za-z]:\\', 'once'));
else
    result = ~isempty(pathStr) && pathStr(1) == filesep;
end
end
