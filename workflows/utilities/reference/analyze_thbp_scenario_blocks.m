function fig = analyze_thbp_scenario_blocks(results, varargin)
% ANALYZE_THBP_SCENARIO_BLOCKS Do the singly- and doubly-populated THBP
% compositions behave alike? Analysis utility, not a paper figure.
%
% STATUS: preserved analysis, deliberately NOT in the paper, for the same
% reason as its sibling -- this is a negative result about redundancy that
% costs 36 panels to display and is stated adequately in prose. Run it to
% re-derive or re-check the numbers; do not add it to the figure pipeline.
%
% RELATION TO analyze_thbp_complement_pairs. Same eight compositions, same
% samples, same Bode machinery, regrouped. That utility pairs each composition
% with its EXACT complement (TBG only vs TTR+ALB) so each row is a controlled
% ablation and the question is "is this one protein necessary?". This one
% groups by HOW MANY proteins are present, so the question becomes "does it
% matter WHICH one, or only how many?" -- the singles are compared against each
% other rather than against their complements, and likewise the duals.
%
% THE DESIGN. Three blocks of two rows (T4, then T3):
%
%   Rows 1-2  Bounds       All THBPs, No THBPs
%   Rows 3-4  Singles      TBG only, TTR only, ALB only     (+ both bounds)
%   Rows 5-6  Duals        TBG+TTR, TBG+ALB, TTR+ALB        (+ both bounds)
%
% The bounds repeat in every block as a fixed reference frame. Rows 1-2 show
% the full dynamic range available -- All THBPs against total loss is the
% 21.4x gap Figure 10 reports -- and rows 3-6 then place each intermediate
% composition inside that frame. Reading a column top to bottom therefore
% answers "how far along the way from full buffering to none does this
% composition sit?", which the pairwise layout cannot show because there the
% two bounds appear only in the first pair.
%
% WHAT TO EXPECT. The three singles are near-superimposed on one another, as
% are the three duals, and both bundles sit far closer to All THBPs than to No
% THBPs. That superposition is the result, not a plotting fault: circadian
% buffering tracks TOTAL binding capacity, and which particular proteins supply
% it is very nearly irrelevant. Run it and read the metrics CSV for the
% numbers; the sibling utility's header carries the pairwise ratios.
%
% LAYOUT. 6 columns x 6 rows, ~9.3 x 8.1 in -- off-page by design, for screen
% inspection.
%   Columns: {plasma, RB tissue, liver} x {magnitude, phase}
%   Rows:    3 blocks x {T4, T3}
% Liver appears here and in analyze_thbp_complement_pairs only.
%
% LINE VOCABULARY. Every scenario trace is SOLID -- including both bounds in
% rows 1-2, where the two curves are far enough apart that colour alone
% separates them and a dashed curve would only imply a hierarchy that does not
% exist. In rows 3-6 the same two bounds are redrawn thin and DASHED, keeping
% their row 1-2 colours, so they read as an envelope the three solid scenarios
% sit inside rather than as two more members of the comparison. Linestyle alone
% carries that demotion: holding the bound colours fixed down the sheet is what
% lets a reader carry the reference frame from the top block into the lower two
% without re-reading a legend.
%
% PHASE CONVENTION: phase relative to TSH, including the imposed input phase
% alpha -- the same convention generate_figure_10 uses. Every panel in ONE sheet
% draws from a single Monte Carlo sample, so all 36 share one alpha and every
% curve is comparable to every other within the sheet. Across tiers the samples
% differ and so does alpha, so compare magnitudes between sheets, not raw
% phases -- the same caveat Figure S5 states.
%
% Syntax:
%   analyze_thbp_scenario_blocks('data/paper/figure_6_simulation.mat')
%   analyze_thbp_scenario_blocks(dataset, 'Tier', 'intra')
%   fig = analyze_thbp_scenario_blocks(results)
%
% Run setup_paths from the repo root first, as with every script here.
% Runtime is 8 Bode sweeps at 600 points; no Monte Carlo is re-run.
%
% Inputs:
%   results - Monte Carlo results structure OR filename of .mat file
%
% Optional Name-Value Pairs:
%   'OutputFolder' - Output folder (default: 'outputs'); subfolder
%                    'thbp_scenario_blocks/' is created within it
%   'CloseFigures' - Close the figure after saving (default: false)
%   'Tier'         - Which representative conversion scenario to analyse:
%                    'balanced' (default), 'intra' (high intrathyroidal), or
%                    'extra' (high extrathyroidal). Samples are the same ones
%                    Figures 8 and S5 use. Outputs are tier-tagged, so the
%                    three runs sit side by side rather than overwriting.
%
% Outputs:
%   fig - Figure handle
%
% Saved files (OutputFolder/thbp_scenario_blocks/), <tier> in
% {balanced, intra, extra}:
%   - THBP_scenario_blocks_<tier>.fig / .png
%   - thbp_scenario_blocks_<tier>_metrics.csv  circadian magnitude/phase,
%                                        corner and tau for all 8
%                                        compositions x 6 channels
%
% See also: analyze_thbp_complement_pairs, sweep_thbp_combinations_s3,
%           generate_figure_10, compute_bode_s3_v3, bode_panel_helpers

