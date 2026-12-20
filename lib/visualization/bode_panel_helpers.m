function h = bode_panel_helpers(varargin)
% BODE_PANEL_HELPERS Shared styling helpers for the frequency-response figures.
%
% Figures 9, S4 and S5 are built from the same panel vocabulary (log-frequency
% axis, circadian reference line, THBP/tier colour ramps, panel letters), so
% that vocabulary lives here rather than being copied three times.
%
% Call with a helper name to get its function handle:
%   h = bode_panel_helpers('style_axes');
%   h = bode_panel_helpers('panel_letter');
%   h = bode_panel_helpers('colors');
%   h = bode_panel_helpers('freq_axis');
%
% Or call with no arguments to get a struct of every helper:
%   H = bode_panel_helpers();
%   H.style_axes(ax, cfg, xlim, xticks);
%
% Styling constants come from config_pbk_analysis so these figures inherit the
% same fonts, line widths and export DPI as the rest of the paper figures.
% Nothing here hardcodes a size: font sizes are absolute and come from config
% rather than from per-function overrides. Note generate_figure_9 hardcodes a 12 pt panel letter;
% that predates the standard and is not the pattern to copy.
%
% See also: config_pbk_analysis, generate_figure_10,
%           analyze_tier_frequency_response

H = struct( ...
    'style_axes',   @style_axes, ...
    'panel_letter', @panel_letter, ...
    'colors',       @colors, ...
    'freq_axis',    @freq_axis, ...
    'circadian_line', @circadian_line, ...
    'clear_circadian_gridline', @clear_circadian_gridline, ...
    'species_label',      @species_label, ...
    'double_col_width_in', @double_col_width_in);

if nargin == 0
    h = H;
