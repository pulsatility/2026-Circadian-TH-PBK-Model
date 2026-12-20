function fig = generate_figure_10(results, varargin)
% GENERATE_FIGURE_10 Assemble Figure 10 -- the TH system as a low-pass filter,
% and what that filtering costs a blood measurement.
%
% Figure 10 is the BALANCED conversion tier. The same layout at the other two
% tiers ARE paper figures: Figure S4 is high-intrathyroidal and Figure S5 is
% high-extrathyroidal, drawn by generate_figure_s4 and generate_figure_s5,
% which call this with 'Tier' and their own 'FigureName'.
% workflows/utilities/reference/analyze_tier_frequency_response draws the same layout at
% any tier as an unnumbered analysis utility.
%
% 6x2 double-column composite, portrait. COLUMNS are species -- T4 left, T3
% right -- so each T4/T3 pair reads horizontally. Rows descend through the six
% measurements, walking one species from plasma through both tissues:
%   A/G  Plasma magnitude vs frequency, one trace per THBP composition.
%        Carries the corner frequency and the effect of THBP loss.
%   B/H  Plasma phase vs frequency, same two traces.
%   C/I  RB TISSUE magnitude vs frequency, same two traces.
%   D/J  RB TISSUE phase vs frequency, same two traces.
%   E/K  LIVER TISSUE magnitude vs frequency, same two traces.
%   F/L  LIVER TISSUE phase vs frequency, same two traces.
% Letters run DOWN each column (A-F left, G-L right), following the layout's
% own reading order.
%
% SHARED FREQUENCY AXIS: all twelve panels sweep the same frequency window, so
% only the bottom row carries x tick labels and the x title is drawn once for
% the whole layout. Upper rows keep their tick marks and grid. Suppressing
% eleven redundant axes is what makes six rows fit the page height.
%
% CORNER FREQUENCY: the frequency at which a channel's response has fallen to
% 1/sqrt(2) of its DC gain (the -3 dB point), i.e. where the system stops
% following an input and starts attenuating it. Values are in the figure's
% metrics CSV; they are not marked on the panels.
%
% Every panel is the same two-scenario THBP ablation -- the whole binding pool
% against none of it; rows 1-2 read it out in plasma, rows 3-4 in RB tissue and
% rows 5-6 in liver. Reading a column top to bottom is therefore a direct
% plasma-vs-tissue
% comparison of the SAME manipulation, which is the argument the figure exists
% to make: the TH system is a low-pass filter whose corner sits ~56x below the
% circadian band (fT4 corner 0.0178 /day, tau ~9 d vs 1 /day), so a 36-41% TSH
% rhythm necessarily arrives as a few percent. Removing the pool unmasks that
% rhythm (fT4 3.2% -> 67.7% at 1/day in plasma). Tissue does not follow plasma
% through the ablation, so what the binding proteins buffer most is the
% compartment that gets measured.
%
% ONLY THE TWO BOUNDS ARE DRAWN. Intermediate compositions (TBG only, TTR+ALB,
% and the rest of the eight) are omitted because they are near-superimposed on
% the full complement -- every one sits within ~1.4x of it on every channel and
% every site, against 21x for total loss. That redundancy is a real result, and
% it is the subject of analyze_thbp_scenario_blocks and
% analyze_thbp_complement_pairs; carrying it here would add four overlapping
% curves without adding an argument. What this figure needs is the range.
%
% LIVER is carried alongside RB tissue. The two do not respond alike -- at the
% circadian band liver stays close to plasma in amplitude while RB receives
% about a third of it -- so showing only one would invite a reader to
% generalise from whichever was chosen. Both are already computed for the
% metrics CSV, so plotting them costs two rows and no extra Bode runs.
%
% OPEN LOOP: HPT feedback is excluded from the model (see Methods), so the
% corner reported here is a distribution-and-metabolism corner, not a
% closed-loop one. Adding feedback would move it. The corner is nonetheless
% the system's own dominant mode rather than a fitting artefact: it matches
% the slowest non-zero Jacobian eigenvalue (0.0178 /day) to three significant
% figures. See compute_bode_metrics.
%
% PHASE CONVENTION: phase is reported relative to TSH, matching the rest of
% the paper, and therefore includes the imposed input phase alpha. WITHIN one
% figure all twelve panels are directly comparable, because both traces in
% every panel come from the same Monte Carlo sample and so share one alpha.
%
% ACROSS tiers they are NOT. Each tier draws a different sample carrying a
% different alpha, so an absolute phase in Figure S4 or S5 is not on the same
% clock as one here. Magnitude carries no such caveat -- it is
% percent of each scenario's own steady state -- so the amplitude rows
% (A/C/E/G/I/K) compare freely across tiers, and the phase rows should be read
% for the SHAPE of the roll-off rather than for absolute lag.
%
% Syntax:
%   fig = generate_figure_10(results)
%   fig = generate_figure_10(results, 'OutputFolder', 'my_outputs')
%   generate_figure_10('figure_6_simulation.mat')
%
% Inputs:
%   results - Monte Carlo results structure OR filename of .mat file
%             (typically the Figure 6 simulation data)
%
% Optional Name-Value Pairs:
%   'OutputFolder' - Output folder (default: 'outputs'); a subfolder named for
%                    the figure ('figure_10/', 'figure_s4/', 'figure_s5/') is
%                    created within it
%   'Tier'         - Conversion tier whose representative sample is drawn:
%                    'balanced' (default, Figure 10), 'intra' (Figure S4), or
%                    'extra' (Figure S5). Selected by select_tier_samples. A
%                    non-balanced tier requires an explicit 'FigureName'.
%   'FigureName'   - Override the output name, which otherwise is 'Figure_10'.
%                    Required for the non-balanced tiers so that nothing this
%                    writes is silently misnamed. The lowercased name is also
%                    the output subfolder and the metrics CSV's prefix.
%   'CloseFigures' - Close the figure after saving (default: false)
%
% Outputs:
%   fig - Figure handle
%
% Saved files (OutputFolder/<figure>/), e.g. for the default balanced tier:
%   - Figure_10.fig / .png       (600 dpi raster; paste into PowerPoint)
%   - figure_10_metrics.csv      DC gain, corner frequency, equivalent time
%                               constant, and circadian magnitude/phase per
%                               composition and channel. The Discussion's
%                               numbers are quoted from this file.
%
% See also: reproduce_paper, generate_figure_s4, generate_figure_s5,
%           compute_bode_s3_v3, bode_panel_helpers, select_tier_samples,
%           analyze_tier_frequency_response

