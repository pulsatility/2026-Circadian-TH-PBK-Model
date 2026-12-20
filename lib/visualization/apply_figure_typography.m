function apply_figure_typography(fig, cfg)
% APPLY_FIGURE_TYPOGRAPHY Put every piece of text in a figure on the paper's
% one type standard: one typeface, one size, no automatic size multipliers.
%
% THE STANDARD: every text element -- tick labels, axis labels, titles,
% legends, colorbar labels, in-plot annotations -- is
% cfg.visualization.font.label_size (8 pt) in cfg.visualization.font.family
% (Arial), at the figure's final printed size. Panel letters are the only exception;
% place_panel_letters draws those afterwards.
%
% WHY A SWEEP AND NOT PER-PLOT SETTINGS. The generators set sizes in dozens
% of places, and MATLAB quietly scales axis labels and titles by
% LabelFontSizeMultiplier (1.1) and TitleFontSizeMultiplier, which is how
% labels ended up at 8.8 pt beside 8 pt tick labels, with some labels in the
% same figure at 8.0 pt and others at 8.8. Sweeping the finished figure once,
% just before letters are placed, makes the standard true by construction
% instead of by every plot function remembering it.
%
% Font WEIGHT is left alone (Figure 2's compass names stay bold); only size
% and family are forced. Text tagged 'panel_letter' is skipped.
%
% Syntax:
%   apply_figure_typography(fig, cfg)
%
% See also: place_panel_letters, save_figure_composite, config_pbk_analysis

sz   = cfg.visualization.font.label_size;
name = cfg.visualization.font.family;

for ax = findall(fig, 'Type', 'axes').'
    set(ax, 'FontName', name, 'FontSize', sz, ...
        'LabelFontSizeMultiplier', 1, 'TitleFontSizeMultiplier', 1, ...
        'TitleFontWeight', 'normal');
end
for ax = findall(fig, 'Type', 'polaraxes').'
    % PolarAxes has no label multiplier (it has no axis labels)
    set(ax, 'FontName', name, 'FontSize', sz, ...
        'TitleFontSizeMultiplier', 1, 'TitleFontWeight', 'normal');
end
for h = [findall(fig, 'Type', 'legend'); findall(fig, 'Type', 'colorbar')].'
    set(h, 'FontName', name, 'FontSize', sz);
end
for h = findall(fig, 'Type', 'text').'
    set(h, 'FontName', name, 'FontSize', sz);
end
for h = findall(fig, 'Type', 'textboxshape').'
    if strcmp(get(h, 'Tag'), 'panel_letter'), continue; end
    set(h, 'FontName', name, 'FontSize', sz);
end
end
