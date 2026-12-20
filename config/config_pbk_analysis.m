function config = config_pbk_analysis()
% CONFIG_PBK_ANALYSIS Centralized configuration for PBK Bode analysis
%
% Returns a struct with all settings for the PBK analysis workflow.
% This complements config_compass_plot.m (plot-specific settings).
%
% Output:
%   config - Struct with analysis configuration
%
% Example:
%   cfg = config_pbk_analysis();
%   main_folder = cfg.output.main_folder;
%
% See also: config_compass_plot

%% Output Settings
config.output.main_folder = 'outputs/figure_2_compass';

%% Compartment Configuration
config.compartments.names = {
    'fT4B/fT3B', ...
    'fT4T/fT3T', ...
    'Total T4/T3 in plasma', ...
    'T4RBT/T3RBT', ...
    'T4LT/T3LT', ...
    'fT4RB/fT3RB', ...
    'fT4L/fT3L', ...
    'Total T4/T3 in Thyroid blood', ...
    'Total T4/T3 in RB blood', ...
    'Total T4/T3 in Liver blood'
};

%% Parameter Categories
config.parameters.categories = {
    'THBP', ...
    'Metabolism', ...
    'Conversion', ...
    'Thyroidal Synthesis', ...
    'Influx', ...
    'Efflux'
};

% Color scheme for parameter categories
config.parameters.colors = [
    1.0 0.0 0.0;    % Red - THBP
    0.0 1.0 0.0;    % Green - Metabolism
    0.0 0.0 1.0;    % Blue - Conversion
    0.5 0.5 0.0;    % Yellow - Thyroidal Synthesis
    0.5 0.0 0.5;    % Magenta - Influx
    0.0 0.5 0.5     % Cyan - Efflux
];

%% Subplot Layout
config.layout.row_total = 5;
config.layout.col_total = 4;

%% Scatter Plot Settings
config.scatter.xlim = [-190, 190];
config.scatter.ylim = [0.01, 1200];
config.scatter.xlabel = '{\itfT4\rm{}}-{\itfT3\rm{}} Phase Difference (degree)';
config.scatter.ylabel = '{\itfT3\rm{}}:{\itfT4\rm{}} %Mag Ratio';
config.scatter.y_scale = 'log';

%% Bode Analysis Settings
config.bode.circadian_frequency = (2*pi)/(3600*24);  % rad/s (24h period)
config.bode.amplitude_range = 1;  % Default A_range

%% Font Settings (Global defaults)
% Publication print-size standard: fonts are in POINTS at the panel's final
% physical size (~88 mm single column).
config.fonts.axis_label_size = 8;
config.fonts.tick_label_size = 8;
config.fonts.legend_size = 8;
config.fonts.legend_token_size = [8, 8];
config.fonts.name = 'Arial';   % sans-serif, as npj asks

%% Visualization Settings (Global - Single Source of Truth for ALL paper figures)
% IMPORTANT: All figure-specific config files (config_*.m) and plotting
% functions should inherit from these settings to ensure consistency.
% To change fonts/colors across all figures, update values here only.

% Font and size settings. Target journal: npj Systems Biology and Applications
% (https://www.nature.com/npjsba/for-authors-and-referees/submission-guidelines).
% Its figure rules apply at acceptance: final files at >= 300 dpi (TIFF, PNG,
% PDF or EPS), a sans-serif typeface, a white background, no red/green pairs.
% It sets no figure size, so the paper keeps its own: 6.93 in wide, at most
% 8.75 in tall (one page with its caption), all text 8 pt Arial.
% Every paper figure is drawn at its FINAL size, 6.93 in wide (the width it is
% placed at in the manuscript), so these point sizes are the printed sizes.
% ALL text is 8 pt -- ticks, axis labels, titles, legends -- enforced on the
% finished figure by apply_figure_typography. Panel letters are 10 pt bold,
% placed by place_panel_letters.
config.visualization.font.family = 'Arial';
config.visualization.font.label_size = 8;     % Axis labels
config.visualization.font.tick_size = 8;      % Tick labels
config.visualization.font.title_size = 8;     % Titles (same size, regular weight)
config.visualization.font.panel_letter_size = 10;  % Composite panel letters (bold, A/B/C...)
config.visualization.figure_width_in = 6.93;      % final printed width, all paper figures
config.visualization.figure_max_height_in = 8.75; % one page with its caption

% Color settings (standardized palette)
config.visualization.colors.labels = [0 0 0];         % Black (axis & tick labels)
config.visualization.colors.grid = [0.8 0.8 0.8];     % Light gray (grid lines)
config.visualization.colors.boundary = [0.5 0.5 0.5]; % Medium gray (boundaries)
% fT4 inside / outside the Figure 4 fT4B range (the paper's blue / green)
config.visualization.colors.fig4_within  = [0.00 0.27 0.60];   % Royal blue
config.visualization.colors.fig4_outside = [0.13 0.55 0.13];   % Forest green
% Which process makes the fT3 rhythm (Figures 5D, 6D). Since 2026-11-19 a
% family used nowhere else in Figures 4-6 (was grey / orange / dark red, which
% read as 4B's grey and 4A's orange); blue and green are kept out because they
% mean inside / outside the Figure 4 fT4B range.
config.visualization.colors.source.DNS = [0.55 0.35 0.20];     % Brown: thyroid synthesis
config.visualization.colors.source.IC  = [0.80 0.25 0.60];     % Magenta: intrathyroidal conversion
config.visualization.colors.source.EC  = [0.55 0.55 0.15];     % Olive: extrathyroidal conversion
% PAR shading (purple = PAR 1/3 -> grey = 1 -> teal = 3), same end colours
% as the two-colour PAR split in config_phase_relationship
config.visualization.colors.PAR_low  = [0.50 0.20 0.60];
config.visualization.colors.PAR_mid  = [0.80 0.80 0.80];
config.visualization.colors.PAR_high = [0.10 0.60 0.45];

% Line settings (points, at final print size)
config.visualization.line_width = 1;

% Marker settings (sizes for dense '.' scatter clouds, at ~88 mm panel width)
config.visualization.markers.size_default = 4;        % Standard scatter size (small for dense clouds)
config.visualization.markers.size_small = 2;          % Background/invalid points
config.visualization.markers.size_large = 18;         % Legend markers
config.visualization.markers.style_scatter = '.';     % Dot for dense data
config.visualization.markers.style_plot = 'o';        % Circle for sparse data

% Export settings (publication print-size standard, screen-independent)
% Each panel is exported at its FINAL physical size in inches, so what you see
% is what prints/pastes. To inspect on screen, zoom the figure WINDOW (view
% only) -- do NOT enlarge the figure.
% width_in is the per-PANEL width. In a 2-column figure each panel occupies a
% single column (~88 mm = 3.46 in), even though the assembled figure is
% double-column. Paste into PowerPoint at 100%; do not drag-resize.
config.visualization.export.width_in = 3.46;   % Single-column panel width (88 mm, Nature)
config.visualization.export.dpi = 600;        % Raster resolution for PNG export
% Aspect = height / width, by panel type
config.visualization.export.aspect.square = 1.0;       % Polar / compass panels (1:1)
config.visualization.export.aspect.landscape = 0.75;   % Scatter / 2D / histogram panels (4:3)

%% Monte Carlo progress reporting
% Sample count and seed are arguments of run_monte_carlo, not settings here.
config.randomization.print_interval = 100;    % Print progress every N samples

end
