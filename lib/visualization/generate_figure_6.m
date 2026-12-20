function fig = generate_figure_6(results, varargin)
% GENERATE_FIGURE_6 Assemble Figure 6 as ONE 3x2 composite at the paper width
%
% Builds a single tiledlayout figure containing all six Figure 6 panels
% (A-F) at the paper width (6.93 in), at a fixed PHYSICAL size so
% it pastes into PowerPoint as one object with zero manual resizing and fonts
% stay locked at their point size. Each panel is rendered into a provided tile
% via the 'ParentAxes' option on the underlying plot function.
%
% Figure 6 scenario: all processes oscillate. The v2 layout (current as of
% 2026-11-19), read by rows like Figure 5: outcome, then who makes the fT3
% rhythm, then the parameters behind it.
%   A polar projection             | B fT4B phase histogram over
%                                  |   alpha (DNS) hist (nested 2x1)
%   C share made by IC + EC        | D fT4B phase by fT3 source
%                                  |   (DNS / IC / EC, nested 3x1)
%   E beta IC vs EC, fT4B inside   | F beta IC vs EC, fT4B outside
%     the Fig 4 range              |   the Fig 4 range
% Since 2026-12-04 the default 'Grid' is this 3x2 (vertical, like every other
% figure), 6.93 x 8.30 in; 'Grid','2x3' gives the old wide layout, saved as
% Figure_6_combined_2x3. Since 2026-11-27, E and F plot raw beta (no ratios)
% and the alpha panels (old G-I) are in generate_figure_s1.
%
% History: until 2026-11-19 the layout was column-major (A-C polar / histogram /
% phase relationship, D-F fT3 sources incl. the largest-source bar chart, G-I
% beta pair scatters); until 2026-10-08 column 2 held the alpha scatters.
%
% Syntax:
%   fig = generate_figure_6(results)
%   fig = generate_figure_6(results, 'OutputFolder', 'my_outputs')
%   generate_figure_6('data.mat')  % Can also accept a filename
%
% Inputs:
%   results - Monte Carlo results structure OR filename of .mat file
%
% Optional Name-Value Pairs:
%   'OutputFolder' - Output folder (default: 'outputs'); subfolder 'figure_6/'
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
% Saved files (OutputFolder/figure_6/):
%   - Figure_6_combined.fig  (editable MATLAB figure)
%   - Figure_6_combined.png  (raster at the configured dpi, capped so the
%                             long side stays <= 4096 px; paste into PowerPoint)
%
% Example:
%   generate_figure_6(fullfile('data','paper','figure_6_simulation.mat'));
%
% See also: reproduce_paper, generate_figure_5, plot_polar_projection,
%           plot_phase_histograms, plot_fT3_source_share,
%           plot_fT4_phase_by_fT3_source, plot_beta_conversion_pair,
%           generate_figure_s1

%% Parse inputs
p = inputParser;
addRequired(p, 'results');  % Can be struct or filename
addParameter(p, 'OutputFolder', 'outputs', @ischar);
addParameter(p, 'SaveFormat', 'fig_png', @(x) ismember(x, {'fig_png', 'all'}));  % .fig + .png (PDF intentionally skipped)
addParameter(p, 'Bounds', [], @(x) isempty(x) || isstruct(x));
addParameter(p, 'Fig4DataPath', 'data/paper/figure_4_simulation.mat', @ischar);
addParameter(p, 'CloseFigures', false, @islogical);
addParameter(p, 'Grid', '3x2', @(x) ismember(x, {'2x3', '3x2'}));   % 3x2 (vertical) is the paper layout since 2026-12-04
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

% Resolve the Figure 4 data path (used by panels A, D-F, G-I for cross-scenario
% coloring) to an absolute path so it works whether run from root or workflows/.
fig4_path = p.Results.Fig4DataPath;
if strcmp(fig4_path, 'data/paper/figure_4_simulation.mat')
    % Anchored to this file's own location, not pwd: this is a function, so
    % pwd is the caller's directory. The old form walked up one level from
    % anything containing 'workflows', landing on workflows/ rather than the
    % root when called from workflows/utilities/.
    root_dir = fileparts(fileparts(fileparts(mfilename('fullpath'))));
    fig4_path = fullfile(root_dir, 'data', 'paper', 'figure_4_simulation.mat');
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
output_folder = fullfile(output_folder, 'figure_6');
if ~exist(output_folder, 'dir')
    fprintf('Creating figure subfolder: %s\n', output_folder);
    [success, msg] = mkdir(output_folder);
    if ~success
        error('Failed to create figure subfolder: %s\nError: %s', output_folder, msg);
    end
