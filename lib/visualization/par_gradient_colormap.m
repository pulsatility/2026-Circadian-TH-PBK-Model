function [cmap, clim_log] = par_gradient_colormap(bounds)
% PAR_GRADIENT_COLORMAP Continuous PAR colormap: purple (low) -> grey (1) -> teal (high)
%
% Replaces the two-colour PAR <= 1 / PAR > 1 split with a shade per point.
% Colour by log10(PAR), so 1/3 and 3 sit equally far from 1.
%
% Syntax:
%   [cmap, clim_log] = par_gradient_colormap()
%   [cmap, clim_log] = par_gradient_colormap(bounds)
%
% Outputs:
%   cmap     - 256 x 3 colormap (colours from config_pbk_analysis)
%   clim_log - log10 of the admissible PAR range, for clim()
%
% See also: add_par_colorbar, plot_phase_relationship, plot_parameter_distribution_2d

if nargin < 1 || isempty(bounds), bounds = config_filtering_bounds(); end
c = config_pbk_analysis().visualization.colors;
half = 128;
cmap = [interp1([0 1], [c.PAR_low; c.PAR_mid], linspace(0, 1, half)); ...
        interp1([0 1], [c.PAR_mid; c.PAR_high], linspace(0, 1, half))];
clim_log = log10([bounds.ratio_min bounds.ratio_max]);
end
