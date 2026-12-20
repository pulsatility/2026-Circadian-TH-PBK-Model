function fig = generate_figure_s1(results, varargin)
% GENERATE_FIGURE_S1 Assemble Figure S1 (the Figure 6 parameter supplement) as
% ONE 5-row x 3-column composite at the paper width
%
% The raw parameters behind Figure 6 (all processes oscillate), blue / green
% by whether fT4B falls inside the Figure 4 fT4B range. Raw beta and alpha
% only: no ratios or phase differences. Cited in the Figure 6 results, so it
% comes first among the supplementary figures: it is Figure S1 (named
% generate_figure_6_supplement until the 2026-12-04 renumbering, when the code
% S-numbers were moved to match the manuscript). Current as of 2026-11-27. One letter per ROW (since
% 2026-11-27; was A-O per panel), so the legend describes each row once:
%   A  overlaid histograms (as Fig 6B) of beta (DNS), beta (IC), beta (EC)
%   B  overlaid histograms (as Fig 6B) of alpha (DNS), alpha (IC), alpha (EC)
%   C  DNS-led points: alpha DNS-IC, DNS-EC, IC-EC scatters
%   D  IC-led points:  same three pairs
%   E  EC-led points:  same three pairs
% Rows 3-5 split the points by the largest source of the fT3 rhythm, the same
% groups as Figure 6D.
%
% Syntax:
%   fig = generate_figure_s1(results)
%   generate_figure_s1('data.mat', 'CloseFigures', true)
%
% Inputs:
%   results - Monte Carlo results structure OR filename of .mat file
%             (the Figure 6 simulation data)
%
% Optional Name-Value Pairs:
%   'OutputFolder' - Output folder (default: 'outputs'); subfolder
%                    'figure_s1/' is created within it
%   'Bounds'       - Bounds structure (default: config_filtering_bounds())
%   'Fig4DataPath' - Figure 4 data, for the fT4B range (default:
%                    'data/paper/figure_4_simulation.mat', repo-root anchored)
%   'CloseFigures' - Close the composite figure after saving (default: false)
%
% Saved files (OutputFolder/figure_s1/):
%   - Figure_S1_combined.fig / .png (dpi capped at 4096 px long side)
%
% See also: generate_figure_6, plot_fT4_range_parameter_hist,
%           plot_alpha_raw_pair, fT4_range_parameter

p = inputParser;
addRequired(p, 'results');
addParameter(p, 'OutputFolder', 'outputs', @ischar);
addParameter(p, 'Bounds', [], @(x) isempty(x) || isstruct(x));
addParameter(p, 'Fig4DataPath', 'data/paper/figure_4_simulation.mat', @ischar);
addParameter(p, 'CloseFigures', false, @islogical);
parse(p, results, varargin{:});

if ischar(results) || isstring(results)
    fprintf('Loading results from: %s\n', results);
    results = load_monte_carlo_results(results, 'ApplyPhaseMod', true);
else
    phase_fields = fieldnames(results.outputs.phase_change);
    for i = 1:length(phase_fields)
        results.outputs.phase_change.(phase_fields{i}) = ...
            arrayfun(@PHASE_MOD, results.outputs.phase_change.(phase_fields{i}));
    end
end

cfg = config_pbk_analysis();
bounds = p.Results.Bounds;
if isempty(bounds), bounds = config_filtering_bounds(); end
fig4_path = p.Results.Fig4DataPath;
if strcmp(fig4_path, 'data/paper/figure_4_simulation.mat')
    root_dir = fileparts(fileparts(fileparts(mfilename('fullpath'))));
    fig4_path = fullfile(root_dir, 'data', 'paper', 'figure_4_simulation.mat');
end

output_folder = fullfile(resolve_output_folder(p.Results.OutputFolder), 'figure_s1');
if ~exist(output_folder, 'dir'), mkdir(output_folder); end

%% Paper width (6.93 in); five rows on one page, under the 8.75 in
% maximum (it was 9.6 in at 7.09 in wide). 0.20 in on top for the letters.
fig_height_in = 8.70;
top_strip_in  = 0.20;
fig = new_paper_figure(fig_height_in, cfg);
fig_width_in = cfg.visualization.figure_width_in;
% 18 grid rows: each histogram row spans 3 and each scatter row 4, so the
% histograms run wide and short and the square scatters get the height back
% (since 2026-11-26; equal rows of squares left wide side gutters).
tl = tiledlayout(fig, 18, 3, 'TileSpacing', 'compact', 'Padding', 'compact');
tl.Units = 'inches';
tl.OuterPosition = [0, 0, fig_width_in, fig_height_in - top_strip_in];
row_start = [1 4 7 11 15]; row_span = [3 3 4 4 4];

procs = {'DNS', 'IC', 'EC'};
axs = gobjects(1, 15);
common = {'Bounds', bounds, 'Fig4DataPath', fig4_path};

%% Rows 1-2: raw beta, then raw alpha
for r = 1:2
    par = {'beta', 'alpha'};
    for c = 1:3
        t = 3*(r-1) + c;
        axs(t) = nexttile(tl, 3*(row_start(r)-1) + c, [row_span(r) 1]);
        plot_fT4_range_parameter_hist(results, 'Parameter', par{r}, 'Process', procs{c}, ...
            'Style', 'overlay', 'ParentAxes', axs(t), common{:});   % as Fig 6B (since 2026-11-27)
    end
end

%% Rows 3-5: raw alpha pairs, one row per largest fT3 source
pairs = {'DNS-IC', 'DNS-EC', 'IC-EC'};
for g = 1:3
    for c = 1:3
        t = 6 + 3*(g-1) + c;
        axs(t) = nexttile(tl, 3*(row_start(2+g)-1) + c, [row_span(2+g) 1]);
        plot_alpha_raw_pair(results, 'Pair', pairs{c}, 'Group', procs{g}, ...
            'ParentAxes', axs(t), common{:});
    end
end

for ax = axs(7:15), ax.PlotBoxAspectRatio = [1 1 1]; end   % scatters only

% One letter per row, above-left of its first panel
apply_figure_typography(fig, cfg);
place_panel_letters(fig, {'A', axs(1); 'B', axs(4); 'C', axs(7); 'D', axs(10); 'E', axs(13)}, cfg);
save_figure_composite(fig, fullfile(output_folder, 'Figure_S1_combined'), cfg);
if p.Results.CloseFigures, close(fig); end
end