end

%% Create ONE figure at the paper width (6.93 in), screen-independent
% 'Grid' picks 3 rows x 2 columns (the paper layout since 2026-12-04) or 2 x 3.
% BOTH are drawn at the full paper width (6.93 in). The 3x2 used to be drawn 4.9 in
% wide, so placing it at page width scaled it up 1.4x: 10.3 in tall, with
% 12.5 pt labels and 17 pt letters beside every other figure's 8 pt. At full
% width its panels are wider than tall (4:3-ish) rather than square, which is
% what lets three rows fit under the 8.75 in height limit.
fig_width_in = cfg.visualization.figure_width_in;      % 6.93 in
if strcmp(p.Results.Grid, '2x3')
    fig_height_in = fig_width_in * 0.68;   % 2x3 grid of square panels
    grid_rc = [2 3];
else
    fig_height_in = 8.3;
    grid_rc = [3 2];
end

fig = new_paper_figure(fig_height_in, cfg);   % invisible, exact size

%% Tiled layout (3x2 or 2x3), read by rows (tiledlayout numbers tiles row-major)
% 'loose' spacing keeps neighboring axis labels from colliding across gutters.
tl = tiledlayout(fig, grid_rc(1), grid_rc(2), 'TileSpacing', 'loose', 'Padding', 'compact');

%% Panel A (tile 1) - Polar Projection (POLAR axes pinned to the tile)
fprintf('\nGenerating Figure 6 panel A (Polar Projection)...\n');
cfg_polarA = config_polar_projection();
cfg_polarA.radial.reference_offset = 3;
cfg_polarA.labels.radial_fontsize = cfg.visualization.font.tick_size;   % 8 pt
cfg_polarA.labels.hour_fontsize   = cfg.visualization.font.tick_size;   % 8 pt
paxA = polaraxes(tl);
paxA.Layout.Tile = 1;
% Light (out-of-PAR) points left out, as in Figure 5A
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

%% Panel B (tile 2) - fT4B phase histogram over the alpha (DNS) histogram
% Since 2026-11-27 B is a nested 2x1 stack, like D: the fT4B phase on top and,
% drawn the same way below it, alpha (DNS), the parameter that decides
% whether fT4B lands inside the Figure 4 range (blue sits in one band of it).
fprintf('\nGenerating Figure 6 panel B (fT4B phase and alpha DNS histograms)...\n');
tlB = tiledlayout(tl, 2, 1, 'TileSpacing', 'compact', 'Padding', 'tight');
tlB.Layout.Tile = 2;
axB = [nexttile(tlB, 1), nexttile(tlB, 2)];
plot_phase_histograms(results, 'Bounds', bounds, 'Fig4ColorCoding', true, ...
    'Fig4DataPath', fig4_path, 'ParentAxes', axB(1));
axB(1).XTickLabelRotation = 0;   % MATLAB slants them at this width otherwise
axB(1).XTick = -12:6:12;         % every 6 h, the paper's phase ticks (since 2026-12-04)
plot_fT4_range_parameter_hist(results, 'Parameter', 'alpha', 'Process', 'DNS', ...
    'Style', 'overlay', 'Bounds', bounds, 'ParentAxes', axB(2), 'Fig4DataPath', fig4_path);
% Count ticks from the data: two labelled steps, the step a round 1/2/5 x 10^k
% at or above half the tallest bar (1000 for both histograms here). Left to
% MATLAB they depended on the axes' pixel size when the ticks were frozen,
% which gave 1000/2000 in one session and 500/1000/1500/2000 in another. The
% top histogram's limit is set the same way; the bottom one already leaves
% 10% headroom above its tallest bar.
for k = 1:2
    counts = arrayfun(@(h) max(h.Values), findobj(axB(k), 'Type', 'histogram'));
    step   = round_step_up(max(counts) / 2);
    if k == 1, ylim(axB(k), [0, ceil(max(counts) / step) * step]); end
    yl = ylim(axB(k));
    set(axB(k), 'YTick', step : step : yl(2), 'YTickLabelMode', 'auto');
end

