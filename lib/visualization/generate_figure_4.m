function fig = generate_figure_4(results, varargin)
% GENERATE_FIGURE_4 Assemble Figure 4 as ONE composite at the paper width
%
% Builds a single tiledlayout figure containing the five Figure 4 panels at
% the paper width (6.93 in), at a fixed PHYSICAL size so it
% pastes into PowerPoint as one object with zero manual resizing and fonts
% stay locked at their point size. Each panel is rendered into a provided tile
% via the 'ParentAxes' option on the underlying plot function.
%
% Panel layout (3 rows; A-D two per row, E centred under them):
%   A: Polar projection                (filtered, PAR categorized)
%   B: Parameter distribution 2D ratio (alpha vs beta ratio)
%   C: Share of the fT3 rhythm made by IC (plot_fT3_source_share)
%   D: beta T4 DNS vs beta IC, shaded by PAR (plot_parameter_distribution_2d)
%   E: fT4B phase, DNS-led (top) vs IC-led (bottom) (plot_fT4_phase_by_fT3_source)
%
% E added 2026-11-24. It is the same panel as Figure 5D, so the two figures
% can be read side by side: with a shared alpha (here) both groups stay
% inside the fT4B range; with IC on its own alpha (Figure 5) IC-led spreads.
%
% Until 2026-10-08 Figure 4 was A, B and today's D (then C, coloured by the
% two-colour PAR split) stacked in one single-column 3x1 layout. Those panels
% were A, E and F of the six-panel Figure 4 used until 2026-09-12. That layout also carried two 3D parameter-space scatters
% and a T3-vs-T4 phase-relationship plot.
%
% Syntax:
%   fig = generate_figure_4(results)
%   fig = generate_figure_4(results, 'OutputFolder', 'my_outputs')
%   generate_figure_4('data.mat')  % Can also accept a filename
%
% Inputs:
%   results - Monte Carlo results structure OR filename of .mat file
%
% Optional Name-Value Pairs:
%   'OutputFolder' - Output folder (default: 'outputs'); subfolder 'figure_4/'
%                    is created within it
%   'SaveFormat'   - 'fig_png' (default): saves .fig + .png. Vector PDF is
%                    intentionally not written (million-point scatters make it
%                    huge and slow; export a PDF from PowerPoint at submission).
%   'Bounds'       - Bounds structure (default: config_filtering_bounds())
%   'CloseFigures' - Close the composite figure after saving (default: false)
%   'Fig4DataPath' - Figure 4 .mat used for E's dotted fT4B range (default:
%                    the results file when a filename is passed, else
%                    data/paper/figure_4_simulation.mat)
%
% Outputs:
%   fig - Figure handle of the combined composite
%
% Saved files (OutputFolder/figure_4/):
%   - Figure_4_combined.fig  (editable MATLAB figure)
%   - Figure_4_combined.png  (600 dpi raster; paste into PowerPoint)
%
% Example:
%   generate_figure_4(fullfile('data','paper','figure_4_simulation.mat'));
%
% See also: reproduce_paper, plot_polar_projection,
%           plot_parameter_distribution_2d, plot_parameter_distribution_2d_ratio,
%           generate_figure_4_6panel (archived six-panel layout)

%% Parse inputs
p = inputParser;
addRequired(p, 'results');  % Can be struct or filename
addParameter(p, 'OutputFolder', 'outputs', @ischar);
addParameter(p, 'SaveFormat', 'fig_png', @(x) ismember(x, {'fig_png', 'all'}));  % .fig + .png (PDF intentionally skipped)
addParameter(p, 'Bounds', [], @(x) isempty(x) || isstruct(x));
addParameter(p, 'CloseFigures', false, @islogical);
addParameter(p, 'Fig4DataPath', '', @ischar);
parse(p, results, varargin{:});

% E's dotted range is the Figure 4 fT4B range, i.e. this run's own range.
fig4_path = p.Results.Fig4DataPath;
if isempty(fig4_path)
    if ischar(results) || isstring(results)
        fig4_path = char(results);
    else
        fig4_path = fullfile('data', 'paper', 'figure_4_simulation.mat');
    end
end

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

%% Create output folder (just-in-time creation)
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
output_folder = fullfile(output_folder, 'figure_4');
if ~exist(output_folder, 'dir')
    fprintf('Creating figure subfolder: %s\n', output_folder);
    [success, msg] = mkdir(output_folder);
    if ~success
        error('Failed to create figure subfolder: %s\nError: %s', output_folder, msg);
    end
end

%% Create ONE figure at the paper width (6.93 in, every paper figure)
% Three rows of roughly square tiles: the aspect ratio the polar projection
% needs and the one the log-log scatters were tuned at. 8.60 in keeps it
% under the 8.75 in maximum (it was 9.4 in at 7.09 in wide); 0.20 in on
% top is for the panel letters.
fig_height_in = 8.60;
top_strip_in  = 0.20;
fig = new_paper_figure(fig_height_in, cfg);
fig_width_in = cfg.visualization.figure_width_in;

%% Tiled layout: A B / C D / _ E _
% A 3x4 grid with every panel two columns wide, so E can sit centred in the
% bottom row (columns 2-3). 'loose' spacing keeps neighbouring axis labels
% from colliding across the gutter.
tl = tiledlayout(fig, 3, 4, 'TileSpacing', 'loose', 'Padding', 'compact');
tl.Units = 'inches';
tl.OuterPosition = [0, 0, fig_width_in, fig_height_in - top_strip_in];

