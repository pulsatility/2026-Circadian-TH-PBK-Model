function fig = new_paper_figure(height_in, cfg)
% NEW_PAPER_FIGURE Create a paper figure at its exact final size.
%
% Width is cfg.visualization.figure_width_in (6.93 in) for every paper
% figure; height is the caller's, and must not exceed
% cfg.visualization.figure_max_height_in (8.75 in, one page with its caption).
%
% WHY INVISIBLE. A visible figure is clamped to the screen. In a headless
% (-batch) session the virtual screen is 1280 x 800 px, so any figure taller
% than ~7.2 in was silently laid out AND exported at the clamped height --
% fonts are absolute, so everything was squeezed, and positions computed in
% inches no longer matched what was drawn. An invisible figure keeps its
% requested size on any screen. save_figure_composite shows it afterwards
% when running in the desktop.
%
% See also: save_figure_composite, apply_figure_typography, place_panel_letters

W = cfg.visualization.figure_width_in;
if height_in > cfg.visualization.figure_max_height_in + 1e-9
    error('new_paper_figure:tooTall', ...
        'Figure height %.2f in exceeds the %.2f in maximum.', ...
        height_in, cfg.visualization.figure_max_height_in);
end
fig = figure('Visible', 'off', 'Color', 'w', 'Units', 'inches', ...
    'Position', [0.5 0.5 W height_in], ...
    'PaperUnits', 'inches', 'PaperPositionMode', 'manual', ...
    'PaperPosition', [0 0 W height_in], 'PaperSize', [W height_in]);
try
    fig.Theme = 'light';
catch
end
end
