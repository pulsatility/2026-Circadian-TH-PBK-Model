function export_figure_publication(fig_handle, filepath, varargin)
% EXPORT_FIGURE_PUBLICATION Save a figure at a fixed physical size for publication
%
% Locks the figure to a physical size (inches) defined centrally in
% config_pbk_analysis.m, then exports. Because the size is set in inches
% rather than screen pixels, maximizing the on-screen window has NO effect
% on the exported result or on the apparent font sizes -- fonts stay at
% their point size relative to the figure's physical dimensions.
%
% This is the single source of truth for figure export sizing. Use it from
% any figure-generation script instead of bare saveas/exportgraphics so all
% figures share one consistent, publication-ready shape and resolution.
%
% Inputs:
%   fig_handle - Figure handle to export (or [] to skip silently)
%   filepath   - Base filepath WITHOUT extension
%
% Name-value options:
%   'PanelType' - 'square' (polar/compass, 1:1) or 'landscape'
%                 (scatter/2D/histogram, 4:3). Default: 'landscape'.
%   'Format'    - 'fig', 'png', or 'both'. Default: 'both'.
%   'WidthIn'   - Override the physical width (inches). Default: from config.
%
% Output:
%   None (creates file(s) on disk; directory created if needed)
%
% Example:
%   export_figure_publication(fig4c, 'outputs/figure_4/Figure_4c', ...
%       'PanelType', 'square', 'Format', 'both');
%
% See also: config_pbk_analysis, save_figure_with_pdf, exportgraphics

if isempty(fig_handle)
    fprintf('Skipped: %s (no figure)\n', filepath);
    return;
end

% Parse options
p = inputParser;
addParameter(p, 'PanelType', 'landscape', @(x) ismember(x, {'square', 'landscape'}));
addParameter(p, 'Format', 'both', @(x) ismember(x, {'fig', 'png', 'both'}));
addParameter(p, 'WidthIn', [], @(x) isempty(x) || (isnumeric(x) && isscalar(x) && x > 0));
parse(p, varargin{:});

% Pull export settings from the global config (single source of truth)
cfg = config_pbk_analysis();
exp_cfg = cfg.visualization.export;

if isempty(p.Results.WidthIn)
    width_in = exp_cfg.width_in;
else
    width_in = p.Results.WidthIn;
end

switch p.Results.PanelType
    case 'square'
        aspect = exp_cfg.aspect.square;
    case 'landscape'
        aspect = exp_cfg.aspect.landscape;
end
height_in = width_in * aspect;

% Lock the figure to a physical size in inches (screen-independent).
% Setting PaperPosition to match keeps any saveas/print path consistent too.
set(fig_handle, 'Units', 'inches');
pos = get(fig_handle, 'Position');
set(fig_handle, 'Position', [pos(1) pos(2) width_in height_in]);
set(fig_handle, 'PaperUnits', 'inches', ...
                'PaperPosition', [0 0 width_in height_in], ...
                'PaperSize', [width_in height_in]);

% Ensure the output directory exists
[folder, ~, ~] = fileparts(filepath);
if ~isempty(folder) && ~exist(folder, 'dir')
    mkdir(folder);
end

% Export in the requested format(s)
try
    if ismember(p.Results.Format, {'fig', 'both'})
        savefig(fig_handle, [filepath '.fig']);
        fprintf('Saved: %s.fig\n', filepath);
    end
    if ismember(p.Results.Format, {'png', 'both'})
        % exportgraphics honors the figure's physical size and the given
        % resolution, keeping fonts locked to their point size.
        exportgraphics(fig_handle, [filepath '.png'], 'Resolution', exp_cfg.dpi);
        fprintf('Saved: %s.png (%d dpi)\n', filepath, exp_cfg.dpi);
    end
catch ME
    error('Failed to export figure to: %s\nError: %s', filepath, ME.message);
end

end
