function fig = generate_figure_3(results, varargin)
% GENERATE_FIGURE_3 Assemble Figure 3 as one composite figure
%
% Figure 3 uses the 'figure3' Monte Carlo scenario, in which intrathyroidal
% conversion is switched off so that a single amplitude (beta, T4 de novo
% synthesis) is swept against a single coupled phase (alpha).
%
% Because beta_intrathyroidal is identically zero in that scenario, Figure 4's
% two amplitude panels cannot be reused here: the beta-ratio panel would divide
% by zero and the beta-vs-beta panel would collapse onto a line. They are
% therefore COLLAPSED into one alpha-vs-beta panel (E) that spans the bottom
% row and shows the entire remaining parameter space. Panels A-D match Figure 4.
%
% Panel layout (3 rows x 2 cols, panel E spanning the bottom row):
%   A (tile 1): Full parameter space     (3D scatter, unfiltered)
%   B (tile 2): Filtered parameter space (3D scatter, physiological bounds)
%   C (tile 3): Polar projection         (filtered, PAR categorized)
%   D (tile 4): Phase relationship       (T3 vs T4 phase, colored by PAR)
%   E (tiles 5-6): alpha vs beta (T4 de novo) -- collapsed from Figure 4 E/F
%
% Syntax:
%   fig = generate_figure_3(results)
%   fig = generate_figure_3(results, 'OutputFolder', 'my_outputs')
%   generate_figure_3('data.mat')  % Can also accept a filename
%
% Inputs:
%   results - Monte Carlo results structure OR filename of .mat file
%
% Optional Name-Value Pairs:
%   'OutputFolder' - Output folder (default: 'outputs'); subfolder
%                    'figure_3/' is created within it
%   'SaveFormat'   - 'fig_png' (default): saves .fig + .png
%   'Bounds'       - Bounds structure (default: config_filtering_bounds())
%   'CloseFigures' - Close the composite figure after saving (default: false)
%
% Outputs:
%   fig - Figure handle of the combined composite
%
% Saved files (OutputFolder/figure_3/):
%   - Figure_3_combined.fig
%   - Figure_3_combined.png  (600 dpi raster)
%
% Example:
%   generate_figure_3(fullfile('data','paper','figure_3_simulation.mat'));
%
% See also: generate_figure_4, plot_parameter_distribution_2d_alpha_beta

%% Parse inputs
p = inputParser;
addRequired(p, 'results');  % Can be struct or filename
addParameter(p, 'OutputFolder', 'outputs', @ischar);
addParameter(p, 'SaveFormat', 'fig_png', @(x) ismember(x, {'fig_png', 'all'}));  % .fig + .png (PDF intentionally skipped)
addParameter(p, 'Bounds', [], @(x) isempty(x) || isstruct(x));
addParameter(p, 'CloseFigures', false, @islogical);
parse(p, results, varargin{:});

%% Load results if filename provided
if ischar(results) || isstring(results)
    fprintf('Loading results from: %s\n', results);
    results = load_monte_carlo_results(results, 'ApplyPhaseMod', true);
else
    % Apply phase modulation to ensure phases are wrapped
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

%% Create output folder just in time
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

% Figure-specific subfolder
output_folder = fullfile(output_folder, 'figure_3');
if ~exist(output_folder, 'dir')
    fprintf('Creating figure subfolder: %s\n', output_folder);
    [success, msg] = mkdir(output_folder);
    if ~success
        error('Failed to create figure subfolder: %s\nError: %s', output_folder, msg);
    end
end

%% Create ONE figure at the paper width (6.93 in, every paper figure)
% Height chosen so the 3 rows of panels fill the canvas; 0.20 in on top for
% the panel letters.
fig_height_in = 8.00;
top_strip_in  = 0.20;
fig = new_paper_figure(fig_height_in, cfg);
fig_width_in = cfg.visualization.figure_width_in;

%% 3x2 tiled layout: A B / C D / E(spanning both columns)
% 'loose' spacing prevents the 3D panels' axis labels (e.g. A's fT4B label and
% B's fT3B label) from colliding across the column gutter.
tl = tiledlayout(fig, 3, 2, 'TileSpacing', 'loose', 'Padding', 'compact');
tl.Units = 'inches';
tl.OuterPosition = [0, 0, fig_width_in, fig_height_in - top_strip_in];

%% Panel A (tile 1) - Full Parameter Space (3D scatter, unfiltered)
fprintf('\nGenerating Figure 4 panel A (Full Parameter Space)...\n');
axA = nexttile(tl, 1);
plot_3d_scatter_phase_magnitude(results, ...
    'FilterBounds', false, ...
    'ShowBoundingBox', true, ...
    'UseLogScale', true, ...
    'Title', '', ...
    'ParentAxes', axA);

