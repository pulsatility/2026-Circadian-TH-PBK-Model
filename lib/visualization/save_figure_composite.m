function save_figure_composite(fig, filepath, cfg)
% SAVE_FIGURE_COMPOSITE Save a paper figure as .fig + .png + .tif at its exact size.
%
% The PNG is exported with 'Padding','figure', so the image is exactly the
% figure's physical size (6.93 in wide for every paper figure) instead of
% being cropped to its ink. Cropping is why the old PNGs came out anywhere
% from 6.6 to 7.1 in wide at the same nominal width: placed at one width on
% the page, each was scaled by a different factor and their type sizes no
% longer matched.
%
% Resolution: the configured dpi, capped so the long side stays at or under
% 4096 px -- past that this MATLAB build misplaces text when exporting from a
% headless (-batch) session. At 6.93 x 8.75 in that still gives >= 468 dpi,
% above npj's 300 dpi minimum.
%
% The .tif is the submission file (npj takes TIFF, PNG, PDF or EPS):
% flattened, RGB, LZW-compressed, with the resolution tag set. It is written
% from the PNG pixels, so the two are identical.
%
% See also: apply_figure_typography, place_panel_letters

drawnow;
savefig(fig, [filepath '.fig']);
fprintf('Saved: %s.fig\n', filepath);
set(fig, 'Units', 'inches');
pos = get(fig, 'Position');
dpi = min(cfg.visualization.export.dpi, floor(4096 / max(pos(3:4))));
exportgraphics(fig, [filepath '.png'], 'Resolution', dpi, ...
    'Padding', 'figure', 'BackgroundColor', 'white');
fprintf('Saved: %s.png (%d dpi, %.2f x %.2f in)\n', filepath, dpi, pos(3), pos(4));
img = imread([filepath '.png']);
if size(img, 3) == 4, img = img(:, :, 1:3); end
imwrite(img, [filepath '.tif'], 'Compression', 'lzw', 'Resolution', dpi);
fprintf('Saved: %s.tif (LZW, %d dpi)\n', filepath, dpi);
% Size check: the saved image must be the figure's physical size.
info = imfinfo([filepath '.png']);
got = [info.Width info.Height] / dpi;
if any(abs(got - pos(3:4)) > 0.03)
    warning('save_figure_composite:size', ...
        'PNG is %.2f x %.2f in, figure is %.2f x %.2f in.', got, pos(3:4));
end
if usejava('desktop'), fig.Visible = 'on'; end
end
