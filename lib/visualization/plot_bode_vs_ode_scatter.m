function [fig_a, fig_b, fig_c, fig_d, fig_e, fig_f, fig_g, fig_h, fig_i] = plot_bode_vs_ode_scatter(results, varargin)
% PLOT_BODE_VS_ODE_SCATTER Scatter plots comparing Bode predictions vs ODE amplitudes
%
% Runs ODE time-domain simulations for all valid MC samples and plots Bode
% amplitude predictions against ODE-simulated amplitudes for fT4B, fT3B,
% PAR (fT3B/fT4B ratio), and tissue compartments T4RBT, T3RBT, T4LT, T3LT.
%
% By default each panel is drawn into its own standalone figure (legacy 24 pt
% styling). Pass a 9-element 'ParentAxes' vector to render the panels into
% supplied tiles instead (composite mode); in that mode the global config fonts
% (8 pt) are used and no new figures are created. This is how the canonical
% composite generate_figure_s3 assembles the 3x3 supplementary figure.
%
% Syntax:
%   [fig_a,...,fig_i] = plot_bode_vs_ode_scatter(results)
%   plot_bode_vs_ode_scatter(results, 'ParentAxes', ax_vec)  % ax_vec: 1x9 axes
%
% Inputs:
%   results - Monte Carlo results struct from run_bode_monte_carlo
%
% Optional Name-Value Pairs:
%   'FigurePosition' - [x y w h] for standalone figures (default [100 100 800 600])
%   'ParentAxes'     - 1x9 array of target axes (a..i). When provided, panels are
%                      drawn into these tiles with config fonts and NO figures are
%                      created (all returned handles are the parent figure).
%
% Outputs (standalone: individual figures; composite: the shared parent figure):
%   fig_a  - S2a: fT4B phase
%   fig_b  - S2b: fT3B phase
%   fig_c  - S2c: Blood PAR (fT3B/fT4B, log scale)
%   fig_d  - S2d: T4RBT phase
%   fig_e  - S2e: T3RBT phase
%   fig_f  - S2f: RB tissue PAR (T3RBT/T4RBT, log scale)
%   fig_g  - S2g: T4LT phase
%   fig_h  - S2h: T3LT phase
%   fig_i  - S2i: Liver PAR (T3LT/T4LT, log scale)
%
% See also: run_time_domain_simulation_no_offset, compute_amp_phase,
%           generate_figure_s3

%% Parse inputs
p = inputParser;
addRequired(p, 'results', @isstruct);
addParameter(p, 'FigurePosition', [100 100 800 600], @(x) isnumeric(x) && length(x) == 4);
addParameter(p, 'ParentAxes', [], @(x) isempty(x) || (isa(x, 'matlab.graphics.axis.Axes') && numel(x) == 9));
parse(p, results, varargin{:});

parent_axes    = p.Results.ParentAxes;
composite_mode = ~isempty(parent_axes);

%% Style constants (composite mode inherits the global 8 pt config)
if composite_mode
    global_cfg      = config_pbk_analysis();
    font_family     = global_cfg.visualization.font.family;
    font_size_label = global_cfg.visualization.font.label_size;
    font_size_tick  = global_cfg.visualization.font.tick_size;
    marker_size     = global_cfg.visualization.markers.size_default;
    line_width      = global_cfg.visualization.line_width;
else
    font_family     = 'Helvetica';
    font_size_label = 24;
    font_size_tick  = 24;
    marker_size     = 36;
    line_width      = 2;
end
color_fT4B      = [0.00 0.27 0.60];  % Royal Blue (Fig 4 T4)
color_fT3B      = [0.85 0.33 0.10];  % Vermilion (Fig 4 T3)
color_PAR_hi    = [0.10 0.60 0.45];  % Teal (PAR > 1)
color_PAR_lo    = [0.50 0.20 0.60];  % Purple (PAR <= 1)
color_labels    = [0.15 0.15 0.15];