%% Panel A (tile 1) - Polar Projection (POLAR axes pinned to the tile)
fprintf('\nGenerating Figure 4 panel A (Polar Projection)...\n');
% Parent the polaraxes to the TILEDLAYOUT (not the figure) so it has a .Layout
% property; only tiledlayout children can have their .Layout.Tile set.
paxA = polaraxes(tl);
paxA.Layout.Tile = 1;  % Pin polaraxes into tile 1 of the tiledlayout
paxA.Layout.TileSpan = [1 2];
% Radial + hour labels stay at the GLOBAL tick size (8 pt) so this panel matches
% Figure 5's polar panel and every other axis in the paper -- fonts are set by
% config, never shrunk to buy space. The radial axis also keeps the config's
% default location (135 deg).
cfg_polarA = config_polar_projection();
cfg_polarA.labels.radial_fontsize = cfg.visualization.font.tick_size;   % 8 pt
cfg_polarA.labels.hour_fontsize   = cfg.visualization.font.tick_size;   % 8 pt

plot_polar_projection(results, ...
    'FilterBounds', true, ...
    'Bounds', bounds, ...
    'Config', cfg_polarA, ...
    'Title', '', ...
    'ParentAxes', paxA);

% At single-column width the radial tick labels collided with the '+/-12h' and
% '-10h' angular labels. Handle it the way Figure 5's panel A does -- rotate the
% radial labels horizontal and thin them out -- rather than by shrinking the
% font or moving the radial axis off its config default.
%
% Radial-label cleanup: every interior power of 10 as 10^X, INCLUDING 10^0.
% Figures 5 and 6 hide 10^0 (PAR=1) and show only every OTHER decade, because
% their polar panels span 8 decades and the labels collide along the radial
% spoke. This panel spans 4 and nothing collides, so label every decade: hiding
% 10^0 here just leaves a gap in an otherwise complete run. Skip decades only
% where they actually overlap.
rticks = paxA.RTick;
current = paxA.RTickLabel;
labels = cell(1, numel(rticks));
for i = 1:numel(rticks)
    if i <= numel(current) && isempty(strtrim(current{i}))
        labels{i} = '';
    else
        log_val = rticks(i) - cfg_polarA.radial.reference_offset;
        labels{i} = sprintf('10^{%d}', log_val);   % 10^0 (PAR=1) included

    end
end
paxA.RTickLabel = labels;

% Radial (r-axis) tick labels: force HORIZONTAL (rotation 0) so the 10^X powers
% read left-to-right normally instead of slanted along the radial spoke.
try
    paxA.RAxis.TickLabelRotation = 0;   %#ok<TRYNC> (older releases lack this)
catch
    try, paxA.RTickLabelRotation = 0; catch, end
end

%% Panel B (tile 2) - Parameter Distribution (2D Ratio)
fprintf('\nGenerating Figure 4 panel B (Parameter Distribution 2D Ratio)...\n');
axB = nexttile(tl, 3, [1 2]);
plot_parameter_distribution_2d_ratio(results, ...
    'Bounds', bounds, ...
    'Title', '', ...
    'ParentAxes', axB);

%% Panel C (tile 3) - Share of the fT3 rhythm made by IC
% Every point is blue here (this run defines the Figure 4 fT4B range), so the
% bars are not stacked. Point of the panel: IC makes most of fT3 in ~44% of
% points, yet fT4 never leaves the range, because IC shares DNS's alpha.
fprintf('\nGenerating Figure 4 panel C (fT3 source share)...\n');
axC = nexttile(tl, 5, [1 2]);
plot_fT3_source_share(results, 'Bounds', bounds, 'ParentAxes', axC);

%% Panel D (tile 4) - Parameter Distribution (2D), shaded by PAR
fprintf('\nGenerating Figure 4 panel D (Parameter Distribution 2D)...\n');
axD = nexttile(tl, 7, [1 2]);
plot_parameter_distribution_2d(results, ...
    'Bounds', bounds, ...
    'XLimMin', 0.5, ...   % beta data starts at 0.93; 0.1 left a dead half-decade
    'ColorBy', 'PARGradient', ...
    'Title', '', ...
    'ParentAxes', axD);

%% Panel E (row 3, centred) - fT4B phase, DNS-led (top) vs IC-led (bottom)
% Same panel as Figure 5D. Both groups sit inside the fT4B range: with one
% alpha for every process, which process makes the fT3 rhythm does not move fT4.
fprintf('\nGenerating Figure 4 panel E (fT4B by fT3 source)...\n');
tlE = tiledlayout(tl, 2, 1, 'TileSpacing', 'tight', 'Padding', 'tight');
tlE.Layout.Tile = 10;
tlE.Layout.TileSpan = [1 2];
axE = [nexttile(tlE, 1), nexttile(tlE, 2)];
plot_fT4_phase_by_fT3_source(results, 'Bounds', bounds, 'ParentAxes', axE, ...
    'Fig4DataPath', fig4_path);

%% Typography, panel letters, save
% place_panel_letters picks up C's top DNS axis on its own (it is overlaid
% on axC) and aligns letters by row and column.
apply_figure_typography(fig, cfg);
place_panel_letters(fig, {'A', paxA; 'B', axB; 'C', axC; 'D', axD; 'E', tlE}, cfg);
filepath = fullfile(output_folder, 'Figure_4_combined');
save_figure_composite(fig, filepath, cfg);

if p.Results.CloseFigures
    close(fig);
end

fprintf('\n=== Figure 4 combined (five-panel composite) generated successfully ===\n');
fprintf('Output folder: %s\n', output_folder);

end

