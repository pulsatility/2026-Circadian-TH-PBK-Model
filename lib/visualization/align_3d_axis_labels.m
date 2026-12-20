function align_3d_axis_labels(ax, gap_in)
% ALIGN_3D_AXIS_LABELS Run a 3D panel's x and y titles parallel to their axes.
%
% MATLAB leaves 3D axis titles horizontal and well clear of the slanted axes
% they name. This sets each title at its axis's on-page angle, centred on the
% axis, gap_in inches outside it, and sets the tick labels upright.
%
% Call it after apply_figure_typography and before place_panel_letters: the
% angle depends on the final panel size, and the letters on the final layout.
%
% Assumes an orthographic, stretch-to-fill axes (the MATLAB default, and what
% plot_3d_scatter_phase_magnitude draws) whose x and y axes are drawn along
% the bottom front edges of the box, i.e. azimuth between -90 and 0.
%
% Inputs:
%   ax     - 3D axes handle
%   gap_in - Distance from axis line to title centre, inches (default 0.36)
%
% See also: plot_3d_scatter_phase_magnitude, generate_figure_3

if nargin < 2, gap_in = 0.36; end
az = ax.View(1);
el = ax.View(2);
if az <= -90 || az >= 0 || el <= 0
    error('align_3d_axis_labels:view', ...
        'Needs azimuth in (-90, 0) and elevation > 0; got [%g, %g].', az, el);
end

ax.XTickLabelRotation = 0;
ax.YTickLabelRotation = 0;

% Page position of the box corners, as fractions of the axes rectangle.
project = [cosd(az),            sind(az),           0; ...
           -sind(el)*sind(az),  sind(el)*cosd(az),  cosd(el)];
[cx, cy, cz] = ndgrid([0 1], [0 1], [0 1]);
corners = project * [cx(:), cy(:), cz(:)].';
lo = min(corners, [], 2);
to_page = @(p) (project * p(:) - lo) ./ (max(corners, [], 2) - lo);

% The titles themselves count towards the tiled layout's margins, so moving
% them can resize the panel. Repeat until the panel size has settled.
for pass = 1:3
    drawnow;
    old_units = ax.Units;
    ax.Units = 'inches';
    size_in = ax.InnerPosition(3:4).';
    ax.Units = old_units;
    place_label(ax.XLabel, to_page([0 0 0]), to_page([1 0 0]), size_in, gap_in);
    place_label(ax.YLabel, to_page([0 1 0]), to_page([0 0 0]), size_in, gap_in);
end
end

function place_label(label, left_end, right_end, size_in, gap_in)
% Centre the label on the edge, offset perpendicular to it (downwards).
along = (right_end - left_end) .* size_in;
along = along / norm(along);
outward = [along(2); -along(1)];
centre = ((left_end + right_end) / 2) .* size_in + gap_in * outward;
centre = centre ./ size_in;
set(label, 'Units', 'normalized', ...
    'Rotation', atan2d(along(2), along(1)), ...
    'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle', ...
    'Position', [centre.', 0]);
end