%% Parse inputs
p = inputParser;
addRequired(p, 'results');
addParameter(p, 'OutputFolder', 'outputs', @ischar);
addParameter(p, 'CloseFigures', false, @islogical);
addParameter(p, 'Tier', 'balanced', ...
    @(x) ismember(lower(x), {'balanced', 'intra', 'extra'}));
parse(p, results, varargin{:});

tier_key = lower(p.Results.Tier);

output_folder = fullfile(resolve_output_folder(p.Results.OutputFolder), 'exploratory', 'thbp_scenario_blocks');
if ~exist(fileparts(output_folder), 'dir'), mkdir(fileparts(output_folder)); end
if ~exist(output_folder, 'dir'), mkdir(output_folder); end

%% Load results if a filename was provided
results_raw = results;
if ischar(results) || isstring(results)
    fprintf('Loading results from: %s\n', results);
    results_raw = load_monte_carlo_results(results);
    results     = load_monte_carlo_results(results, 'ApplyPhaseMod', true);
end

% Same three representative samples Figures 8 and S5 use, so all three
% describe the same scenarios.
[mc_intra, mc_balanced, mc_extra] = select_tier_samples(results);
switch tier_key
    case 'intra',    mc_sample = mc_intra;    tier_name = 'High intrathyroidal';
    case 'extra',    mc_sample = mc_extra;    tier_name = 'High extrathyroidal';
    otherwise,       mc_sample = mc_balanced; tier_name = 'Balanced';
end
fprintf('Tier: %s (MC %d)\n\n', tier_name, mc_sample);

%% THBP compositions
% The two bounds are named separately because they are drawn in every block.
bound_labels = {'All THBPs', 'No THBPs'};
bound_masks  = {[1 1 1],     [0 0 0]};

% Blocks 2 and 3: grouped by how many proteins are present, not by complement.
blocks = { ...
    'Bounds',  {},                                       {}; ...
    'Singles', {'TBG only', 'TTR only', 'ALB only'},     {[1 0 0], [0 1 0], [0 0 1]}; ...
    'Duals',   {'TBG + TTR', 'TBG + ALB', 'TTR + ALB'},  {[1 1 0], [1 0 1], [0 1 1]} };
n_block = size(blocks, 1);

cfg = config_pbk_analysis();
H   = bode_panel_helpers();
[x_limits, x_ticks] = H.freq_axis();
freq_range = [log10(x_limits(1)), log10(x_limits(2))];

% Compute each distinct composition once -- the two bounds plus the six
% intermediates, so 8 Bode runs, the same set the pairwise utility computes.
mask_labels = [bound_labels(:); blocks{2,2}(:); blocks{3,2}(:)];
mask_vals   = [bound_masks(:);  blocks{2,3}(:); blocks{3,3}(:)];
n_mask      = numel(mask_labels);
bode_by_mask = cell(n_mask, 1);
for k = 1:n_mask
    m = mask_vals{k};
    fprintf('Computing Bode: %-12s [TBG=%d TTR=%d ALB=%d]\n', ...
        mask_labels{k}, m(1), m(2), m(3));
    bode_by_mask{k} = compute_bode_s3_v3(results_raw, mc_sample, freq_range, m);
end
fprintf('\n');

%% Metrics
channels = {'fT4B','fT3B','T4RBT','T3RBT','T4LT','T3LT'};
metrics  = compute_bode_metrics(bode_by_mask, mask_labels, channels);
report_bode_metrics(metrics);
% Output names are tier-tagged so the three runs sit side by side rather than
% overwriting one another.
csv_path = fullfile(output_folder, ...
    sprintf('thbp_scenario_blocks_%s_metrics.csv', tier_key));
writetable(struct2table(metrics), csv_path);
fprintf('Saved: %s\n', csv_path);

