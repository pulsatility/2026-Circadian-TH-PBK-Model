function cb = add_par_colorbar(ax)
% ADD_PAR_COLORBAR Colorbar for the PAR gradient, ticked at 1/3, 1/2, 1, 2, 3
%
% Pairs with par_gradient_colormap. Uses the global tick font so it matches
% every other axis in the paper.
%
% Syntax:
%   cb = add_par_colorbar(ax)
%
% See also: par_gradient_colormap

cfg = config_pbk_analysis();
cb = colorbar(ax, 'eastoutside');
cb.Ticks = log10([1/3 1/2 1 2 3]);
cb.TickLabels = {'1/3', '1/2', '1', '2', '3'};
cb.FontSize = cfg.visualization.font.tick_size;
cb.FontName = cfg.visualization.font.family;
cb.LineWidth = cfg.visualization.line_width;
cb.Color = cfg.visualization.colors.labels;
% Title above the bar rather than a rotated label beside it: the side label
% needs a gutter that Figure 5's C/E columns do not have.
cb.Title.String = 'PAR';
cb.Title.FontSize = cfg.visualization.font.label_size;
cb.Title.FontName = cfg.visualization.font.family;
cb.Title.FontWeight = 'normal';
end