%% Bundle style into a struct for the per-panel renderer
style = struct('font_family', font_family, 'font_size_label', font_size_label, ...
    'font_size_tick', font_size_tick, 'marker_size', marker_size, ...
    'line_width', line_width, 'color_fT4B', color_fT4B, 'color_fT3B', color_fT3B, ...
    'color_PAR_hi', color_PAR_hi, 'color_PAR_lo', color_PAR_lo, 'color_labels', color_labels);

%% Filter to valid physiological samples
bounds = config_filtering_bounds();
fT3B_phase = results.outputs.phase_change.fT3B;
PAR_bode = results.derived.fT3_to_fT4_ratio;

valid_mask = (fT3B_phase >= bounds.fT3B_phase_min & fT3B_phase <= bounds.fT3B_phase_max) & ...
             (PAR_bode >= bounds.ratio_min & PAR_bode <= bounds.ratio_max);
valid_idx = find(valid_mask);
n_valid = numel(valid_idx);

fprintf('Figure S3: Filtered %d / %d valid samples (%.1f%%)\n', ...
    n_valid, numel(valid_mask), 100 * n_valid / numel(valid_mask));

%% Load or compute ODE results (cache)
% The deposited cache in data/paper/ is only ever read. A run it does not
% match is solved here and cached in data/current/ instead, so a new
% simulation can never overwrite the deposited file.
n_samples = numel(valid_mask);  % total MC samples, part of the cache key
[c, cache_source] = load_ode_cache(valid_idx, n_samples);
cache_hit = ~isempty(c);
if cache_hit
    ode_fT4B         = c.ode_fT4B;
    ode_fT3B         = c.ode_fT3B;
    ode_PAR          = c.ode_PAR;
    ode_phase_fT4B   = c.ode_phase_fT4B;
    ode_phase_fT3B   = c.ode_phase_fT3B;
    ode_PAR_RBT      = c.ode_PAR_RBT;
    ode_PAR_LT       = c.ode_PAR_LT;
    ode_phase_T4RBT  = c.ode_phase_T4RBT;
    ode_phase_T3RBT  = c.ode_phase_T3RBT;
    ode_phase_T4LT   = c.ode_phase_T4LT;
    ode_phase_T3LT   = c.ode_phase_T3LT;
    fprintf('Figure S3: Loaded ODE results from cache (%s)\n', cache_source);
else
    fprintf('Figure S3: No ODE cache for this run; solving the ODE for each valid sample.\n');
end

%% Extract Bode values for valid samples (transpose to column vectors)
bode_fT4B        = results.outputs.percentage_change.fT4B(valid_idx)';
bode_fT3B        = results.outputs.percentage_change.fT3B(valid_idx)';
bode_PAR         = results.derived.fT3_to_fT4_ratio(valid_idx)';
bode_phase_fT4B  = results.outputs.phase_change.fT4B(valid_idx)';
bode_phase_fT3B  = results.outputs.phase_change.fT3B(valid_idx)';
bode_PAR_RBT     = results.derived.T3_to_T4_RB_ratio(valid_idx)';
bode_PAR_LT      = results.derived.T3_to_T4_liver_ratio(valid_idx)';
bode_phase_T4RBT = results.outputs.phase_change.T4RBT(valid_idx)';
bode_phase_T3RBT = results.outputs.phase_change.T3RBT(valid_idx)';
bode_phase_T4LT  = results.outputs.phase_change.T4LT(valid_idx)';
bode_phase_T3LT  = results.outputs.phase_change.T3LT(valid_idx)';