%% Figure
% Sized to keep each panel near the same physical size as a Figure 10 panel
% rather than to fit a page -- this sheet is for screen inspection. Fonts still
% come from config, so panels stay comparable to the paper figures at 1:1.
n_col = 6;
n_row = 2 * n_block;
panel_w_in = 1.55;
% 1.35 rather than 1.15: at 1.15 the rows sit close enough that each panel
% letter, drawn just above its axes, lands on the x tick labels of the panel
% in the row above. The letters are positioned from the axes box, so the fix
% is row height, not letter placement.
panel_h_in = 1.35;
fig_width_in  = panel_w_in * n_col;
fig_height_in = panel_h_in * n_row;

fig = figure('Color', 'w');
set(fig, 'Units', 'inches', 'Position', [0.5 0.5 fig_width_in fig_height_in]);
set(fig, 'PaperUnits', 'inches', ...
    'PaperPosition', [0 0 fig_width_in fig_height_in], ...
    'PaperSize', [fig_width_in fig_height_in]);

tl = tiledlayout(fig, n_row, n_col, 'TileSpacing', 'compact', 'Padding', 'compact');
tl.Position = [0.055, 0.045, 0.925, 0.925];

C  = H.colors();
v  = cfg.visualization;
lw = v.line_width;
fs_leg = max(v.font.tick_size - 1, 5);

% Bounds: one colour each, held fixed across all three blocks so a reader
% learns the two reference curves once. Dark blue = full complement, red =
% total loss, matching the ends of the shared THBP ramp in bode_panel_helpers.
col_all  = C.thbp(1,:);
col_none = C.thbp(4,:);
bound_cols = {col_all, col_none};

% Intermediates: three hues distinct from both bounds, reused by position in
% blocks 2 and 3 (first-listed composition always gets the first colour), so
% the singles row and the duals row below it are read the same way.
% Deliberately no blue: the dashed All-THBPs bound is dark blue in every one of
% these panels, and a mid-blue scenario drawn over it reads as the same curve.
scen_cols = [0.85 0.55 0.10;    % amber
             0.20 0.55 0.35;    % green
             0.55 0.35 0.65];   % purple

% In blocks 2-3 the bounds are demoted by LINESTYLE alone -- thin and dashed,
% but keeping the colours they carry in rows 1-2. Recolouring them grey would
% break the one thing that makes the sheet readable top to bottom: All THBPs is
% dark blue and No THBPs is red in every block, so a reader who has learned the
% bounds from rows 1-2 recognises them without consulting a second legend.
% Dashing is enough to mark them as envelope rather than comparison.
env_lw = max(lw * 0.75, 0.5);

% Site spec: {plasma ch T4, RB ch T4, liver ch T4; ...same for T3}
sites = { 'fT4B', 'T4RBT', 'T4LT'; ...
          'fT3B', 'T3RBT', 'T3LT' };

% Panel IDs are column-letter + row-number (A1..F6) rather than A..Z: 36 panels
% overrun the alphabet, and a row/column ID is easier to point at in
% discussion than the 30th letter would be.
letters = cell(n_row, n_col);
for rr = 1:n_row
    for cc = 1:n_col
        letters{rr,cc} = sprintf('%c%d', char(double('A') + cc - 1), rr);
    end
end

ax_all = gobjects(n_row, n_col);

