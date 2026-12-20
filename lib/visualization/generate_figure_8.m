function fig = generate_figure_8(results, varargin)
% GENERATE_FIGURE_8 Assemble Figure 8 as ONE 3x2 composite at the paper width
%
% Builds a single tiledlayout figure containing all six Figure 8 panels
% (A,B,C,D,E,F) plus one shared horizontal colorbar at the bottom, at
% the paper width (6.93 in) and a fixed PHYSICAL size so it pastes
% into PowerPoint as one object with zero manual resizing and fonts stay locked
% at their point size. Each panel is rendered into a provided tile via the
% 'ParentAxes' option on the underlying plot functions
% (plot_liver_tissue_phase_histograms, plot_liver_tissue_phase_magnitude_relationships).
%
% Panel layout (3 rows x 2 cols, row-major tile numbering):
%   A (tile 1): T4LT phase histogram        D (tile 2): T3LT phase histogram
%   B (tile 3): T4LT vs fT4B phase           E (tile 4): T3LT vs fT3B phase
%   C (tile 5): T4LT vs fT4B magnitude       F (tile 6): T3LT vs fT3B magnitude
% Scatter panels (B,C,E,F) are colored by log10(beta_intra / beta_extra); the
% shared colorbar for that scale sits centered below the bottom row.
%
% Syntax:
%   fig = generate_figure_8(results)
%   fig = generate_figure_8(results, 'OutputFolder', 'my_outputs')
%   generate_figure_8('data.mat')  % Can also accept a filename
%
% Inputs:
%   results - Monte Carlo results structure OR filename of .mat file
%             (typically the Figure 6 simulation data)
%
% Optional Name-Value Pairs:
%   'OutputFolder' - Output folder (default: 'outputs'); subfolder 'figure_8/'
%                    is created within it
%   'SaveFormat'   - 'fig_png' (default): saves .fig + .png. Vector PDF is
%                    intentionally not written (million-point scatters make it
%                    huge and slow; export a PDF from PowerPoint at submission).
%   'Bounds'       - Bounds structure (default: config_filtering_bounds())
%   'CloseFigures' - Close the composite figure after saving (default: false)
%
% Outputs:
%   fig - Figure handle of the combined composite
%
% Saved files (OutputFolder/figure_8/):
%   - Figure_8_combined.fig  (editable MATLAB figure)
%   - Figure_8_combined.png / .tif  (exact-size raster; .tif is the submission file)
%
% See also: reproduce_paper, plot_liver_tissue_phase_histograms,
%           plot_liver_tissue_phase_magnitude_relationships, beta_ratio_colormap

%% Parse inputs
p = inputParser;
addRequired(p, 'results');  % Can be struct or filename
addParameter(p, 'OutputFolder', 'outputs', @ischar);
addParameter(p, 'SaveFormat', 'fig_png', @(x) ismember(x, {'fig_png', 'all'}));
addParameter(p, 'Bounds', [], @(x) isempty(x) || isstruct(x));
addParameter(p, 'CloseFigures', false, @islogical);
parse(p, results, varargin{:});

%% Load results if filename provided (mirror generate_figure_4 behavior)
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

%% Create output folder (just-in-time, mirror generate_figure_4)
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
output_folder = fullfile(output_folder, 'figure_8');
if ~exist(output_folder, 'dir')
    fprintf('Creating figure subfolder: %s\n', output_folder);
    [success, msg] = mkdir(output_folder);
    if ~success
        error('Failed to create figure subfolder: %s\nError: %s', output_folder, msg);
    end
end

%% Create ONE figure at the paper width (6.93 in, every paper figure)
% Height: three rows of panels, a 0.20 in strip on top for the panel letters
% and a 0.75 in strip at the bottom for the shared colorbar (bar, ticks and
% label). Kept under the 8.75 in maximum.
fig_height_in = 8.40;
cb_strip_in   = 0.75;
top_strip_in  = 0.20;
fig = new_paper_figure(fig_height_in, cfg);
fig_width_in = cfg.visualization.figure_width_in;

%% 3x2 tiled layout, placed in inches above the colorbar strip
tl = tiledlayout(fig, 3, 2, 'TileSpacing', 'loose', 'Padding', 'compact');
tl.Units = 'inches';
tl.OuterPosition = [0, cb_strip_in, fig_width_in, fig_height_in - cb_strip_in - top_strip_in];

%% Panels A & D (tiles 1,2): T4LT / T3LT phase histograms
fprintf('\nGenerating Figure 8 panels A,D (phase histograms)...\n');
axA = nexttile(tl, 1);
axD = nexttile(tl, 2);
plot_liver_tissue_phase_histograms(results, 'Bounds', bounds, ...
    'ParentAxes', [axA, axD]);

% Panel D (T3LT): cap y at 5750 so the sparse 6000 tick/label drops off.
ylim(axD, [0, 5750]);
axD.YTick = 0:1000:5000;
axD.YTickMode = 'manual';

%% Panels B,C,E,F (tiles 3,5,4,6): scatter phase/magnitude relationships
fprintf('\nGenerating Figure 8 panels B,C,E,F (phase/magnitude scatters)...\n');
axB = nexttile(tl, 3);   % T4LT vs fT4B phase
axC = nexttile(tl, 5);   % T4LT vs fT4B magnitude
axE = nexttile(tl, 4);   % T3LT vs fT3B phase
axF = nexttile(tl, 6);   % T3LT vs fT3B magnitude
plot_liver_tissue_phase_magnitude_relationships(results, 'Bounds', bounds, ...
    'ParentAxes', [axB, axC, axE, axF]);

% Panels B, E: horizontal x-tick labels (override the shared helper's 30 deg).
% Every tick keeps its label, including the -12 that panel B's x and y axes
% share at the corner -- the standard reading, no rotated corner label.
axB.XTickLabelRotation = 0;
axE.XTickLabelRotation = 0;
axB.XTick = -12:6:12;  axB.YTick = -12:6:12;  axE.YTick = -12:6:12;

%% Overlay Figure 9 tier samples on the scatter panels
fprintf('\nOverlaying Figure 9 samples on scatter panels...\n');
overlay_tier_samples(results, { ...
    axB, 'fT4B', 'T4LT', 'phase'; ...
    axC, 'fT4B', 'T4LT', 'amplitude'; ...
    axE, 'fT3B', 'T3LT', 'phase'; ...
    axF, 'fT3B', 'T3LT', 'amplitude'});

%% Shared horizontal colorbar (bottom, centered) for the beta-ratio scale
fprintf('\nAdding shared beta-ratio colorbar...\n');
add_beta_ratio_colorbar(fig, results, bounds, 'beta_T4_to_T3_liver_fold', cfg);

%% Typography, panel letters (column-major: A-C left, D-F right), save
apply_figure_typography(fig, cfg);
place_panel_letters(fig, {'A', axA; 'B', axB; 'C', axC; 'D', axD; 'E', axE; 'F', axF}, cfg);
filepath = fullfile(output_folder, 'Figure_8_combined');
save_figure_composite(fig, filepath, cfg);

if p.Results.CloseFigures
    close(fig);
end

fprintf('\n=== Figure 8 combined (3x2 composite) generated successfully ===\n');
fprintf('Output folder: %s\n', output_folder);

end

%% ------------------------------------------------------------------------
function result = isAbsolutePath(pathStr)
if ispc
    result = ~isempty(regexp(pathStr, '^[A-Za-z]:\\', 'once'));
else
    result = ~isempty(pathStr) && pathStr(1) == filesep;
end
end
