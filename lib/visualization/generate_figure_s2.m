function fig = generate_figure_s2(results, varargin)
% GENERATE_FIGURE_S2 Assemble Figure S2 as ONE 2x2 composite at the paper width
%
% Builds a single tiledlayout figure containing all four Figure S2 panels
% (A,B,C,D) plus one shared horizontal colorbar at the bottom, at the paper
% width (6.93 in) and a fixed PHYSICAL size so it pastes into
% PowerPoint as one object with zero manual resizing and fonts stay locked at
% their point size. Each panel is rendered into a provided tile via the
% 'ParentAxes' option on plot_liver_rb_tissue_relationships.
%
% Panel layout (2 rows x 2 cols, row-major tile numbering):
%   A (tile 1): T4LT vs T4RBT phase        C (tile 2): T3LT vs T3RBT phase
%   B (tile 3): T4LT vs T4RBT amplitude     D (tile 4): T3LT vs T3RBT amplitude
% All panels are colored by log10(beta_intra / beta_extra); the shared colorbar
% for that scale sits centered below the bottom row.
%
% Syntax:
%   fig = generate_figure_s2(results)
%   fig = generate_figure_s2(results, 'OutputFolder', 'my_outputs')
%   generate_figure_s2('data.mat')  % Can also accept a filename
%
% Inputs:
%   results - Monte Carlo results structure OR filename of .mat file
%             (typically the Figure 6 simulation data)
%
% Optional Name-Value Pairs:
%   'OutputFolder' - Output folder (default: 'outputs'); subfolder 'figure_s2/'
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
% Saved files (OutputFolder/figure_s2/):
%   - Figure_S2_combined.fig  (editable MATLAB figure)
%   - Figure_S2_combined.png  (600 dpi raster; paste into PowerPoint)
%
% See also: reproduce_paper, plot_liver_rb_tissue_relationships,
%           beta_ratio_colormap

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
output_folder = fullfile(output_folder, 'figure_s2');
if ~exist(output_folder, 'dir')
    fprintf('Creating figure subfolder: %s\n', output_folder);
    [success, msg] = mkdir(output_folder);
    if ~success
        error('Failed to create figure subfolder: %s\nError: %s', output_folder, msg);
    end
end

%% Create ONE figure at the paper width (6.93 in, every paper figure)
% Two rows of panels, a 0.20 in top strip for panel letters and the same
% 0.75 in bottom colorbar strip as Figures 7 and 8.
fig_height_in = 6.60;
cb_strip_in   = 0.75;
top_strip_in  = 0.20;
fig = new_paper_figure(fig_height_in, cfg);
fig_width_in = cfg.visualization.figure_width_in;

%% 2x2 tiled layout, placed in inches above the colorbar strip
tl = tiledlayout(fig, 2, 2, 'TileSpacing', 'loose', 'Padding', 'compact');
tl.Units = 'inches';
tl.OuterPosition = [0, cb_strip_in, fig_width_in, fig_height_in - cb_strip_in - top_strip_in];

%% Panels A,B,C,D (tiles 1,3,2,4): liver-vs-RB tissue phase/amplitude scatters
fprintf('\nGenerating Figure S2 panels A-D (liver-RB tissue scatters)...\n');
axA = nexttile(tl, 1);   % T4LT vs T4RBT phase
axB = nexttile(tl, 3);   % T4LT vs T4RBT amplitude
axC = nexttile(tl, 2);   % T3LT vs T3RBT phase
axD = nexttile(tl, 4);   % T3LT vs T3RBT amplitude
plot_liver_rb_tissue_relationships(results, 'Bounds', bounds, ...
    'ParentAxes', [axA, axB, axC, axD]);

% Panels A, C (phase, both axes span [-12,12]): ticks every 6 h on both axes,
% every one labelled -- including the -12 the two axes share at the corner.
for axP = [axA, axC]
    axP.XTickLabelRotation = 0;
    axP.XTick = -12:6:12;
    axP.YTick = -12:6:12;
end

% Panels B, D (amplitude log-log, percent-scaled): ensure at least 4 labeled
% x-ticks by padding the x-limits out to whole decades and ticking every decade.
for axM = [axB, axD]
    ensure_min_x_decades(axM, 4);
end

%% Overlay Figure 9 tier samples (after the limits are set, as in Figures 7 and 8)
fprintf('\nOverlaying Figure 9 samples on scatter panels...\n');
overlay_tier_samples(results, { ...
    axA, 'T4RBT', 'T4LT', 'phase'; ...
    axB, 'T4RBT', 'T4LT', 'amplitude'; ...
    axC, 'T3RBT', 'T3LT', 'phase'; ...
    axD, 'T3RBT', 'T3LT', 'amplitude'});

%% Shared horizontal colorbar (bottom, centered) for the beta-ratio scale
fprintf('\nAdding shared beta-ratio colorbar...\n');
add_beta_ratio_colorbar(fig, results, bounds, 'beta_T4_to_T3_RB_fold', cfg);

%% Typography, panel letters (column-major: A-B left, C-D right), save
apply_figure_typography(fig, cfg);
place_panel_letters(fig, {'A', axA; 'B', axB; 'C', axC; 'D', axD}, cfg);
filepath = fullfile(output_folder, 'Figure_S2_combined');
save_figure_composite(fig, filepath, cfg);

if p.Results.CloseFigures
    close(fig);
end

fprintf('\n=== Figure S2 combined (2x2 composite) generated successfully ===\n');
fprintf('Output folder: %s\n', output_folder);

end

%% ------------------------------------------------------------------------
function ensure_min_x_decades(ax, n_min)
% ENSURE_MIN_X_DECADES Guarantee at least n_min labeled decade ticks on a log
% x-axis by padding the x-limits out to whole decades if the data spans fewer.
xl = xlim(ax);
lo = floor(log10(xl(1)));
hi = ceil(log10(xl(2)));
% widen symmetrically until we have at least n_min decade ticks (lo..hi inclusive)
while (hi - lo + 1) < n_min
    lo = lo - 1;
    if (hi - lo + 1) < n_min
        hi = hi + 1;
    end
end
set(ax, 'XLimMode', 'manual');
xlim(ax, [10^lo, 10^hi]);
ax.XTick = 10 .^ (lo:hi);
ax.XTickMode = 'manual';
end

%% ------------------------------------------------------------------------
function result = isAbsolutePath(pathStr)
if ispc
    result = ~isempty(regexp(pathStr, '^[A-Za-z]:\\', 'once'));
else
    result = ~isempty(pathStr) && pathStr(1) == filesep;
end
end