%% Parse inputs
p = inputParser;
addRequired(p, 'results');
addParameter(p, 'OutputFolder', 'outputs', @ischar);
addParameter(p, 'CloseFigures', false, @islogical);
addParameter(p, 'Tier', 'balanced', ...
    @(s) any(strcmpi(s, {'intra','balanced','extra'})));
addParameter(p, 'FigureName', '', @ischar);
parse(p, results, varargin{:});

tier = lower(p.Results.Tier);

% This function draws whichever tier it is asked for; the CALLER decides what
% the result is called. Figure 10 is the balanced tier, Figures S4 and S5 are
% the intrathyroidal and extrathyroidal ones (generate_figure_s4/_s5), and
% analyze_tier_frequency_response draws any tier as an unnumbered utility. A
% non-balanced tier with no name is still a caller error rather than a
% silently-misnamed figure.
if ~isempty(p.Results.FigureName)
    figure_name = p.Results.FigureName;
elseif strcmp(tier, 'balanced')
    figure_name = 'Figure_10';
else
    error('generate_figure_10:tierNeedsName', ...
        ['Tier ''%s'' does not name its own figure. Call it through ' ...
         'generate_figure_s4, generate_figure_s5, or ' ...
         'analyze_tier_frequency_response, or pass an explicit ' ...
         '''FigureName''.'], tier);
end
% 'Figure_10' -> 'figure_10' for the folder, 'figure_10_metrics.csv' for the CSV.
figure_slug = lower(figure_name);

tier_labels = struct('intra', 'high intrathyroidal', ...
                     'balanced', 'balanced', ...
                     'extra', 'high extrathyroidal');
tier_label = tier_labels.(tier);

% Relative folders resolve against the REPO ROOT, not pwd -- see
% resolve_output_folder. Absolute paths from a caller pass through.
base_output_folder = resolve_output_folder(p.Results.OutputFolder);
output_folder = fullfile(base_output_folder, figure_slug);
% mkdir with a relative path resolves against MATLAB's cwd, which is not the
% repo root when the driver is invoked via -batch. Create the parent first so
% a nested relative path cannot fail on a missing intermediate directory.
if ~exist(base_output_folder, 'dir'), mkdir(base_output_folder); end
if ~exist(output_folder, 'dir'), mkdir(output_folder); end

%% Load results if a filename was provided
% results_raw drives the Bode computation; results (phase-modulated) drives
% tier selection -- the same split used by generate_figure_9.
results_raw = results;
if ischar(results) || isstring(results)
    fprintf('Loading results from: %s\n', results);
    results_raw = load_monte_carlo_results(results);
    results     = load_monte_carlo_results(results, 'ApplyPhaseMod', true);
end

% One representative sample per conversion tier. Figure 10 draws the balanced
% one; S4 and S5 draw the intrathyroidal- and extrathyroidal-dominant ones.
% The sample is the ONLY thing that differs between the three figures -- same
% panels, same two THBP bounds, same axes -- so the reader can lay them side by
% side and read the conversion route off the differences.
[mc_intra, mc_balanced, mc_extra] = select_tier_samples(results);
switch tier
    case 'intra',  mc_sample = mc_intra;
    case 'extra',  mc_sample = mc_extra;
    otherwise,     mc_sample = mc_balanced;
end
fprintf('Representative sample (%s tier): MC %d\n\n', tier_label, mc_sample);

%% THBP compositions -- the two bounds
% The whole binding pool against none of it, which is the widest manipulation
% the model admits and the one the argument rests on. Intermediate
% compositions are deliberately absent: they all sit within ~1.4x of the full
% complement on every channel and every site, so plotting them here adds four
% near-superimposed curves without adding an argument. That redundancy result
% is its own analysis -- see analyze_thbp_scenario_blocks and
% analyze_thbp_complement_pairs, which sweep all eight compositions.
thbp_masks = { ...
    'All THBPs',   [1 1 1]; ...
    'No THBPs',    [0 0 0] };


cfg = config_pbk_analysis();
H   = bode_panel_helpers();
[x_limits, ~] = H.freq_axis();

% Even 2-decade ticks, overriding the helper's [1e-4 1e0 1e3 1e6].
%
% That irregular set exists because a QUARTER-width panel (the old 2x4 layout)
% fits only about four horizontal 10^n labels, and the one even step that fits
% in four -- 3 decades -- skips 1e0, leaving the circadian band unlabelled. The
% helper's compromise was to pin 1e0 and spread unevenly around it.
%
% At 4x2 each panel is half the figure width, twice what it was, so six labels
% fit horizontally and the compromise is unnecessary: a uniform 2-decade step
% lands on 1e0 exactly and gives a regularly spaced axis. Overridden here
% rather than in bode_panel_helpers because Figures S4 and S5 and the block
% utilities still draw narrower panels where four ticks remain correct.
x_ticks = 10.^(-4:2:6);
freq_range = [log10(x_limits(1)), log10(x_limits(2))];

n_mask       = size(thbp_masks, 1);
bode_by_mask = cell(n_mask, 1);
for k = 1:n_mask
    fprintf('Computing Bode: %-12s [TBG=%d TTR=%d ALB=%d]\n', ...
        thbp_masks{k,1}, thbp_masks{k,2}(1), thbp_masks{k,2}(2), thbp_masks{k,2}(3));
    bode_by_mask{k} = compute_bode_s3_v3(results_raw, mc_sample, freq_range, thbp_masks{k,2});
end
fprintf('\n');

%% Metrics
channels = {'fT4B','fT3B','T4RBT','T3RBT','T4LT','T3LT'};
metrics  = compute_bode_metrics(bode_by_mask, thbp_masks(:,1), channels);
report_bode_metrics(metrics);
metrics_csv = fullfile(output_folder, [figure_slug '_metrics.csv']);
writetable(struct2table(metrics), metrics_csv);
fprintf('Saved: %s\n', metrics_csv);

%% Figure size -- set by PANEL width, not by page width
% 4 rows x 2 columns (portrait), sized so each panel's plot box matches the
% panel width the rest of the paper uses.
%
% This figure cannot simply take the full 180 mm double-column width. Fonts are
% absolute points at final print size (8 pt, never scaled), so how large type
% LOOKS is set by the panel it sits in, not by the figure. At two columns a
% full-width figure gives 2.85 in panels -- the widest in the paper, against
% 2.58 in for Figure 4 and 1.78 in for Figure 9 -- and identical 8 pt type
% reads visibly smaller in them. The figure was not using a smaller font; its
% panels were too big for the shared one.
%
% WIDTH IS FIXED AT DOUBLE-COLUMN, and the FONT is scaled instead.
%
% Every other composite exports at the full 180 mm width, which at 600 dpi is a
% ~3960-3990 px raster. Sizing this figure by panel width instead gave it a
% 2707 px raster -- and a narrower raster is the actual cause of the
% "Figure 10's type is smaller" problem. Placed at a common width on a slide or
% page, a 2707 px image is scaled up ~46% more than a 3990 px one, and its type
% shrinks by that factor relative to its neighbours. Point size is identical in
% both files; what differs is how much each is enlarged to fill the same space.
%
% So the figure takes the same width as everything else and keeps the shared
% font. Width is the one dimension that must not move: it is what every other
% composite uses and what the figure is scaled by when placed.
fig_width_in = cfg.visualization.figure_width_in;   % 6.93 in, as every paper figure (since 2026-12-04)

% Grid shape. Declared here because both the height calculation and the
% tiledlayout call need it; panel_rows below fills in what each row holds.
n_row = 6;   % 3 sites x {magnitude, phase}
n_col = 2;   % T4, T3


% FONT IS NOT SCALED. Every composite in the paper is 6.93 in wide and each is
% placed at the same width on the slide, so they all shrink by the same factor
% and 8 pt lands at the same size in every figure. Enlarging the type here
% would make Figure 10 the odd one out rather than match it to the others.
%
% An earlier revision scaled the font by 1.59x, reasoning that this figure's
% raster was narrower than its neighbours' and so would be enlarged more when
% placed. That holds only if figures are placed at their natural size; when
% every figure is scaled to a common WIDTH, pixel count does not affect type
% size at all, and neither does panel width -- only figure width does, and it
% is the same 6.93 in here as everywhere else.
font_scale = 1.0;

% Aspect 0.50, not the standard's 0.75 landscape. Six rows of 4:3 panels at
% this width would stand 13.4 in, far past the 247 mm (9.7 in) page limit --
% three sites x two measures does not fit as 4:3. Width cannot move, so the
% panels give up height and become wide and flat instead. The suppressed
% x-axes on rows 1-5 are what let a flat panel still read cleanly.
%
% 0.50 leaves each panel 1.41 in tall against the ~0.9 in the longest rotated
% y label needs, and puts the whole figure at ~9.1 in -- inside the page limit
% with room for a caption. Only the bottom row carries an x-axis, so the five
% rows above need room for a plot box and its y label but not for tick labels
% or an x title, which is what makes six rows fit at all.
% Target the PLOT BOX height directly rather than deriving it from an aspect
% ratio. 'loose' tile spacing consumes about 37% of each row's allotted height
% in inter-row gap, so a nominal height set from an aspect ratio does not
% survive to the drawn panel: aspect 0.50 asked for 1.41 in and produced 0.89.
% That is half what every other composite draws (Figures 3/5/8 sit at
% 1.70-1.84 in), and identical 8 pt type inside a panel half as tall is exactly
% what reads as "the font is too small" -- the type is right, the panel is
% short. 1.50 in lands within 15% of the others and keeps six rows on the page.
% 1.52 in of row pitch is what fits: 6 rows plus the bottom row's x-axis
% furniture lands at ~9.7 in, the page limit exactly. 'loose' spacing spends
% part of that on the inter-row gap, so the drawn plot box comes out near
% 1.3 in against the 1.70-1.84 in of Figures 3, 5 and 8. Six rows of
% full-height panels would need ~10.8 in and do not fit; this is the tallest
% panel the layout admits.
% 1.515, not 1.52. Six rows at 1.52 plus the bottom row's axis furniture came
% to 9.75 in, which overruns the 247 mm (9.72 in) page limit by 0.03 in -- small
% enough to look fine and still be a figure the typesetter has to scale down.
% The row pitch is what gives: 0.005 in per row is invisible and lands the
% figure exactly on the limit. tests/test_figure_9_layout asserts the limit, so
% a future increase to the pitch or to the x-axis allowance fails there rather
% than at submission.
% The figure must be <= 8.75 in
% tall, so the row pitch drops to 1.32 in; a 0.20 in strip at the top holds
% the first row's letters. new_paper_figure enforces the limit.
panel_h_in    = 1.32;
xaxis_extra_in = 0.50 * font_scale;   % bottom row only: tick labels + shared x title
fig_height_in = panel_h_in * n_row + xaxis_extra_in + 0.20;
% panel_h_in is derived from the TARGET panel width, not from the figure width:
% the plot box is what has to hold the 4:3 aspect, and the figure carries extra
% width for the axis furniture.

fig = new_paper_figure(fig_height_in, cfg);   % invisible, exact size

% 'loose' tile spacing, not 'compact'. The gap between the two columns has to
% hold the right column's y-axis label, its tick labels, AND its panel letter.
% At 'compact' there is not room for all three at this font scale: the letter
% lands either on the left panel's tick labels or on its own y label, depending
% which way it is nudged. 'loose' also loosens the ROWS, which costs vertical
% space -- fig_height_in above already accounts for it.
tl = tiledlayout(fig, n_row, n_col, 'TileSpacing', 'loose', 'Padding', 'compact');
% Placed by OuterPosition with a 0.20 in strip kept free at the top for the
% first row's letters (since 2026-12-04). The layout fits the axis furniture
% (y labels, tick labels, the shared x title, the last x tick label at the
% right edge) itself. The old hand-set inner Position clipped the right-most
% '10^6' and is laid out differently at export than on screen.
tl.Units = 'inches';
tl.OuterPosition = [0 0 fig_width_in fig_height_in - 0.20];

% Apply font_scale to the LOCAL copy of the config before anything reads it.
% Everything downstream -- ylabel, the layout xlabel, H.style_axes' tick
% labels, H.panel_letter's letters -- takes its size from cfg/v, so scaling
% here is what makes the whole figure consistent. cfg is a local struct
% returned by config_pbk_analysis, so this cannot leak into another figure.
cfg.visualization.font.label_size = cfg.visualization.font.label_size * font_scale;
cfg.visualization.font.tick_size  = cfg.visualization.font.tick_size  * font_scale;
cfg.visualization.font.title_size = cfg.visualization.font.title_size * font_scale;
% Line width is scaled too: an 8 pt-equivalent stroke beside 13 pt type reads
% thin, and the standard ties stroke weight to type size.
cfg.visualization.line_width = cfg.visualization.line_width * font_scale;

C   = H.colors();
v   = cfg.visualization;
lw  = v.line_width;

% Colour = hormone, line style = THBP condition (since 2026-12-04).
% The T4 column is drawn in the paper's T4 royal blue and the T3 column in
% its T3 vermilion, as in Figures 7-9; All THBPs is solid and No THBPs is
% dashed in a lighter tint of the same hue. The previous MATLAB default
% blue/orange pair put "No THBPs" in exactly the paper's T3 vermilion, so it
% read as "T3". Line style also keeps the two cases apart in greyscale.
hormone_colors = {[0.00 0.27 0.60], [0.55 0.65 0.80];    % T4: royal blue, faded denim
                  [0.85 0.33 0.10], [0.93 0.62 0.48]};   % T3: vermilion, soft apricot
mask_styles = {'-', '--'};
mask_widths = [1.0 1.0];


% Panel map: COLUMNS are species (T4 left, T3 right), ROWS are the four
% measurements. A T4/T3 pair therefore sits side by side on every row, which is
% the comparison the figure is read for; and each column, top to bottom, walks
% one species from plasma to tissue.
%
% Letters run DOWN each column (A-D left, E-H right) rather than across, so
% they follow the reading order the layout implies.
%
% {channel, measure, ylabel suffix, letter T4 col, letter T3 col}
panel_rows = { ...
    'fT4B',  'fT3B',  'mag',   'magnitude (%)', 'A', 'G'; ...
    'fT4B',  'fT3B',  'phase', 'phase (h)',     'B', 'H'; ...
    'T4RBT', 'T3RBT', 'mag',   'magnitude (%)', 'C', 'I'; ...
    'T4RBT', 'T3RBT', 'phase', 'phase (h)',     'D', 'J'; ...
    'T4LT',  'T3LT',  'mag',   'magnitude (%)', 'E', 'K'; ...
    'T4LT',  'T3LT',  'phase', 'phase (h)',     'F', 'L' };
% Y labels are two lines, species over measure (since 2026-12-04). On one
% line 'fT4B magnitude (%)' is longer than a ~1 in panel is tall, which is
% why it used to be abbreviated to 'mag'; stacked, the full word fits.

ax_all = gobjects(n_row, n_col);

for r = 1:n_row
    measure = panel_rows{r,3};
    ylab_sfx = panel_rows{r,4};

    for c = 1:n_col
        ch  = panel_rows{r,c};          % col 1 = T4 channel, col 2 = T3
        lab = H.species_label(ch);
        ax  = nexttile(tl, (r-1)*n_col + c);
        ax_all(r,c) = ax;
        hold(ax, 'on');

        h = gobjects(n_mask,1);
        for k = 1:n_mask
            bd = bode_by_mask{k};
            if strcmp(measure, 'mag')
                h(k) = loglog(ax, bd.freq, abs(bd.pct.(ch)), mask_styles{k}, ...
                    'Color', hormone_colors{c, k}, 'LineWidth', lw * mask_widths(k));
            else
                h(k) = semilogx(ax, bd.freq, bd.phase.(ch) / 15, mask_styles{k}, ...
                    'Color', hormone_colors{c, k}, 'LineWidth', lw * mask_widths(k));
            end
        end

        % Corner frequencies are reported in the metrics CSV rather than
        % marked on the curve: with two traces the shoulder is legible unaided,
        % and the markers sat close enough to the circadian reference line to
        % read as data.
        H.circadian_line(ax, cfg);
        hold(ax, 'off');
        if strcmp(measure, 'mag')
            set(ax, 'XScale', 'log', 'YScale', 'log');
        else
            set(ax, 'XScale', 'log');
        end
        ylabel(ax, {lab, ylab_sfx}, ...
            'FontName', v.font.family, 'FontSize', v.font.label_size, 'Color', C.labels);

        H.style_axes(ax, cfg, x_limits, x_ticks);

        % SHARED FREQUENCY AXIS: every panel is the same frequency sweep over
        % the same window, so only the bottom row carries tick labels. The
        % upper rows keep their tick MARKS -- the grid still reads -- but drop
        % the text, which is what frees the vertical space four rows need.
        if r < n_row
            set(ax, 'XTickLabel', []);
        end
    end
end

% Every column is now a frequency axis, so the layout-wide xlabel is correct
% again (the bar-chart column that needed a hand-placed label is gone).
xlabel(tl, 'Frequency (1/day)', 'FontName', v.font.family, ...
    'FontSize', v.font.label_size, 'Color', C.labels);

%% Y ticks -- four per panel, chosen rather than left to MATLAB
% MATLAB's automatic ticks gave a different count in nearly every panel (two
% in one magnitude panel, six in another), which makes eight panels that share
% a frequency axis look like eight unrelated plots. Four is the count that
% fits this panel height without crowding, so every panel is pinned to four.
%
% Magnitude panels are decade-spaced: the data spans 6-8 decades, so ticks are
% placed every Nth decade with N chosen to land on four, and the limits are
% snapped out to whole decades first so the ticks sit on round powers.
% The axis range always EXPANDS to contain the ticks, never contracts to them:
% the tick grid is cosmetic and the data is not, so where a whole number of
% steps does not fit the data exactly, the extra room goes to the axis.
%
% The rules start from the plotted data's own range (plotted_y_range), never
% from ylim. MATLAB's automatic limits depend on the axes' size in pixels at
% the moment they are read, so the same data gave Figure S5's T3RBT panel
% -6..3 in one session and -10..5 in another. A 12 h step is left out of the
% phase steps because, from the data alone, it would give Figure S4's T3LT
% panel -24..12 instead of the published -30..15.
% Magnitude and phase now alternate by ROW (rows 1,3 magnitude; rows 2,4
% phase), so the measure is read off panel_rows rather than the column index.
for r = 1:n_row
    is_mag = strcmp(panel_rows{r,3}, 'mag');
    for c = 1:n_col
        ax = ax_all(r,c);
        yl = plotted_y_range(ax);
        if is_mag
            % Top pinned at 10^2, and the ticks built DOWNWARD from it.
            %
            % Magnitude is percent of each scenario's own steady state, and
            % this is a low-pass filter: there is no gain anywhere, so nothing
            % can sit meaningfully above 100%. Letting the axis auto-scale gave
            % A and E a 10^5 ceiling and three empty decades, which reads as
            % though the curves might rise into them. (The largest DC gain in
            % the data is 102.65% -- No THBPs, T4LT -- a hair over 100 from the
            % steady-state normalisation, not real gain; 10^2 is the tick and
            % the axis limit runs slightly above it so that curve is not
            % clipped.)
            hi = 2;
            data_lo = floor(log10(yl(1)));
            step = max(1, ceil((hi - data_lo) / 3));   % 4 ticks => 3 gaps
            lo = hi - 3*step;                          % grow DOWN from the top
            % The step is chosen so the fourth tick reaches past the data, but
            % round-off could still leave the floor above the lowest point;
            % widen by one more step rather than clip the curve.
            if lo > data_lo
                step = step + 1;
                lo = hi - 3*step;
            end
            ylim(ax, [10^lo, 10^hi * 1.6]);
            set(ax, 'YTick', 10.^(lo : step : hi));
        else
            % Phase is in hours on a linear axis. The step is the smallest
            % ROUND step (1, 2, 3, 5, 6, 10, 12 h) that covers the data in at
            % most three intervals, and the limits snap out to multiples of it,
            % so ticks read -20/-15/-10/-5 rather than -17/-12/-7/-2 (the old
            % rule took any whole-hour step from the data's own floor).
            nice = [1 2 3 5 6 10 15 20 24];
            for step = nice
                lo = floor(yl(1) / step) * step;
                hi = ceil(yl(2) / step) * step;
                if (hi - lo) / step <= 3, break; end
            end
            ylim(ax, [lo, hi]);
            set(ax, 'YTick', lo : step : hi);
        end
    end
end

% Panel F needs no override at 4x2. In the 2x4 layout its bottom tick landed
% almost exactly on the -9.3 h trough and had to be pushed to -10; the taller
% panels here already leave that clearance, and forcing -10:5:5 gave F a
% coarser tick spacing than B directly above it.

% Panels D and H: drop the floor by one tick step.
%
% Both are phase panels whose curves flatten onto a plateau very close to the
% axis minimum (D settles at about -18.6 h against a -20 floor; H at about
% -6.3 h against -7). The generic rule above sizes the axis to the data, which
% leaves the bottom tick label crowded against the one above it -- the interval
% between the last two ticks carries almost no curve, so the labels read as a
% collision rather than as a scale. Extending the limit by one full step adds
% an empty band beneath the plateau and separates them.
%
% The TICKS ARE UNCHANGED -- same four values, same spacing as the generic pass
% produced. Only the lower LIMIT moves, dropping a fraction of a step below the
% bottom tick so that tick floats clear of the axis line instead of sitting on
% it. Nothing is added, respaced, or relabelled; the bottom row simply gains a
% sliver of empty axis beneath its lowest tick.
%
% Only the bottom row needs this: every other row's x-axis is suppressed, so
% its lowest tick has no axis line to collide with.
for ax = [ax_all(n_row,1), ax_all(n_row,2)]     % bottom row: F and L
    ticks = get(ax, 'YTick');
    step  = ticks(2) - ticks(1);
    yl    = ylim(ax);
    ylim(ax, [ticks(1) - step*0.35, yl(2)]);
    set(ax, 'YTick', ticks);
end

% NO tick-label blanking in this layout. The 2x4 version needed it because four
% columns squeezed the rows together; at 4x2 the rows are far enough apart that
% no bottom label reaches the panel beneath it, and blanking them only threw
% away the bottom decade of each magnitude panel. The YLim nudge above is what
% handles the one real collision, and it keeps every label.

drawnow;
for k = 1:numel(ax_all)
    H.clear_circadian_gridline(ax_all(k));
end

%% Type standard, panel letters, save (shared helpers, since 2026-12-04)
% Letters still run DOWN each column (A-F left = T4, G-L right = T3), the
% reading order of the layout.
apply_figure_typography(fig, cfg);

% Line key on the top panel of each column (A and G): the columns use
% different hues, so each needs its own (since 2026-12-11). Drawn last because
% it needs the final ticks, type size and axes size.
drawnow;
for c = 1:n_col
    draw_thbp_key(ax_all(1,c), thbp_masks(:,1), hormone_colors(c,:), ...
        mask_styles, lw * mask_widths, 1e-2, cfg, C.labels);
end

letter_spec = cell(n_row * n_col, 2);
for r = 1:n_row
    for c = 1:n_col
        letter_spec((c-1)*n_row + r, :) = {panel_rows{r, 4 + c}, ax_all(r,c)};
    end
end
place_panel_letters(fig, letter_spec, cfg);
save_figure_composite(fig, fullfile(output_folder, figure_name), cfg);

if p.Results.CloseFigures
    close(fig);
end

fprintf('\n=== %s (6x2 double-column composite, %s tier) generated successfully ===\n', ...
    strrep(figure_name, '_', ' '), tier_label);
fprintf('Output folder: %s\n', output_folder);

end

%% ------------------------------------------------------------------------
function draw_thbp_key(ax, labels, colors, styles, widths, x_grid, cfg, text_color)
% Two-row line key threaded through the grid (since 2026-12-12): the vertical
% gridline at x_grid falls in the space between the two words of each label
% ('All | THBPs'), and the second-lowest horizontal gridline falls between the
% rows, so no grid line crosses a letter.
%
% Drawn by hand, not with legend(): 'All' and 'No' differ in width, so in a
% legend the two spaces barely overlap and a 1 pt line touches a letter in one
% row. Here the first word ends at the line and the second starts after it.
% Anchored in data units, so it stays on the grid if the layout moves.
gap_in    = 0.020;   % gridline centre to the word on either side
word_in   = 0.145;   % room for the wider first word ('No') at 8 pt
sample_in = 0.137;   % line sample, the 10 pt the legend used
pad_in    = 0.030;   % sample to text
row_in    = 0.130;   % row pitch

old_units = ax.Units;
ax.Units  = 'inches';  box_in = ax.Position;  ax.Units = old_units;
x_dec  = diff(log10(xlim(ax))) / box_in(3);     % decades per inch
y_dec  = diff(log10(ylim(ax))) / box_in(4);
ticks  = get(ax, 'YTick');
x_at   = @(in) x_grid * 10^(in * x_dec);        % inches right of the gridline

type = {'FontName', cfg.visualization.font.family, ...
        'FontSize', cfg.visualization.font.tick_size, 'Color', text_color, ...
        'Margin', 0.1, 'VerticalAlignment', 'middle', 'Tag', 'thbp_key'};
x_end = -(gap_in + word_in + pad_in);
for k = 1:2
    y     = ticks(2) * 10^((1.5 - k) * row_in * y_dec);
    words = strsplit(labels{k}, ' ');
    line(ax, [x_at(x_end - sample_in), x_at(x_end)], [y y], ...
        'Color', colors{k}, 'LineStyle', styles{k}, 'LineWidth', widths(k), ...
        'Tag', 'thbp_key');
    text(ax, x_at(-gap_in), y, words{1}, type{:}, 'HorizontalAlignment', 'right');
    text(ax, x_at(gap_in),  y, words{2}, type{:}, 'HorizontalAlignment', 'left');
end
end

function yl = plotted_y_range(ax)
% PLOTTED_Y_RANGE [min max] of the y data of every line in AX, ignoring
% NaN/Inf, and non-positive values on a log axis. Reference lines (a vertical
% marker at the circadian frequency) span the axis and carry two points; they
% are skipped so the range is the curves' alone.
lo = inf; hi = -inf;
for h = findobj(ax, 'Type', 'line')'
    y = h.YData;
    if numel(y) <= 2, continue; end
    y = y(isfinite(y));
    if strcmp(ax.YScale, 'log'), y = y(y > 0); end
    if isempty(y), continue; end
    lo = min(lo, min(y)); hi = max(hi, max(y));
end
yl = [lo hi];
end
