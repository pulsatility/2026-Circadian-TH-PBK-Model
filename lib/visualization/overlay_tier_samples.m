function overlay_tier_samples(results, panels)
% OVERLAY_TIER_SAMPLES Circle the Figure 9/10 samples on composite scatter panels
%
% Draws a hollow circle around each of the three representative Monte Carlo
% samples (select_tier_samples) on every panel given. Shared by Figures 7, 8
% and S2 so the circles get the same unit conversion as the points under them.
%
% Syntax:
%   overlay_tier_samples(results, panels)
%
% Inputs:
%   results - Monte Carlo results structure with PHASE_MOD already applied
%   panels  - Nx4 cell array, one row per panel: {ax, x_field, y_field, kind}
%               kind 'phase'     plots phase_change in hours (degrees / 15)
%               kind 'amplitude' plots percentage_change in percent (* 100;
%                                the stored field is a fraction)
%
% The circles mark the samples as drawn, at their full sampled amplitude.
% Figures 9 and 10 scale the same samples' input amplitudes down so the largest
% is 0.9999, so their amplitudes there are smaller (fT3 near 5.6%).
%
% Colors: cerulean (IC dominant), grey (balanced), magenta (EC dominant).
%
% Example:
%   overlay_tier_samples(results, {axB, 'fT4B', 'T4RBT', 'phase'; ...
%                                  axC, 'fT4B', 'T4RBT', 'amplitude'});
%
% See also: select_tier_samples, generate_figure_7, generate_figure_8,
%           generate_figure_s2

marker_size = 40;   % scaled down from the 200 used in the standalone panels
line_width  = 1.25;

[mc_intra, mc_balanced, mc_extra] = select_tier_samples(results);
mc_idx = [mc_intra, mc_balanced, mc_extra];
colors = [0.10 0.65 0.85; 0.60 0.60 0.60; 0.80 0.15 0.45];

for i = 1:size(panels, 1)
    [ax, x_field, y_field, kind] = panels{i, :};
    switch kind
        case 'phase'
            values = results.outputs.phase_change;
            to_axis_units = 1 / 15;
        case 'amplitude'
            values = results.outputs.percentage_change;
            to_axis_units = 100;
        otherwise
            error('overlay_tier_samples:unknownKind', ...
                'Panel kind must be ''phase'' or ''amplitude'', got ''%s''.', kind);
    end

    hold(ax, 'on');
    for k = 1:numel(mc_idx)
        scatter(ax, values.(x_field)(mc_idx(k)) * to_axis_units, ...
            values.(y_field)(mc_idx(k)) * to_axis_units, ...
            marker_size, colors(k, :), 'o', 'LineWidth', line_width, ...
            'MarkerEdgeColor', colors(k, :), 'MarkerFaceColor', 'none');
    end
    hold(ax, 'off');
end

end