%% Run ODE simulations for all valid samples
if ~cache_hit
    ode_fT4B        = NaN(n_valid, 1);
    ode_fT3B        = NaN(n_valid, 1);
    ode_PAR         = NaN(n_valid, 1);
    ode_phase_fT4B  = NaN(n_valid, 1);
    ode_phase_fT3B  = NaN(n_valid, 1);
    ode_PAR_RBT     = NaN(n_valid, 1);
    ode_PAR_LT      = NaN(n_valid, 1);
    ode_phase_T4RBT = NaN(n_valid, 1);
    ode_phase_T3RBT = NaN(n_valid, 1);
    ode_phase_T4LT  = NaN(n_valid, 1);
    ode_phase_T3LT  = NaN(n_valid, 1);

    n_run = n_valid;
    fprintf('ODE loop will run for exactly %d valid samples (= n_valid).\n', n_run);
    fprintf('Running ODE simulations for %d valid samples...\n', n_run);
    t_scatter_start = tic;
    for k = 1:n_run
        sample_idx = valid_idx(k);
        if mod(k, 10) == 0 || k == n_run
            elapsed = toc(t_scatter_start);
            eta = elapsed / k * (n_valid - k);
            fprintf('[%d/%d samples] %.1f%% done | elapsed: %.0fs | ETA: %.0fs\n', ...
                k, n_run, 100*k/n_run, elapsed, eta);
        end
        try
            [t_out, y_out] = run_time_domain_simulation_no_offset(results, sample_idx);
            [amp_fT4,  phase_fT4]  = compute_amp_phase(y_out(:,1),  t_out);
            [amp_fT3,  phase_fT3]  = compute_amp_phase(y_out(:,5),  t_out);
            [amp_T4RBT, phase_T4RBT] = compute_amp_phase(y_out(:,34), t_out);
            [amp_T3RBT, phase_T3RBT] = compute_amp_phase(y_out(:,35), t_out);
            [amp_T4LT,  phase_T4LT]  = compute_amp_phase(y_out(:,44), t_out);
            [amp_T3LT,  phase_T3LT]  = compute_amp_phase(y_out(:,45), t_out);
            ode_fT4B(k)         = amp_fT4;
            ode_fT3B(k)         = amp_fT3;
            ode_PAR(k)          = amp_fT3 / amp_fT4;
            ode_phase_fT4B(k)   = phase_fT4;
            ode_phase_fT3B(k)   = phase_fT3;
            ode_PAR_RBT(k)      = amp_T3RBT / amp_T4RBT;
            ode_PAR_LT(k)       = amp_T3LT  / amp_T4LT;
            ode_phase_T4RBT(k)  = phase_T4RBT;
            ode_phase_T3RBT(k)  = phase_T3RBT;
            ode_phase_T4LT(k)   = phase_T4LT;
            ode_phase_T3LT(k)   = phase_T3LT;
        catch ME
            fprintf('    WARNING: ODE failed for MC index %d: %s\n', sample_idx, ME.message);
        end
    end

    cache_file = fullfile(repo_root(), 'data', 'current', 'figure_s3_ode_cache.mat');
    save(cache_file, 'ode_fT4B', 'ode_fT3B', 'ode_PAR', 'ode_phase_fT4B', 'ode_phase_fT3B', ...
         'ode_PAR_RBT', 'ode_PAR_LT', ...
         'ode_phase_T4RBT', 'ode_phase_T3RBT', 'ode_phase_T4LT', 'ode_phase_T3LT', ...
         'valid_idx', 'n_samples');
    fprintf('Figure S3: ODE results cached to %s\n', cache_file);
end

assert(numel(ode_fT4B) == n_valid, ...
    'ODE results length (%d) != n_valid (%d)', numel(ode_fT4B), n_valid);
fprintf('Figure S3: ODE results verified: %d samples (= n_valid).\n', numel(ode_fT4B));

%% Convert phases to hours
% Bode: PHASE_MOD wraps to -180..+180 deg, divide by 15 -> -12..+12 hr
bode_phase_fT4B_hr   = arrayfun(@PHASE_MOD, bode_phase_fT4B)   / 15;
bode_phase_fT3B_hr   = arrayfun(@PHASE_MOD, bode_phase_fT3B)   / 15;
bode_phase_T4RBT_hr  = arrayfun(@PHASE_MOD, bode_phase_T4RBT)  / 15;
bode_phase_T3RBT_hr  = arrayfun(@PHASE_MOD, bode_phase_T3RBT)  / 15;
bode_phase_T4LT_hr   = arrayfun(@PHASE_MOD, bode_phase_T4LT)   / 15;
bode_phase_T3LT_hr   = arrayfun(@PHASE_MOD, bode_phase_T3LT)   / 15;
% ODE: raw 0-360 deg from compute_amp_phase (no clock offset)
% Shift so 6hr->0, 0hr->+6, 18hr->-12, wrapping to -12..+12 hr
ode_phase_fT4B_hr    = mod(-ode_phase_fT4B   / 15 + 18, 24) - 12;
ode_phase_fT3B_hr    = mod(-ode_phase_fT3B   / 15 + 18, 24) - 12;
ode_phase_T4RBT_hr   = mod(-ode_phase_T4RBT  / 15 + 18, 24) - 12;
ode_phase_T3RBT_hr   = mod(-ode_phase_T3RBT  / 15 + 18, 24) - 12;
ode_phase_T4LT_hr    = mod(-ode_phase_T4LT   / 15 + 18, 24) - 12;
ode_phase_T3LT_hr    = mod(-ode_phase_T3LT   / 15 + 18, 24) - 12;

