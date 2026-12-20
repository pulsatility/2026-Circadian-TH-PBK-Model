function cb = add_conv_share_colorbar(ax)
% ADD_CONV_SHARE_COLORBAR Colorbar for shading by the fair-split share of the
% fT3 rhythm made by conversion (0 = all synthesis, 100 = all conversion).
%
% See also: compute_fT3_source_contributions, add_par_colorbar

cfg = config_pbk_analysis();
cb = colorbar(ax, 'eastoutside');
cb.Ticks = [0 0.5 1];
cb.TickLabels = {'0', '50', '100'};
cb.FontSize = cfg.visualization.font.tick_size;
cb.FontName = cfg.visualization.font.family;
cb.LineWidth = cfg.visualization.line_width;
cb.Color = cfg.visualization.colors.labels;
cb.Label.String = 'fT3 rhythm from conversion (%)';
cb.Label.FontSize = cfg.visualization.font.label_size;
cb.Label.FontName = cfg.visualization.font.family;
end
