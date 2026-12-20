function fig = analyze_thbp_complement_pairs(results, varargin)
% ANALYZE_THBP_COMPLEMENT_PAIRS Is any single THBP responsible for the
% circadian buffering? Answer: no. Analysis utility, not a paper figure.
%
% STATUS: preserved analysis, deliberately NOT in the paper. The result is
% clean and worth keeping reproducible, but it is a negative result about
% redundancy that costs 48 panels to display and is stated adequately in one
% sentence of prose. Run it to re-derive or re-check the numbers below; do not
% add it to the figure pipeline.
%
% THE QUESTION. Figure 10 shows that removing the whole binding-protein pool
% unmasks the circadian rhythm in plasma (fT4 3.16% -> 67.70% at 1/day) while
% TBG alone barely matters. That raises the obvious follow-up: is some OTHER
% single protein the one that matters? This sweeps all three.
%
% THE DESIGN. Four pairs, each a composition beside its EXACT complement:
%
%   Pair 1  All THBPs  vs  No THBPs      (whole pool vs none of it)
%   Pair 2  TBG only   vs  TTR + ALB
%   Pair 3  TTR only   vs  TBG + ALB
%   Pair 4  ALB only   vs  TBG + TTR
%
% Pairing against the complement is what makes each row a controlled ablation:
% the two curves always account for the whole pool between them, so a gap is
% attributable to the protein(s) moved across rather than to a change in total
% binding capacity. Pairs 2-4 each isolate one protein against the other two
% acting together, which is precisely the substitution question.
%
% THE ANSWER (magnitude ratio within each pair at the circadian band, 1/day,
% BALANCED tier; run the other two tiers to confirm it is not tier-specific --
% see the metrics CSV each run writes):
%
%                     plasma fT4   RB tissue T4   liver T4
%   All vs None          21.42x        2.11x        1.44x
%   TBG vs TTR+ALB        1.13x        1.11x        1.18x
%   TTR vs TBG+ALB        1.28x        1.20x        1.19x
%   ALB vs TBG+TTR        1.38x        1.26x        1.29x
%
% No individual protein accounts for the buffering. Every
% one-vs-remaining-two pair sits within 1.0-1.4x on every channel and every
% site, against 21.4x for the whole pool. TTR-only and TBG+ALB give identical
% RB tissue T3 to three decimals (3.324% both). The buffering is a property of
% TOTAL binding capacity, and the pool is fully redundant with respect to
% circadian filtering -- which is why rows 3-8 of the sheet are visually
% near-superimposed. That superposition is the result, not a plotting fault.
%
% AND IT IS NOT TIER-SPECIFIC. Running all three conversion tiers gives the
% same answer to two decimals in plasma:
%
%   plasma fT4 ratio     balanced   intra    extra
%   All vs None            21.42x   21.48x   21.27x
%   TBG vs TTR+ALB          1.13x    1.13x    1.13x
%   TTR vs TBG+ALB          1.28x    1.28x    1.27x
%   ALB vs TBG+TTR          1.38x    1.38x    1.37x
%
% Tissue varies slightly more (RB tissue T4 for All-vs-None spans 2.11-2.60x)
% but the ordering and the conclusion are unchanged. The redundancy is a
% property of the binding chemistry, not of where conversion happens -- which
% is what one would expect, since the THBP masks act on plasma binding and the
% tiers act on conversion, and the sweep shows those two do not interact.
%
% LAYOUT. 6 columns x 8 rows, ~9.3 x 9.2 in -- off-page by design, for screen
% inspection.
%   Columns: {plasma, RB tissue, liver} x {magnitude, phase}
%   Rows:    4 pairs x {T4, T3}
% This is the only place in the frequency-response set where liver appears.
%
% RELATION TO sweep_thbp_combinations_s3. That utility sweeps the same eight
% on/off combinations but writes one panel per combination x tier x
% compartment to separate files. This one pairs each combination with its
% complement on a single sheet so the substitution comparison is within-panel.
% Use that one to inspect a single composition in depth; use this one to ask
% whether any protein is individually necessary.
%
% PHASE CONVENTION: phase relative to TSH, including the imposed input phase
% alpha -- the same convention generate_figure_10 uses. Every panel in ONE sheet
% draws from a single Monte Carlo sample, so all 48 share one alpha and every
% curve is comparable to every other within the sheet. Across tiers the samples
% differ and so does alpha, so compare magnitudes between sheets, not raw
% phases -- the same caveat Figure S5 states.
%
% Syntax:
%   analyze_thbp_complement_pairs('data/paper/figure_6_simulation.mat')
%   analyze_thbp_complement_pairs(dataset, 'Tier', 'intra')
%   fig = analyze_thbp_complement_pairs(results)
%
% Run setup_paths from the repo root first, as with every script here.
% Runtime is 8 Bode sweeps at 600 points; no Monte Carlo is re-run.
%
% Inputs:
%   results - Monte Carlo results structure OR filename of .mat file
%
% Optional Name-Value Pairs:
%   'OutputFolder' - Output folder (default: 'outputs'); subfolder
%                    'thbp_complement_pairs/' is created within it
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
% Saved files (OutputFolder/thbp_complement_pairs/), <tier> in
% {balanced, intra, extra}:
%   - THBP_complement_pairs_<tier>.fig / .png
%   - thbp_complement_pairs_<tier>_metrics.csv  circadian magnitude/phase,
%                                        corner and tau for all 8
%                                        compositions x 6 channels
%
% See also: sweep_thbp_combinations_s3, generate_figure_10, compute_bode_s3_v3,
%           bode_panel_helpers

