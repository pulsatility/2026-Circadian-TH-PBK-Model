function fig = generate_figure_s3(results, varargin)
% GENERATE_FIGURE_S3 Assemble Figure S3 as ONE 3x3 composite at the paper width
%
% Builds a single tiledlayout figure containing the nine Bode-vs-ODE validation
% scatter panels at the paper width (6.93 in) and a fixed PHYSICAL
% size, so it pastes into PowerPoint as one object with zero manual resizing and
% fonts stay locked at their point size. Each panel is rendered into a provided
% tile via the 'ParentAxes' option on plot_bode_vs_ode_scatter, which switches to
% the global config fonts (8 pt) in composite mode.
%
% Panel layout (3 cols x 3 rows). Columns are the labeled dimension and carry
% the three letters (A/B/C), matching Figure 9's column-labeling convention:
%   columns = compartment, rows (top->bottom) = T4 phase / T3 phase / PAR
%     A (Free Blood)   B (RB Tissue)   C (Liver)
%     fT4B phase       T4RBT phase     T4LT phase
%     fT3B phase       T3RBT phase     T3LT phase
%     Blood PAR        RBT PAR         Liver PAR
% Phase panels are identity scatters (Bode hr vs ODE hr) whose axis labels name
% the species (e.g. "Bode fT4B Phase (hours)"); they share a value at the
% bottom-left corner between x and y, drawn once rotated 45 deg (Figure 7
% convention). Top and middle rows use uniform 7-tick axes ([-12 12] step 4,
% except middle column A / fT3B which is [-3 0] step 0.5). PAR panels are log-log
% two-colour scatters (teal PAR > 1, purple PAR <= 1) squared to identical x and
% y limits/ticks per panel. Column letters A/B/C are centered over each column's
% y-axis label.
%
% ODE amplitudes/phases for all valid MC samples are loaded from a cache when
% one matches the run, avoiding a multi-hour rerun; see load_ode_cache.
%
% Syntax:
%   fig = generate_figure_s3(results)
%   fig = generate_figure_s3(results, 'OutputFolder', 'my_outputs')
%   generate_figure_s3('data.mat')  % Can also accept a filename
%
% Inputs:
%   results - Monte Carlo results structure OR filename of .mat file
%             (typically the Figure 6 simulation data)
%
% Optional Name-Value Pairs:
%   'OutputFolder' - Output folder (default: 'outputs'); subfolder 'figure_s3/'
%                    is created within it
%   'SaveFormat'   - 'fig_png' (default): saves .fig + .png. Vector PDF is
%                    intentionally not written (export a PDF from PowerPoint at
%                    submission).
%   'CloseFigures' - Close the composite figure after saving (default: false)
%
% Outputs:
%   fig - Figure handle of the combined composite
%
% Saved files (OutputFolder/figure_s3/):
%   - Figure_S3_combined.fig  (editable MATLAB figure)
%   - Figure_S3_combined.png  (600 dpi raster; paste into PowerPoint)
%
% See also: reproduce_paper, plot_bode_vs_ode_scatter, generate_figure_9

%% Parse inputs
p = inputParser;
addRequired(p, 'results');  % Can be struct or filename
addParameter(p, 'OutputFolder', 'outputs', @ischar);
addParameter(p, 'SaveFormat', 'fig_png', @(x) ismember(x, {'fig_png', 'all'}));
addParameter(p, 'CloseFigures', false, @islogical);
parse(p, results, varargin{:});

%% Load results if filename provided; apply phase modulation to the copy that
% drives the Bode phase columns.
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

%% Load global config (publication sizing / fonts)
cfg = config_pbk_analysis();

%% Create output folder (just-in-time, mirror generate_figure_9)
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
output_folder = fullfile(output_folder, 'figure_s3');
if ~exist(output_folder, 'dir')
    fprintf('Creating figure subfolder: %s\n', output_folder);
    [success, msg] = mkdir(output_folder);
    if ~success
        error('Failed to create figure subfolder: %s\nError: %s', output_folder, msg);
    end
end

%% Create ONE figure at the paper width (6.93 in, every paper figure)
% Near-square canvas for the 3x3 grid, with a 0.20 in top strip for the
% column letters.
fig_height_in = 6.80;
top_strip_in  = 0.20;
fig = new_paper_figure(fig_height_in, cfg);
fig_width_in = cfg.visualization.figure_width_in;

