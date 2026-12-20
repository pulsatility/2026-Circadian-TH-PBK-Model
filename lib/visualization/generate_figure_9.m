function fig = generate_figure_9(results, varargin)
% GENERATE_FIGURE_9 Assemble Figure 9 as ONE 3x3 double-column composite figure
%
% Builds a single tiledlayout figure containing the nine Figure 9 sine-wave
% panels at the paper width (6.93 in) and a fixed PHYSICAL size so
% it pastes into PowerPoint as one object with zero manual resizing and fonts
% stay locked at their point size. Each panel is rendered into a provided tile
% via the 'ParentAxes' option on plot_sine_wave_dual_axis_ode, which switches to
% the global config fonts (8 pt) in composite mode.
%
% Panel layout (3 rows x 3 cols, row-major tile numbering):
%   columns = conversion tier, rows = compartment
% Each column carries a bold letter (12 pt, flush left of its plot box) and a
% bold title (cfg title_size, centred over the box) on one line ABOVE the row.
% Titles use IC / EC, as Figures 4-6 (since 2026-12-03; were "Intrathyroidal
% Dominant" / "Extrathyroidal Dominant"): "IC Dominant", "EC Dominant", "Balanced".
%   A (IC)             B (EC)             C (Balanced)
%   1 Free Blood       1 Free Blood       1 Free Blood
%   2 RB Tissue        2 RB Tissue        2 RB Tissue
%   3 Liver            3 Liver            3 Liver
% Selective axis visibility (matches the standalone version):
%   - Col A (Intra):    T4 label+ticks on the LEFT axis only
%   - Col B (Extra):    no Y-axis labels/ticks on either side
%   - Col C (Balanced): T3 label+ticks on the RIGHT axis only
%   - X-axis label:     bottom row (Liver) only; ticks always visible
%   - TSH signal:       Row 1 (Free Blood) panels only
% The three representative samples (one per tier) are auto-selected from the
% Monte Carlo data via select_tier_samples, and every panel shares one Y-axis
% span (global_max_frac) computed from all three ODE simulations.
%
% Syntax:
%   fig = generate_figure_9(results)
%   fig = generate_figure_9(results, 'OutputFolder', 'my_outputs')
%   generate_figure_9('data.mat')  % Can also accept a filename
%
% Inputs:
%   results - Monte Carlo results structure OR filename of .mat file
%             (typically the Figure 6 simulation data)
%
% Optional Name-Value Pairs:
%   'OutputFolder' - Output folder (default: 'outputs'); subfolder 'figure_9/'
%                    is created within it
%   'SaveFormat'   - 'fig_png' (default): saves .fig + .png. Vector PDF is
%                    intentionally not written (export a PDF from PowerPoint at
%                    submission).
%   'CloseFigures' - Close the composite figure after saving (default: false)
%
% Outputs:
%   fig - Figure handle of the combined composite
%
% Saved files (OutputFolder/figure_9/):
%   - Figure_9_combined.fig  (editable MATLAB figure)
%   - Figure_9_combined.png  (600 dpi raster; paste into PowerPoint)
%
% See also: reproduce_paper, plot_sine_wave_dual_axis_ode,
%           select_tier_samples, run_time_domain_simulation, generate_figure_7

%% Parse inputs
p = inputParser;
addRequired(p, 'results');  % Can be struct or filename
addParameter(p, 'OutputFolder', 'outputs', @ischar);
addParameter(p, 'SaveFormat', 'fig_png', @(x) ismember(x, {'fig_png', 'all'}));
addParameter(p, 'CloseFigures', false, @islogical);
parse(p, results, varargin{:});

%% Load results if filename provided (mirror generate_figure_7 behavior)
% results_raw drives the ODE time-domain simulation; results (phase-modulated)
% drives the tier selection.
results_raw = results;
if ischar(results) || isstring(results)
    fprintf('Loading results from: %s\n', results);
    results_raw = load_monte_carlo_results(results);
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

%% Create output folder (just-in-time, mirror generate_figure_7)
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
output_folder = fullfile(output_folder, 'figure_9');
if ~exist(output_folder, 'dir')
    fprintf('Creating figure subfolder: %s\n', output_folder);
    [success, msg] = mkdir(output_folder);
    if ~success
        error('Failed to create figure subfolder: %s\nError: %s', output_folder, msg);
    end
end

%% Select 3 representative samples (intra / balanced / extra)
fprintf('\nSelecting 3 representative samples (tiers)...\n');
[mc_intra, mc_balanced, mc_extra] = select_tier_samples(results);

scenario_list = { ...
    mc_intra,    'intra',    'High Intrathyroidal'; ...
    mc_balanced, 'balanced', 'Balanced'; ...
    mc_extra,    'extra',    'High Extrathyroidal' };

%% Pre-pass: run all 3 ODE sims to compute a shared Y-axis span (global_max_frac)
fprintf('Running ODE simulations for the 3 tiers...\n');
ode_cache = cell(size(scenario_list, 1), 1);
global_max_frac = 0;
for k = 1:size(scenario_list, 1)
    mc_k = scenario_list{k, 1};
    [t_k, y_k, ~, ~, ~, ~, proc_k] = run_time_domain_simulation(results_raw, mc_k);
    ode_cache{k} = struct('t_out', t_k, 'y_out', y_k, 'proc', proc_k);
    t_h_k   = t_k / 3600;
    last24k = t_h_k >= (t_h_k(end) - 24);
    for si = [1, 5, 34, 35, 44, 45]
        ss   = y_k(last24k, si);
        frac = ((max(ss) - min(ss)) / 2) / mean(ss);
        global_max_frac = max(global_max_frac, frac);
    end
end
global_max_frac = global_max_frac * 1.2;
fprintf('Shared Y-axis span (all panels): +/-%.2f%% of mesor\n', global_max_frac * 100);

%% Create ONE figure at the paper width (6.93 in), screen-independent
% Roughly square: 3 rows x 3 cols of landscape sine panels.
fig_width_in  = cfg.visualization.figure_width_in;   % 6.93 in, as every paper figure
fig_height_in = fig_width_in * 0.95;  % near-square canvas for the 3x3 grid + letter line
fig = new_paper_figure(fig_height_in, cfg);   % invisible, exact size

%% 3x3 tiled layout: rows = compartments, columns = tiers
tl = tiledlayout(fig, 3, 3, 'TileSpacing', 'compact', 'Padding', 'compact');
% Since 2026-12-04 the layout is placed by OuterPosition with a strip kept
% free at the top for the panel letters. The old manual tl.Position (inner
% box) was laid out differently on screen and at export -- the plots moved
% 0.2 in up in the PNG -- so anything measured from the axes (the letters)
% landed in the wrong place. OuterPosition lets the layout fit the outer
% dual-axis labels itself, and it is the same at both times.
tl.Units = 'inches';
tl.OuterPosition = [0 0 fig_width_in fig_height_in - 0.20];

%% Grid definition (matches the standalone generator)
% Column order: A = Intra, B = Extra, C = Balanced
col_order  = [1, 3, 2];  % scenario_list indices: intra=1, extra=3, balanced=2
col_labels = {'A', 'B', 'C'};

% Row order: 1 = Free Blood, 2 = RB Tissue, 3 = Liver
% Columns: suffix, label, T4_col, T3_col, T4_label, T3_label, unit scale
% Labels use the paper's species names (italic, as every other figure) with
% units. The model works in pM; tissue rows are shown in nM (scale 1e-3) so
% their ticks read 9.8 / 230 rather than needing a x10^4 / x10^5 multiplier.
row_info = { ...
    'free_blood',  'Free Blood',  1,  5,  '{\itfT4} (pM)',  '{\itfT3} (pM)',  1; ...
    'RB_tissue',   'RB Tissue',   34, 35, '{\itT4RBT} (nM)', '{\itT3RBT} (nM)', 1e-3; ...
    'liver',       'Liver',       44, 45, '{\itT4LT} (nM)',  '{\itT3LT} (nM)',  1e-3 };

ax_A_top = gobjects(1);   % handle to the top-left (col A) tile, for the 'A' letter
ax_top   = gobjects(1, 3);  % top-row tile of each column, for letters + titles
for ci = 1:3  % columns: A = Intra, B = Extra, C = Balanced
    k = col_order(ci);

    % Column-specific Y-axis visibility:
    %   Col A (Intra): T4 (left) only; Col B (Extra): none; Col C (Balanced): T3 (right) only
    switch ci
        case 1, showT4 = true;  showT3 = false;
        case 2, showT4 = false; showT3 = false;
        case 3, showT4 = false; showT3 = true;
    end

    t_out   = ode_cache{k}.t_out;
    y_out   = ode_cache{k}.y_out;
    t_hours = t_out / 3600;

    for ri = 1:3  % rows: 1 = Free Blood, 2 = RB Tissue, 3 = Liver
        t4_col   = row_info{ri, 3};
        t3_col   = row_info{ri, 4};
        t4_label = row_info{ri, 5};
        t3_label = row_info{ri, 6};

        showXLabel = (ri == 3);  % X-axis label on the bottom (Liver) row only

        if ri == 1  % TSH signal on Row 1 (Free Blood) panels only
            tsh_norm = sin(2*pi*(t_hours/24 - 40/360 + 0.25));
        else
            tsh_norm = [];
        end

        fprintf('Generating Figure 9 panel [%s%d]...\n', col_labels{ci}, ri);
        ax = nexttile(tl, (ri-1)*3 + ci);
        if ri == 1
            ax_top(ci) = ax;   % top-row tiles anchor the letters and titles
            if ci == 1
                ax_A_top = ax;
            end
        end
        unit_scale = row_info{ri, 7};
        plot_sine_wave_dual_axis_ode(t_hours, unit_scale * y_out(:, t4_col), unit_scale * y_out(:, t3_col), ...
            'T4Label', t4_label, 'T3Label', t3_label, 'MaxFrac', global_max_frac, ...
            'TshSignal', tsh_norm, ...
            'ShowT4Axis', showT4, 'ShowT3Axis', showT3, 'ShowXLabel', showXLabel, ...
            'ParentAxes', ax);

    end
end

%% Column titles, type standard, panel letters, save
% One letter per column (A IC-led, B EC-led, C Balanced): the columns are the
% scenarios the caption describes. Titles say "-led", as Figures 4-6.
col_titles = {'IC-led', 'EC-led', 'Balanced'};
for ci = 1:3
    title(ax_top(ci), col_titles{ci}, 'FontWeight', 'normal');
end
apply_figure_typography(fig, cfg);
place_panel_letters(fig, {'A', ax_top(1); 'B', ax_top(2); 'C', ax_top(3)}, cfg);
save_figure_composite(fig, fullfile(output_folder, 'Figure_9_combined'), cfg);

if p.Results.CloseFigures
    close(fig);
end

fprintf('\n=== Figure 9 combined (3x3 double-column composite) generated successfully ===\n');
fprintf('Output folder: %s\n', output_folder);
fprintf('  Column A: High intrathyroidal (T4 left axis only)\n');
fprintf('  Column B: High extrathyroidal (no Y-axes)\n');
fprintf('  Column C: Balanced (T3 right axis only)\n');

end

%% ------------------------------------------------------------------------
function result = isAbsolutePath(pathStr)
if ispc
    result = ~isempty(regexp(pathStr, '^[A-Za-z]:\\', 'once'));
else
    result = ~isempty(pathStr) && pathStr(1) == filesep;
end
end