%% Parse inputs
p = inputParser;
addRequired(p, 'results');
addParameter(p, 'OutputFolder', 'outputs', @ischar);
addParameter(p, 'CloseFigures', false, @islogical);
addParameter(p, 'Tier', 'balanced', ...
    @(x) ismember(lower(x), {'balanced', 'intra', 'extra'}));
parse(p, results, varargin{:});

tier_key = lower(p.Results.Tier);

output_folder = fullfile(resolve_output_folder(p.Results.OutputFolder), 'exploratory', 'thbp_complement_pairs');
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

%% THBP pairs -- each composition beside its exact complement
% {label A, mask A, label B, mask B}
pairs = { ...
    'All THBPs', [1 1 1], 'No THBPs',  [0 0 0]; ...
    'TBG only',  [1 0 0], 'TTR + ALB', [0 1 1]; ...
    'TTR only',  [0 1 0], 'TBG + ALB', [1 0 1]; ...
    'ALB only',  [0 0 1], 'TBG + TTR', [1 1 0] };
n_pair = size(pairs, 1);

cfg = config_pbk_analysis();
H   = bode_panel_helpers();
[x_limits, x_ticks] = H.freq_axis();
freq_range = [log10(x_limits(1)), log10(x_limits(2))];

% Compute each distinct composition once. Both members of every pair are
% needed, so this is 8 Bode runs.
mask_labels = [pairs(:,1); pairs(:,3)];
mask_vals   = [pairs(:,2); pairs(:,4)];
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
    sprintf('thbp_complement_pairs_%s_metrics.csv', tier_key));
writetable(struct2table(metrics), csv_path);
fprintf('Saved: %s\n', csv_path);

%% Figure
% Sized to keep each panel near the same physical size as a Figure 10 panel
% rather than to fit a page -- 48 panels cannot be page-sized and legible at
% once, and this sheet is for screen inspection. Fonts still come from config,
% so panels stay comparable to the paper figures at 1:1.
n_col = 6;
n_row = 2 * n_pair;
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

% Two curves per panel: solid dark for the composition, dashed red for its
% complement. Colour carries "which side of the pair", so the same two colours
% repeat down every pair block and a reader learns the code once.
col_A = [0.05 0.20 0.45];
col_B = [0.80 0.25 0.15];

% Site spec: {plasma ch T4, RB ch T4, liver ch T4; ...same for T3}
sites = { 'fT4B', 'T4RBT', 'T4LT'; ...
          'fT3B', 'T3RBT', 'T3LT' };

% Panel IDs are column-letter + row-number (A1..F8) rather than A..Z: 48 panels
% overrun the alphabet, and a row/column ID is easier to point at in
% discussion than the 34th letter would be.
letters = cell(n_row, n_col);
for rr = 1:n_row
    for cc = 1:n_col
        letters{rr,cc} = sprintf('%c%d', char(double('A') + cc - 1), rr);
    end
end

ax_all = gobjects(n_row, n_col);

for pi = 1:n_pair
    labA = pairs{pi,1};  labB = pairs{pi,3};
    iA = find(strcmp(mask_labels, labA), 1);
    iB = find(strcmp(mask_labels, labB), 1);
    bdA = bode_by_mask{iA};
    bdB = bode_by_mask{iB};

    for sp = 1:2   % 1 = T4, 2 = T3
        r = (pi-1)*2 + sp;

        for si = 1:3   % 1 = plasma, 2 = RB tissue, 3 = liver
            ch  = sites{sp, si};
            lab = H.species_label(ch);

            %% Magnitude
            cM = (si-1)*2 + 1;
            axM = nexttile(tl, (r-1)*n_col + cM);
            ax_all(r, cM) = axM;
            hold(axM, 'on');
            hA = loglog(axM, bdA.freq, abs(bdA.pct.(ch)), '-', ...
                'Color', col_A, 'LineWidth', lw);
            hB = loglog(axM, bdB.freq, abs(bdB.pct.(ch)), '--', ...
                'Color', col_B, 'LineWidth', lw);
            H.circadian_line(axM, cfg);
            hold(axM, 'off');
            set(axM, 'XScale', 'log', 'YScale', 'log');
            ylabel(axM, [lab ' mag (%)'], 'FontName', v.font.family, ...
                'FontSize', v.font.label_size, 'Color', C.labels);
            % One legend per pair block, on its first panel -- the pair
            % membership changes every two rows and is the thing a reader
            % needs to re-check at each block.
            if sp == 1 && si == 1
                lg = legend(axM, [hA hB], {labA, labB}, 'Location', 'southwest', ...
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
            semilogx(axP, bdA.freq, bdA.phase.(ch) / 15, '-', ...
                'Color', col_A, 'LineWidth', lw);
            semilogx(axP, bdB.freq, bdB.phase.(ch) / 15, '--', ...
                'Color', col_B, 'LineWidth', lw);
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

% Stamp the tier on the sheet. Three near-identical 48-panel sheets are
% impossible to tell apart once printed or pasted without it.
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
    sprintf('THBP_complement_pairs_%s', tier_key)), cfg);

if p.Results.CloseFigures
    close(fig);
end

fprintf('\n=== THBP complement-pair analysis: %s (%dx%d sheet) ===\n', ...
    tier_name, n_row, n_col);
fprintf('Output folder: %s\n', output_folder);

end
