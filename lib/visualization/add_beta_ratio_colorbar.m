function cb = add_beta_ratio_colorbar(fig, results, bounds, beta_extra_field, cfg, varargin)
% ADD_BETA_RATIO_COLORBAR One horizontal log10(beta_IC / beta_EC) colorbar,
% centred along the bottom of a composite figure (Figures 7, 8, S2).
%
% Placed in INCHES, not figure fractions: the bar sits 'BarBottom' inches
% above the figure's bottom edge whatever the figure's height, so the strip
% the caller reserves below its tiledlayout (see 'StripHeight') is the same
% physical size in every figure that uses it. Replaces three copies of a
% local add_shared_colorbar that used normalized positions tuned per figure.
%
% Syntax:
%   cb = add_beta_ratio_colorbar(fig, results, bounds, beta_extra_field, cfg)
%
% Options:
%   'Width'     - bar width, inches (default 2.5)
%   'BarBottom' - bar bottom above the figure edge, inches (default 0.40);
%                 tick labels and the label hang below it in ~0.36 in
%   'BarHeight' - inches (default 0.10)
%
% The colour scale is the one the scatter panels use: beta_ratio_colormap
% over the samples passing the fT3B phase and PAR bounds.
%
% See also: beta_ratio_colormap, generate_figure_7, generate_figure_8,
%           generate_figure_s2

p = inputParser;
addParameter(p, 'Width', 2.5, @isnumeric);
addParameter(p, 'BarBottom', 0.40, @isnumeric);
addParameter(p, 'BarHeight', 0.10, @isnumeric);
parse(p, varargin{:});

if isfield(results, 'mc_params')
    amps = results.mc_params.amplitudes;
else
    amps = results.inputs.amplitudes;
end
beta_intra = amps.beta_T4_to_T3_intrathyroidal_fold;
beta_extra = amps.(beta_extra_field);
fT3B_phase = results.outputs.phase_change.fT3B;
PAR_blood  = results.outputs.percentage_change.fT3B ./ results.outputs.percentage_change.fT4B;
valid_idx = (fT3B_phase >= bounds.fT3B_phase_min & fT3B_phase <= bounds.fT3B_phase_max) & ...
            (PAR_blood  >= bounds.ratio_min      & PAR_blood  <= bounds.ratio_max);
[cmap, ~, clim_val] = beta_ratio_colormap(beta_intra, beta_extra, valid_idx);

set(fig, 'Units', 'inches');
fpos = get(fig, 'Position');
W = fpos(3);
w = p.Results.Width;
x0 = (W - w) / 2;
bar_pos = [x0, p.Results.BarBottom, w, p.Results.BarHeight];

% Hidden carrier axes for the colormap. A 'southoutside' colorbar hangs below
% a parent of real height with its ticks underneath; the bar is then pinned.
cb_ax = axes('Parent', fig, 'Units', 'inches', ...
    'Position', [x0, bar_pos(2) + bar_pos(4) + 0.02, w, 0.2]);
h_img = imagesc(cb_ax, [-clim_val clim_val], [0 1], linspace(-clim_val, clim_val, 256));
colormap(cb_ax, cmap);
clim(cb_ax, [-clim_val clim_val]);
cb_ax.Visible = 'off';
h_img.Visible = 'off';

cb = colorbar(cb_ax, 'Location', 'southoutside');
cb.Label.String = 'log_{10}(\beta_{IC} / \beta_{EC})';
cb.Label.Interpreter = 'tex';
cb.FontName = cfg.visualization.font.family;
cb.FontSize = cfg.visualization.font.tick_size;
cb.LineWidth = cfg.visualization.line_width;
cb.Ticks = -floor(clim_val) : 1 : floor(clim_val);

cb.Units = 'inches';
for attempt = 1:5
    cb.Position = bar_pos;
    drawnow;
    if max(abs(cb.Position - bar_pos)) < 1e-3, break; end
end
end