for bi = 1:n_block
    scen_labels = blocks{bi,2};
    n_scen      = numel(scen_labels);
    is_bounds   = (bi == 1);

    % Resolve the Bode runs this block draws. Block 1 plots the two bounds as
    % the comparison itself; blocks 2-3 plot their scenarios over the bounds.
    scen_idx = cellfun(@(L) find(strcmp(mask_labels, L), 1), scen_labels);
    bound_idx = cellfun(@(L) find(strcmp(mask_labels, L), 1), bound_labels);

    for sp = 1:2   % 1 = T4, 2 = T3
        r = (bi-1)*2 + sp;

        for si = 1:3   % 1 = plasma, 2 = RB tissue, 3 = liver
            ch  = sites{sp, si};
            lab = H.species_label(ch);

            %% Magnitude
            cM = (si-1)*2 + 1;
            axM = nexttile(tl, (r-1)*n_col + cM);
            ax_all(r, cM) = axM;
            hold(axM, 'on');

            h_leg = gobjects(0);  lab_leg = {};
            if is_bounds
                % Both bounds solid: they are the comparison here, and at a
                % 21x separation colour alone distinguishes them.
                for k = 1:2
                    bd = bode_by_mask{bound_idx(k)};
                    h = loglog(axM, bd.freq, abs(bd.pct.(ch)), '-', ...
                        'Color', bound_cols{k}, 'LineWidth', lw);
                    h_leg(end+1) = h; %#ok<AGROW>
                    lab_leg{end+1} = bound_labels{k}; %#ok<AGROW>
                end
            else
                % Envelope first so the solid scenarios draw on top of it.
                for k = 1:2
                    bd = bode_by_mask{bound_idx(k)};
                    h = loglog(axM, bd.freq, abs(bd.pct.(ch)), '--', ...
                        'Color', bound_cols{k}, 'LineWidth', env_lw);
                    h_leg(end+1) = h; %#ok<AGROW>
                    lab_leg{end+1} = bound_labels{k}; %#ok<AGROW>
                end
                for k = 1:n_scen
                    bd = bode_by_mask{scen_idx(k)};
                    h = loglog(axM, bd.freq, abs(bd.pct.(ch)), '-', ...
                        'Color', scen_cols(k,:), 'LineWidth', lw);
                    h_leg(end+1) = h; %#ok<AGROW>
                    lab_leg{end+1} = scen_labels{k}; %#ok<AGROW>
                end
            end

            H.circadian_line(axM, cfg);
            hold(axM, 'off');
            set(axM, 'XScale', 'log', 'YScale', 'log');
            ylabel(axM, [lab ' mag (%)'], 'FontName', v.font.family, ...
                'FontSize', v.font.label_size, 'Color', C.labels);
            % One legend per block, on its first panel -- block membership
            % changes every two rows and is what a reader re-checks there.
            if sp == 1 && si == 1
                lg = legend(axM, h_leg, lab_leg, 'Location', 'southwest', ...
                    'FontName', v.font.family, 'FontSize', fs_leg, 'Box', 'off');
                lg.ItemTokenSize = [10 6];
                set(lg, 'TextColor', C.labels, 'Color', 'none', 'EdgeColor', 'none');
            end
            H.style_axes(axM, cfg, x_limits, x_ticks);

            %% Phase
            cP = (si-1)*2 + 2;
            axP = nexttile(tl, (r-1)*n_col + cP);
            ax_all(r, cP) = axP;
            hold(axP, 'on');

            if is_bounds
                for k = 1:2
                    bd = bode_by_mask{bound_idx(k)};
                    semilogx(axP, bd.freq, bd.phase.(ch) / 15, '-', ...
                        'Color', bound_cols{k}, 'LineWidth', lw);
                end
            else
                for k = 1:2
                    bd = bode_by_mask{bound_idx(k)};
                    semilogx(axP, bd.freq, bd.phase.(ch) / 15, '--', ...
                        'Color', bound_cols{k}, 'LineWidth', env_lw);
                end
                for k = 1:n_scen
                    bd = bode_by_mask{scen_idx(k)};
                    semilogx(axP, bd.freq, bd.phase.(ch) / 15, '-', ...
                        'Color', scen_cols(k,:), 'LineWidth', lw);
                end
            end

            H.circadian_line(axP, cfg);
            hold(axP, 'off');
            set(axP, 'XScale', 'log');
            ylabel(axP, [lab ' phase (h)'], 'FontName', v.font.family, ...
                'FontSize', v.font.label_size, 'Color', C.labels);
            H.style_axes(axP, cfg, x_limits, x_ticks);
        end
    end
end

xlabel(tl, 'Frequency (1/day)', 'FontName', v.font.family, ...
    'FontSize', v.font.label_size, 'Color', C.labels);

% Stamp the tier on the sheet. Three near-identical sheets are impossible to
% tell apart once printed or pasted without it.
title(tl, sprintf('%s conversion (MC %d)', tier_name, mc_sample), ...
    'FontName', v.font.family, 'FontSize', v.font.title_size, ...
    'FontWeight', 'bold', 'Color', C.labels);

%% Panel letters
drawnow;
for rr = 1:n_row
    for cc = 1:n_col
        H.panel_letter(fig, ax_all(rr,cc), letters{rr,cc}, cfg);
    end
end

%% Save
save_bode_figure(fig, fullfile(output_folder, ...
    sprintf('THBP_scenario_blocks_%s', tier_key)), cfg);

if p.Results.CloseFigures
    close(fig);
end

fprintf('\n=== THBP scenario-block analysis: %s (%dx%d sheet) ===\n', ...
    tier_name, n_row, n_col);
fprintf('Output folder: %s\n', output_folder);

end
