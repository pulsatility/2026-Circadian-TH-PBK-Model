function save_bode_figure(fig, filepath, cfg)
% SAVE_BODE_FIGURE Save a frequency-response composite as .fig + .png.
%
% Vector PDF is intentionally skipped, matching generate_figure_9 -- export a
% PDF from PowerPoint at submission.
%
% print -dpng rather than exportgraphics: exportgraphics tight-crops to the
% drawn content and clips the outer tick and axis labels on these tiled
% layouts. print honours the PaperPosition set when the figure was created,
% which the callers set to the exact physical size, so the raster matches the
% on-screen layout.
%
% Inputs:
%   fig      - figure handle
%   filepath - base path WITHOUT extension
%   cfg      - config struct from config_pbk_analysis
%
% See also: generate_figure_10, analyze_tier_frequency_response

drawnow;
savefig(fig, [filepath '.fig']);
fprintf('Saved: %s.fig\n', filepath);

print(fig, [filepath '.png'], '-dpng', sprintf('-r%d', cfg.visualization.export.dpi));
fprintf('Saved: %s.png\n', filepath);
end
