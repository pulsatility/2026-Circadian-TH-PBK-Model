function label_angle = position_radial_labels(T4_phase, T3_phase, default_angle)
% POSITION_RADIAL_LABELS Find clear position for R-axis ratio labels
%
% Automatically finds an angular position for R-axis labels that doesn't
% overlap with either arrow. Searches counter-clockwise from default_angle
% in 30° increments (2-hour steps) to find a clear 30° range.
%
% Inputs:
%   T4_phase      - T4 arrow angle (degrees, 0-360)
%   T3_phase      - T3 arrow angle (degrees, 0-360)
%   default_angle - Starting search position (degrees, default: 225)
%
% Output:
%   label_angle   - Optimal angle for label placement (degrees)
%
% Algorithm:
%   1. Start at default_angle
%   2. Check if any arrow is within ±15° of current position
%   3. If clear (both arrows >15° away), return current angle
%   4. Otherwise, move 30° counter-clockwise and repeat
%   5. Max 12 attempts (full circle)
%   6. If no clear position found, return default_angle
%
% Example:
%   % Arrows at 225° and 45°
%   angle = position_radial_labels(225, 45, 225);
%   % Returns different angle since 225° conflicts with default 225°
%
%   % No overlap
%   angle = position_radial_labels(0, 180, 225);
%   % Returns 225 (default) since both arrows are far away
%
% See also: create_compass_plot, config_compass_plot

% Handle optional default_angle parameter
if nargin < 3
    default_angle = 225;
end

% Start search from default position
label_angle = default_angle;
found_empty = false;

% Search for clear position (max 12 attempts = full circle)
for attempt = 1:12
    % Calculate angular distance to each arrow
    % Use min of direct distance and wrap-around distance
    angle_diff_T4 = min(abs(T4_phase - label_angle), 360 - abs(T4_phase - label_angle));
    angle_diff_T3 = min(abs(T3_phase - label_angle), 360 - abs(T3_phase - label_angle));

    % Check if this position is clear (±15° buffer = 30° total range)
    if angle_diff_T4 > 15 && angle_diff_T3 > 15
        % Both arrows are far enough away - use this position
        found_empty = true;
        break;
    end

    % Move counter-clockwise to next 2-hour position (subtract 30°)
    label_angle = label_angle - 30;

    % Handle wrap-around at 0°
    if label_angle < 0
        label_angle = label_angle + 360;
    end
end

% If no empty range found (unlikely), fall back to default
if ~found_empty
    label_angle = default_angle;
end

end