fig_pos = p.Results.FigurePosition;

%% Panel specifications in FIXED S2a..S2i letter order: this is the contract
% between this plotter and its callers. Standalone mode returns fig_a..fig_i in
% this order; composite mode expects ParentAxes(1..9) in this SAME order and
% does NOT assume anything about how the caller's grid is laid out -- it is the
% caller's job (see generate_figure_s3's panel_to_tile) to map these 9 panels
% onto whatever tile arrangement it wants.
%   spec = {type, x, y, lims, color, xlabel, ylabel}
%   type 'phase' -> square identity scatter with xlim/ylim;
%   type 'par'   -> log-log two-colour scatter (PAR > 1 vs <= 1). lims is
%                   normally [] (auto power-of-ten around the data); a manual
%                   [lo hi] override skips the auto sizing and uses THOSE
%                   limits verbatim (ticks still land on whole powers of ten
%                   inside the range).
% Phase-panel axis labels name the species whose phase is plotted; PAR-panel
% labels carry the ratio. Middle column A (fT3B) uses a tight [-3 0] range (its
% cloud lives there); all other phase panels use [-12 12]. The composite sets
% uniform phase ticks; PAR panels get square limits in a post-pass.
% RBT PAR (max ~110) and Liver PAR (max ~23) are manually capped at 200 / 50
% instead of the next power of ten (1000 / 100) -- data confirmed within range.
panels = { ...
    'phase', bode_phase_fT4B_hr,  ode_phase_fT4B_hr,  [-12 12], color_fT4B, 'Bode {\itfT4} phase (h)',  'ODE {\itfT4} phase (h)'; ...   % a
    'phase', bode_phase_fT3B_hr,  ode_phase_fT3B_hr,  [-3 0],   color_fT3B, 'Bode {\itfT3} phase (h)',  'ODE {\itfT3} phase (h)'; ...   % b
    'par',   bode_PAR,            ode_PAR,            [],       [],         'Bode PAR ({\itfT3} / {\itfT4})',   'ODE PAR ({\itfT3} / {\itfT4})'; ...   % c
    'phase', bode_phase_T4RBT_hr, ode_phase_T4RBT_hr, [-12 12], color_fT4B, 'Bode {\itT4RBT} phase (h)', 'ODE {\itT4RBT} phase (h)'; ...  % d
    'phase', bode_phase_T3RBT_hr, ode_phase_T3RBT_hr, [-12 12], color_fT3B, 'Bode {\itT3RBT} phase (h)', 'ODE {\itT3RBT} phase (h)'; ...  % e
    'par',   bode_PAR_RBT,        ode_PAR_RBT,        [0.01 200], [],       'Bode PAR ({\itT3RBT} / {\itT4RBT})', 'ODE PAR ({\itT3RBT} / {\itT4RBT})'; ... % f
    'phase', bode_phase_T4LT_hr,  ode_phase_T4LT_hr,  [-12 12], color_fT4B, 'Bode {\itT4LT} phase (h)',  'ODE {\itT4LT} phase (h)'; ...   % g
    'phase', bode_phase_T3LT_hr,  ode_phase_T3LT_hr,  [-12 12], color_fT3B, 'Bode {\itT3LT} phase (h)',  'ODE {\itT3LT} phase (h)'; ...   % h
    'par',   bode_PAR_LT,         ode_PAR_LT,         [0.05 50], [],        'Bode PAR ({\itT3LT} / {\itT4LT})',   'ODE PAR ({\itT3LT} / {\itT4LT})'; ...   % i
};