%% Panel C (tile 3) - Share of the fT3B rhythm made by IC + EC
fprintf('\nGenerating Figure 6 panel C (fT3 source share)...\n');
axC = nexttile(tl, 3);
plot_fT3_source_share(results, 'Bounds', bounds, 'ParentAxes', axC, ...
    'Fig4ColorCoding', true, 'Fig4DataPath', fig4_path, 'ConversionLabel', 'IC + EC');
axC.XTickLabelRotation = 0;

%% Panel D (tile 4) - fT4B phase by largest fT3 source (DNS / IC / EC)
fprintf('\nGenerating Figure 6 panel D (fT4B by fT3 source)...\n');
tlD = tiledlayout(tl, 3, 1, 'TileSpacing', 'tight', 'Padding', 'tight');
tlD.Layout.Tile = 4;
axD = [nexttile(tlD, 1), nexttile(tlD, 2), nexttile(tlD, 3)];
plot_fT4_phase_by_fT3_source(results, 'Bounds', bounds, 'ParentAxes', axD, ...
    'Fig4DataPath', fig4_path);

%% Panels E, F (tiles 5, 6) - raw beta (IC) vs beta (EC), fT4B inside / outside
% the Figure 4 range (since 2026-11-27: raw values replace the beta ratio maps,
% and the alpha panels G-I moved to the supplement, generate_figure_s1)
fprintf('\nGenerating Figure 6 panels E, F (beta IC vs EC)...\n');
axE = nexttile(tl, 5);
plot_beta_conversion_pair(results, 'Bounds', bounds, 'Group', 'inside', 'ParentAxes', axE, ...
    'Fig4DataPath', fig4_path);
axF = nexttile(tl, 6);
plot_beta_conversion_pair(results, 'Bounds', bounds, 'Group', 'outside', 'ParentAxes', axF, ...
    'Fig4DataPath', fig4_path);

%% Square plot boxes (since 2026-11-19)
% Every Cartesian panel gets a square box; D's three stacked axes are each
% 3:1 so the stack as a whole is about square. The DNS overlay axis on C
% shares their partner's Position, so they get the same aspect.
% 2x3 only. In the 3x2 every panel fills its tile, so B's two histograms and
% D's three span exactly the height of A's circle and C's box beside them.
if strcmp(p.Results.Grid, '2x3')
    for ax = findobj(fig, 'Type', 'axes').'
        if any(ax == axD),     ax.PlotBoxAspectRatio = [3 1 1];
        elseif any(ax == axB), ax.PlotBoxAspectRatio = [2 1 1];
        else,              ax.PlotBoxAspectRatio = [1 1 1];
        end
    end
end

%% Force light theme (white backgrounds) regardless of MATLAB desktop theme
try
    fig.Theme = 'light';   % R2025a+: Figure Theme property
catch
    theme(fig, 'light');   % fallback for the theme() function form
end

%% Type standard, panel letters, save (shared helpers, since 2026-12-04)
% Reserve a strip at the top for the first row's letters.
tl.Units = 'inches';
tl.OuterPosition = [0 0 fig_width_in fig_height_in - 0.20];
apply_figure_typography(fig, cfg);
place_panel_letters(fig, {'A', paxA; 'B', tlB; 'C', axC; 'D', tlD; 'E', axE; 'F', axF}, cfg);
filepath = fullfile(output_folder, 'Figure_6_combined');
if strcmp(p.Results.Grid, '2x3'), filepath = [filepath '_2x3']; end
save_figure_composite(fig, filepath, cfg);

if p.Results.CloseFigures
    close(fig);
end

fprintf('\n=== Figure 6 combined (%s composite) generated successfully ===\n', p.Results.Grid);
fprintf('Output folder: %s\n', output_folder);

end

%% ------------------------------------------------------------------------
function result = isAbsolutePath(pathStr)
% ISABSOLUTEPATH Check if a path is absolute (matches generate_figure_4)
if ispc
    result = ~isempty(regexp(pathStr, '^[A-Za-z]:\\', 'once'));
else
    result = ~isempty(pathStr) && pathStr(1) == filesep;
end
end

function step = round_step_up(x)
% ROUND_STEP_UP Smallest of 1, 2, 5 x 10^k that is >= x.
e = 10^floor(log10(x));
m = [1 2 5 10];
step = m(find(m * e >= x, 1)) * e;
end
