function overlay_figure9_samples(panels, sample_info)
% OVERLAY_FIGURE8_SAMPLES Overlay Figure 9 tier-selected samples as circles on scatter figures
%
% Highlights the 3 representative MC samples (intra/balanced/extra tiers)
% selected for Figure 9 on any set of scatter plot figures by drawing large
% hollow circle markers on top of the existing scatter data.
%
% Syntax:
%   overlay_figure9_samples(panels, sample_info)
%
% Inputs:
%   panels      - Struct array, one entry per figure panel to annotate:
%                   .fig    - figure handle
%                   .x_data - full Nx1 vector for x-axis (indexed by MC sample)
%                   .y_data - full Nx1 vector for y-axis (indexed by MC sample)
%
%   sample_info - Kx3 cell array, one row per tier sample:
%                   {mc_idx, tier_label, [r g b]}
%                 e.g.:
%                   {mc_intra,    'intra',    [0.10 0.65 0.85]; ...
%                    mc_balanced, 'balanced', [0.60 0.60 0.60]; ...
%                    mc_extra,    'extra',    [0.80 0.15 0.45]}
%
% For each panel, draws K hollow circles (one per tier sample) at the
% correct (x, y) coordinates on the existing axes.
%
% Marker style: hollow circle, MarkerSize equivalent to scatter size 200,
% colored edge matching tier color, no fill.
%
% Example:
%   panels(1).fig    = fig6b;
%   panels(1).x_data = fT4B_phase / 15;
%   panels(1).y_data = T4RBT_phase / 15;
%   sample_info = {mc_intra, 'intra', [0.80 0.15 0.45]; ...};
%   overlay_figure9_samples(panels, sample_info);
%
% See also: select_figure9_samples, plot_tissue_phase_magnitude_relationships

marker_size = 200;
line_width  = 2.5;

for i = 1:numel(panels)
    if isempty(panels(i).fig) || ~isvalid(panels(i).fig)
        fprintf('Warning: panel %d has invalid/empty figure handle — skipping.\n', i);
        continue;
    end

    figure(panels(i).fig);
    ax = gca;
    hold(ax, 'on');

    for k = 1:size(sample_info, 1)
        mc_idx = sample_info{k, 1};
        clr    = sample_info{k, 3};

        x_val = panels(i).x_data(mc_idx);
        y_val = panels(i).y_data(mc_idx);

        scatter(ax, x_val, y_val, marker_size, clr, 'o', ...
            'LineWidth',       line_width, ...
            'MarkerEdgeColor', clr, ...
            'MarkerFaceColor', 'none');
    end

    hold(ax, 'off');
end

end