%% Panel B (tile 2) - Filtered Parameter Space (3D scatter, bounds)
fprintf('\nGenerating Figure 4 panel B (Filtered Parameter Space)...\n');
axB = nexttile(tl, 2);
plot_3d_scatter_phase_magnitude(results, ...
    'FilterBounds', true, ...
    'Bounds', bounds, ...
    'ShowBoundingBox', false, ...
    'UseLogScale', true, ...
    'XPhaseLimits', [-75, 75], ...   % [-5, 5] h: the filtered data spans [-3.96, 3.42] h, so this is a
    ...                              % slightly expanded window rather than an axis that hugs the cloud
    'XTickInterval', 15, ...         % label every 1 h (15 deg), not every 2 h
    'ViewAngle', [1.7604, 14.4232], ...  % 3D orientation tuned for the composite (labels clear the gutter)
    'Title', '', ...
    'ParentAxes', axB);

%% Panel C (tile 3) - Polar Projection (POLAR axes pinned to the tile)
fprintf('\nGenerating Figure 4 panel C (Polar Projection)...\n');
% Parent the polaraxes to the TILEDLAYOUT (not the figure) so it has a .Layout
% property; only tiledlayout children can have their .Layout.Tile set.
paxC = polaraxes(tl);
paxC.Layout.Tile = 3;  % Pin polaraxes into tile 3 of the tiledlayout
plot_polar_projection(results, ...
    'FilterBounds', true, ...
    'Bounds', bounds, ...
    'Title', '', ...
    'ParentAxes', paxC);
% Radial labels as powers of ten (10^X, every decade), the notation of the
% polar panels in Figures 4-6 (since 2026-12-04; was 0.1 / 1 / 10 / 100).
% plot_polar_projection plots log10(PAR) + reference_offset as the radius.
cfg_polar = config_polar_projection();
rt = paxC.RTick; cur = paxC.RTickLabel; lab = cell(1, numel(rt));
for i = 1:numel(rt)
    if i <= numel(cur) && isempty(strtrim(cur{i}))
        lab{i} = '';
    else
        lab{i} = sprintf('10^{%d}', round(rt(i) - cfg_polar.radial.reference_offset));
    end
end
paxC.RTickLabel = lab;
try, paxC.RAxis.TickLabelRotation = 0; catch, end

%% Panel D (tile 4) - Phase Relationship
fprintf('\nGenerating Figure 4 panel D (Phase Relationship)...\n');
axD = nexttile(tl, 4);
plot_phase_relationship(results, ...
    'Bounds', bounds, ...
    'XAxisMode', 'auto', ...  % Auto-fit X-axis to data
    'ColorBy', 'PARGradient', ...  % one shade per point (2026-10-08; was PAR <= 1 / > 1)
    'Title', '', ...
    'ParentAxes', axD);

%% Panel E (tiles 5-6) - alpha vs beta, spanning the bottom row
% Collapsed from Figure 4's E (beta ratio) and F (beta vs beta), neither of
% which is defined once beta_intrathyroidal is zero. Spanning both columns
% keeps the bottom row full rather than leaving a dead half-row.
fprintf('\nGenerating Figure 3 panel E (alpha vs beta)...\n');
axE = nexttile(tl, 5, [1 2]);
plot_parameter_distribution_2d_alpha_beta(results, ...
    'Bounds', bounds, ...
    'Title', '', ...
    'ParentAxes', axE);

%% Typography, panel letters, save
apply_figure_typography(fig, cfg);
% Panel A: number every 6 h (ticks and grid stay every 3 h). Upright 3 h labels
% collide at the front corner of the box.
axA.XTickLabel(2:2:end) = {''};
axA.YTickLabel(2:2:end) = {''};
align_3d_axis_labels(axA);  % A only: B's axes are already near-horizontal/vertical
place_panel_letters(fig, {'A', axA; 'B', axB; 'C', paxC; 'D', axD; 'E', axE}, cfg);
filepath = fullfile(output_folder, 'Figure_3_combined');
save_figure_composite(fig, filepath, cfg);

if p.Results.CloseFigures
    close(fig);
end

fprintf('\n=== Figure 3 combined (5-panel composite) generated successfully ===\n');
fprintf('Output folder: %s\n', output_folder);

end

%% ------------------------------------------------------------------------
function result = isAbsolutePath(pathStr)
% ISABSOLUTEPATH Check if a path is absolute
if ispc
    result = ~isempty(regexp(pathStr, '^[A-Za-z]:\\', 'once'));
else
    result = ~isempty(pathStr) && pathStr(1) == filesep;
end
end
