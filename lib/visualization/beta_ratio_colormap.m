function [cmap, beta_ratio, clim_val] = beta_ratio_colormap(beta_intra, beta_extra, valid_idx)
% BETA_RATIO_COLORMAP Build diverging colormap based on beta conversion ratio
%
% Creates a 256-entry diverging colormap (Magenta -> Light Grey -> Cerulean)
% and computes the log10(beta_intra / beta_extra) ratio used for coloring
% scatter plots in Figures 6, 7, S2, and beta-colored Figure 6 variants.
%
% Syntax:
%   [cmap, beta_ratio, clim_val] = beta_ratio_colormap(beta_intra, beta_extra, valid_idx)
%
% Inputs:
%   beta_intra  - Vector of intrathyroidal conversion beta values
%   beta_extra  - Vector of extrathyroidal conversion beta values
%   valid_idx   - Logical index of physiologically valid points
%
% Outputs:
%   cmap       - 256x3 diverging colormap matrix
%   beta_ratio - log10(beta_intra ./ beta_extra) for all points
%   clim_val   - Symmetric color limit: max(abs(beta_ratio(valid_idx)))
%
% Colors:
%   Magenta [0.80 0.15 0.45] - Extrathyroidal conversion dominant (negative)
%   Light Grey [0.90 0.90 0.90] - Balanced (ratio ~ 1, log ~ 0)
%   Cerulean [0.10 0.65 0.85] - Intrathyroidal conversion dominant (positive)
%   With clim [-clim_val, clim_val] the first row (magenta) maps to the most
%   negative ratio. (Until 2026-11-27 this help text had the two swapped; the
%   plots were always drawn this way.)
%
% See also: add_beta_ratio_colorbar, plot_tissue_phase_magnitude_relationships

%% Build 256-entry diverging colormap
c_dom1   = [0.80 0.15 0.45];   % Magenta  (extrathyroidal dominates, ratio < 0)
c_center = [0.90 0.90 0.90];   % Light Grey (balanced)
c_dom2   = [0.10 0.65 0.85];   % Cerulean (intrathyroidal dominates, ratio > 0)
n_cmap = 256;
cmap_half1 = interp1([0 1], [c_dom1; c_center], linspace(0, 1, n_cmap/2));
cmap_half2 = interp1([0 1], [c_center; c_dom2], linspace(0, 1, n_cmap/2));
cmap = [cmap_half1; cmap_half2];

%% Compute log10 ratio
beta_ratio = log10(beta_intra ./ beta_extra);

%% Symmetric color limits from valid points
clim_val = max(abs(beta_ratio(valid_idx)));

end