figs = gobjects(1, 9);
for idx = 1:9
    spec = panels(idx, :);
    if composite_mode
        ax = parent_axes(idx);
        figs(idx) = ancestor(ax, 'figure');
    else
        figs(idx) = figure('Position', fig_pos, 'Color', 'w');
        ax = gca;
    end
    draw_scatter_panel(ax, spec, style);
end

fig_a = figs(1); fig_b = figs(2); fig_c = figs(3);
fig_d = figs(4); fig_e = figs(5); fig_f = figs(6);
fig_g = figs(7); fig_h = figs(8); fig_i = figs(9);

end

%% ------------------------------------------------------------------------
function draw_scatter_panel(ax, spec, s)
% DRAW_SCATTER_PANEL Render one Bode-vs-ODE scatter panel into axes AX.
% spec = {type, x, y, lims, color, xlabel, ylabel}; s = style struct.
ptype  = spec{1};
xdata  = spec{2};
ydata  = spec{3};
lims   = spec{4};
pcolor = spec{5};
xlab   = spec{6};
ylab   = spec{7};

if strcmp(ptype, 'phase')
    scatter(ax, xdata, ydata, s.marker_size, pcolor, '.');
    xlim(ax, lims);  ylim(ax, lims);
else  % 'par' — log-log, two colours split at PAR = 1
    hi = xdata > 1;
    lo = ~hi;
    scatter(ax, xdata(hi), ydata(hi), s.marker_size, s.color_PAR_hi, '.');
    hold(ax, 'on');
    scatter(ax, xdata(lo), ydata(lo), s.marker_size, s.color_PAR_lo, '.');
    hold(ax, 'off');
    ax.XScale = 'log';   ax.YScale = 'log';
    ax.XMinorGrid = 'off';  ax.YMinorGrid = 'off';  ax.MinorGridAlpha = 0;
    % Square the panel: identical x and y limits/ticks (both axes cover the same
    % span) so each PAR panel reads as an identity plot.
    if isempty(lims)
        % Auto: snap to whole powers of ten around the combined data range.
        allpos = [xdata(:); ydata(:)];
        allpos = allpos(isfinite(allpos) & allpos > 0);
        lo_exp = floor(log10(min(allpos)));
        hi_exp = ceil(log10(max(allpos)));
        par_lims  = [10^lo_exp, 10^hi_exp];
        par_ticks = 10.^(lo_exp:hi_exp);
                tick_lbls  = arrayfun(@(e) sprintf('10^{%d}', e), lo_exp:hi_exp, 'UniformOutput', false);
    else
        % Manual override: use the given [lo hi] verbatim (caller has confirmed
        % it brackets the data); ticks land on whole powers of ten within range.
        par_lims  = lims;
        lo_exp = ceil(log10(lims(1)));
        hi_exp = floor(log10(lims(2)));
        par_ticks = 10.^(lo_exp:hi_exp);
                tick_lbls  = arrayfun(@(e) sprintf('10^{%d}', e), lo_exp:hi_exp, 'UniformOutput', false);
    end
    xlim(ax, par_lims);  ylim(ax, par_lims);
    ax.XTick = par_ticks;
    ax.YTick = par_ticks;

    % Every tick labelled on both axes, the shared corner value included
    % (since 2026-12-04; the 45-degree corner label is gone).
    ax.XTickLabel = tick_lbls;  ax.XTickLabelMode = 'manual';
    ax.YTickLabel = tick_lbls;  ax.YTickLabelMode = 'manual';
end

ax.FontName  = s.font_family;  ax.FontSize  = s.font_size_tick;
ax.LineWidth = s.line_width;   ax.XColor    = s.color_labels;  ax.YColor = s.color_labels;
box(ax, 'on');  grid(ax, 'on');
xlabel(ax, xlab, 'FontName', s.font_family, 'FontSize', s.font_size_label, 'Color', s.color_labels);
ylabel(ax, ylab, 'FontName', s.font_family, 'FontSize', s.font_size_label, 'Color', s.color_labels);
end