%% 3x3 tiled layout: COLUMNS = compartment (A Blood, B RB tissue, C Liver),
% ROWS (top->bottom) = T4 phase, T3 phase, PAR. Only the three columns are
% lettered (A/B/C), matching the Figure 9 column-labeling convention.
tl = tiledlayout(fig, 3, 3, 'TileSpacing', 'compact', 'Padding', 'compact');
tl.Units = 'inches';
tl.OuterPosition = [0, 0, fig_width_in, fig_height_in - top_strip_in];

%% Create the nine tiles, then map them onto the plotter's fixed panel order.
% plot_bode_vs_ode_scatter expects ParentAxes(1..9) in this order:
%   1 fT4B ph  2 fT3B ph  3 Blood PAR
%   4 T4RBT ph 5 T3RBT ph 6 RBT PAR
%   7 T4LT ph  8 T3LT ph  9 Liver PAR
% Our grid places compartments in COLUMNS, so tile numbering (row-major) is:
%   tile1 A/T4ph  tile2 B/T4ph  tile3 C/T4ph
%   tile4 A/T3ph  tile5 B/T3ph  tile6 C/T3ph
%   tile7 A/PAR   tile8 B/PAR   tile9 C/PAR
% panel_to_tile(panel) = the grid tile that should hold that panel.
tile = gobjects(1, 9);
for t = 1:9
    tile(t) = nexttile(tl, t);
end
panel_to_tile = [1 4 7 2 5 8 3 6 9];  % panel order -> grid tile
ax = tile(panel_to_tile);

fprintf('\nGenerating Figure S3 panels (Bode vs ODE validation scatter)...\n');
fprintf('Note: Loads cached ODE results if available.\n');
plot_bode_vs_ode_scatter(results, 'ParentAxes', ax);

%% Phase-panel ticks. Both axes of a phase panel share one tick set, every
% tick labelled (the -12 / -3 the axes share at the corner included):
%   [-12 12] -> every 6 h, as in Figures 7, 8 and S2
%   [ -3  0] -> every 0.5 h (middle column A, fT3B), as Figure 7E
% Top row = tiles 1,2,3; middle row = tiles 4,5,6.
set_phase_axes(tile(1), -12:6:12);
set_phase_axes(tile(2), -12:6:12);
set_phase_axes(tile(3), -12:6:12);
set_phase_axes(tile(4), -3:0.5:0);
set_phase_axes(tile(5), -12:6:12);
set_phase_axes(tile(6), -12:6:12);

%% Typography, column letters A-C over each column's top panel, save
apply_figure_typography(fig, cfg);
place_panel_letters(fig, {'A', tile(1); 'B', tile(2); 'C', tile(3)}, cfg);
filepath = fullfile(output_folder, 'Figure_S3_combined');
save_figure_composite(fig, filepath, cfg);

if p.Results.CloseFigures
    close(fig);
end

fprintf('\n=== Figure S3 combined (3x3 composite) generated successfully ===\n');
fprintf('Output folder: %s\n', output_folder);
fprintf('  Column A: Free Blood (T4 phase / T3 phase / Blood PAR, top to bottom)\n');
fprintf('  Column B: RB Tissue  (T4 phase / T3 phase / RBT PAR)\n');
fprintf('  Column C: Liver      (T4 phase / T3 phase / Liver PAR)\n');

end

%% ------------------------------------------------------------------------
function result = isAbsolutePath(pathStr)
if ispc
    result = ~isempty(regexp(pathStr, '^[A-Za-z]:\\', 'once'));
else
    result = ~isempty(pathStr) && pathStr(1) == filesep;
end
end

%% ------------------------------------------------------------------------
function set_phase_axes(ax, ticks)
% SET_PHASE_AXES Same limits and ticks on x and y, every tick labelled.
xlim(ax, [ticks(1) ticks(end)]);
ylim(ax, [ticks(1) ticks(end)]);
ax.XTick = ticks;
ax.YTick = ticks;
ax.XTickLabelMode = 'auto';
ax.YTickLabelMode = 'auto';
ax.XTickLabelRotation = 0;
end