else
    name = varargin{1};
    if ~isfield(H, name)
        error('bode_panel_helpers:unknownHelper', ...
            'Unknown helper "%s". Available: %s', name, strjoin(fieldnames(H)', ', '));
    end
    h = H.(name);
end
end

% -------------------------------------------------------------------------

function style_axes(ax, cfg, x_limits, x_ticks)
% STYLE_AXES Apply the shared axis styling to one Bode panel.
%
% Color and GridColor are set explicitly: with Box off and a grid enabled,
% R2026a otherwise renders the axes fill black in printed output.
v = cfg.visualization;
set(ax, 'FontName', v.font.family, 'FontSize', v.font.tick_size, ...
    'Color', 'w', ...
    'XColor', [0.15 0.15 0.15], 'YColor', [0.15 0.15 0.15], ...
    'LineWidth', v.line_width, ...
    'GridColor', [0.80 0.80 0.80], 'GridAlpha', 1, ...
    'XMinorGrid', 'off', 'YMinorGrid', 'off', ...
    'XMinorTick', 'off', 'YMinorTick', 'off', 'Box', 'off');
xlim(ax, x_limits);
set(ax, 'XTick', x_ticks);
% Pin the tick labels horizontal. MATLAB auto-rotates them when it judges
% them too crowded, which silently makes one panel's axis look different from
% its neighbours as soon as the window or panel width changes. Keeping the
% angle fixed here means a crowding problem shows up as overlap -- visible,
% and fixed by choosing coarser ticks -- rather than as inconsistent styling.
set(ax, 'XTickLabelRotation', 0);
grid(ax, 'on');
end

function clear_circadian_gridline(ax)
% CLEAR_CIRCADIAN_GRIDLINE Remove the solid gridline behind the 1/day line.
%
% It filled the gaps of the dashed line. MATLAB cannot switch off one gridline
% (minor gridlines at chosen ticks still render at every major tick), so the
% vertical grid is redrawn as lines beneath the curves. Each starts just above
% the tick mark, which it would otherwise paint over.
% Call once the axes size and YLim are final.
old_units = ax.Units;
ax.Units = 'inches';  box_in = ax.Position;  ax.Units = old_units;
tick_frac = ax.TickLength(1) * max(box_in(3:4)) / box_in(4);
yl = ylim(ax);
if strcmp(ax.YScale, 'log')
    y0 = yl(1) * (yl(2) / yl(1))^tick_frac;
else
    y0 = yl(1) + tick_frac * diff(yl);
end
ax.XGrid = 'off';
for x = ax.XTick(ax.XTick ~= 1 & ax.XTick > ax.XLim(1))
    g = line(ax, [x x], [y0 yl(2)], 'Color', ax.GridColor, ...
        'LineWidth', ax.LineWidth, 'Clipping', 'off', ...
        'HandleVisibility', 'off', 'Tag', 'x_grid');
    uistack(g, 'bottom');
end
ylim(ax, yl);
end

function panel_letter(fig, ax, letter, cfg)
% PANEL_LETTER Draw a bold panel letter above an axes' top-left corner.
%
% Anchored in FIGURE-normalized coordinates from the axes Position, matching
% add_panel_letter_at in generate_figure_9. Requires a prior drawnow so the
% Position is final. Placing it in figure coordinates (rather than
% axes-normalized) keeps it clear of the y-axis label at any panel width --
% axes-normalized offsets collide as soon as the panel count changes.
%
% The horizontal offset scales with the panel width rather than being a fixed
% figure fraction. A constant offset is tuned to one column count: at 0.055 it
% sits correctly beside a 3-column panel but lands inside the neighbouring
% panel's plot box at 4 columns, where each panel is a quarter of the width.
% Taking a fixed FRACTION of the panel's own width keeps the letter in the
% same visual place regardless of how many columns the layout has.
%
% The upper clamp holds the 2-column figures (S4, S5) at the 0.055 offset they
% were laid out against, so widening this helper for Figure 10 does not move
% their letters. The lower clamp keeps a narrow panel's letter far enough left
% to clear its own y-axis label. Both bounds are figure-normalized, so they
% hold at any figure width.
%
% The 0.055 upper clamp is what keeps a WIDE panel's letter in place. A letter
% is only ever meant to sit just outside its own axes box, so the offset must
% stay small in absolute terms no matter how wide the panel is: at 2 columns
% pos(3)*0.26 is 0.104, which would place the letter 0.10 of the FIGURE to the
% left of its axes -- for a right-hand column that lands inside the panel next
% door. The proportional term is there to shrink the offset for narrow panels,
% never to grow it for wide ones, so the cap is a plain constant.
pos    = get(ax, 'Position');
x_off  = min(max(pos(3) * 0.26, 0.030), 0.055);
annotation(fig, 'textbox', ...
    [max(pos(1) - x_off, 0.001), pos(2) + pos(4) - 0.004, 0.04, 0.03], ...
    'String', letter, ...
    'FontName', cfg.visualization.font.family, ...
    'FontSize', cfg.visualization.font.title_size, ...
    'FontWeight', 'bold', ...
    'Color', [0.15 0.15 0.15], ...
    'EdgeColor', 'none', ...
    'FitBoxToText', 'off', ...
    'HorizontalAlignment', 'left', ...
    'VerticalAlignment', 'top', ...
    'Margin', 0);
end

function s = species_label(channel)
% SPECIES_LABEL TeX-italic species name, matching the rest of the paper.
%
% Every other figure renders the species in italics via TeX ('{\itfT4} phase
% (h)', '{\itT4RBT} magnitude') -- see plot_phase_relationship,
% plot_liver_rb_tissue_relationships, plot_bode_vs_ode_scatter. The Bode
% figures originally built their labels with sprintf and a literal subscript
% ('fT4_B magnitude (%)'), which renders upright and with a different
% subscript treatment than every neighbouring figure. Route labels through
% here so the frequency-response set matches.
%
% Takes a channel name as used in bd.pct / bd.phase and returns the italic
% form only -- the caller appends ' magnitude (%)' or ' phase (h)'.
%
% The plasma free species drop their trailing B (fT4B -> fT4, fT3B -> fT3)
% since 2026-12-16, matching the rest of the paper; tissue channels such as
% T4RBT keep their full name.
name = regexprep(channel, '^(fT[34])B$', '$1');
s = ['{\it' name '}'];
end

function c = colors()
% COLORS Colour and linestyle vocabulary shared by the three figures.
%
% THBP ramp: a sequential blue ramp for the compositions that retain binding
% proteins, red for total loss. The three blue curves very nearly superimpose
% and that overlap IS the result (the pool buffers collectively), so they are
% separated by linestyle as well as hue to stay legible where they coincide.
%
% Tier set: warm = thyroidal, neutral = balanced, cool = peripheral, so the
% conversion route reads as a progression rather than three arbitrary
% categories.
c.thbp        = [0.05 0.20 0.45; 0.20 0.50 0.75; 0.45 0.70 0.90; 0.80 0.25 0.15];
c.thbp_styles = {'-', '--', ':', '-'};
c.thbp_widths = [1.0 1.0 1.0 1.3];

c.tier        = [0.80 0.25 0.15; 0.20 0.20 0.20; 0.10 0.35 0.65];
c.tier_styles = {'-', '--', '-'};

c.plasma = [0.00 0.27 0.60];
c.RBT    = [0.35 0.60 0.35];
c.LT     = [0.55 0.35 0.65];

c.labels = [0.15 0.15 0.15];
end

function [x_limits, x_ticks] = freq_axis()
% FREQ_AXIS The shared frequency window for every Bode panel in the paper.
%
% Window [1e-4, 1e6] /day, set from the Jacobian spectrum and from where the
% curves stop carrying information -- not by eye. Measured on the balanced-tier
% sample at the full THBP complement (54 non-zero modes):
%
%   slowest mode   0.0178 /day
%   median mode    5185   /day
%   fastest mode   1.16e7 /day
%
% LOWER LIMIT 1e-4. Below the slowest mode every curve is flat at its DC value.
% Magnitude is identical to five significant figures from 1e-8 through 1e-4
% (fT4B 99.887 %, T4RBT 99.629 %, T4LT 99.900 %) and phase is constant at
% -4.72 h, so nothing below 1e-4 is anything but a horizontal line. 1e-4 keeps
% two decades of visible DC shelf ahead of the 0.0178 /day corner, which is
% what makes the corner read as a corner.
%
% UPPER LIMIT 1e6. The THBP binding band is far faster than previously
% documented -- the old note claimed it topped out near 1.75e4 /day, which was
% wrong by nearly three orders of magnitude. Plasma carries a genuine
% zero-pole pair near 3e5 /day: fT4B magnitude dips to 1.5e-6 % around
% 5.7e5 /day and recovers to 2.9e-6 % by 1.7e6 /day, with the matching phase
% swing (-16.3 h -> -5.5 h -> back down). 1e6 shows that feature complete;
% 1e5 would cut it mid-dip, where a truncated downturn at the panel edge reads
% as an artefact rather than a feature.
%
% NOT numerical noise, which an earlier version of this note claimed. Verified
% by recomputing the transfer function two mathematically identical but
% numerically different ways -- MATLAB's bode() against an explicit complex
% solve of (jwI - A)x = B. They agree to a relative 1e-12 or better at every
% frequency out to 1e8, and cond(jwI - A) IMPROVES with frequency (5.99e5 at
% 1e2 /day down to 1.13 at 1e8 /day) because the jwI term comes to dominate.
% The curves out here are real; they are simply far below physiological
% relevance (~1e-5 % of steady state).
%
% Note the high-frequency structure is plasma-only. RB tissue and liver roll
% off at a clean -1.00 decade/decade from 1e3 onward and separate by exactly
% 1.00x between every THBP composition above 1e4 -- binding kinetics never
% reach tissue. See workflows/utilities/reference/analyze_thbp_complement_pairs.
% Tick placement is constrained twice over. The window is 10 decades wide and
% a quarter-width panel fits about four horizontal 10^n labels -- asking for
% six makes MATLAB rotate them ~45 deg, which is harder to read and
% inconsistent with every other axis in the paper. But an even 3-decade step
% (-4/-1/2/5) skips 1e0 entirely, leaving the circadian band -- the one
% frequency this paper is about -- as an unlabelled dashed line floating
% between ticks. So the ticks are placed explicitly rather than by a uniform
% step: 1e0 is pinned, and the rest are spread 3 decades out from it.
x_limits = [1e-4, 1e6];
x_ticks  = [1e-4, 1e0, 1e3, 1e6];
end

function w = double_col_width_in()
% DOUBLE_COL_WIDTH_IN Nature double-column width in inches (180 mm).
%
% config.visualization.export.width_in is the SINGLE-column per-panel width
% (3.46 in / 88 mm). These composites are assembled as one double-column
% object rather than as separate panels pasted side by side, so they need the
% full 180 mm. Derived from the single-column value rather than restated, so
% there is still one source of truth for the page geometry.
cfg = config_pbk_analysis();
w = cfg.visualization.export.width_in * (180 / 88);
end

function circadian_line(ax, cfg)
% CIRCADIAN_LINE Mark the 1/day circadian band on a frequency axis.
xline(ax, 1, '--', 'Color', [0.15 0.15 0.15], ...
    'LineWidth', cfg.visualization.line_width);
end
