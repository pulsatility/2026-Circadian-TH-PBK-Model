function fig = generate_figure_s5(results, varargin)
% GENERATE_FIGURE_S5 Figure S5 -- the frequency response at the
% high-EXTRATHYROIDAL conversion tier.
%
% Figure 10's layout drawn from the high-extrathyroidal Monte Carlo sample
% instead of the balanced one. Figure S4 is the same layout at the
% high-intrathyroidal tier. The three together are the argument that the
% conversion route changes what a tissue sees while leaving plasma nearly
% unchanged, so they must be laid out identically -- any visible difference
% between them is then attributable to the route rather than to the panels.
%
% Everything about the composite is documented on generate_figure_10, which
% draws it: 6x2, columns are species, rows descend plasma / RB tissue / liver
% in magnitude-then-phase pairs, two traces per panel (the whole THBP binding
% pool against none of it).
%
% PHASE IS NOT COMPARABLE WITH FIGURE 9 OR S4. Each tier is a different Monte
% Carlo sample carrying its own input phase alpha, and phase is reported
% relative to TSH (alpha included). Magnitude is percent of each scenario's own
% steady state and compares freely across the three. Read the phase rows for
% the SHAPE of the roll-off, never for absolute lag between figures.
%
% Syntax:
%   fig = generate_figure_s5(results)
%   fig = generate_figure_s5(results, 'OutputFolder', 'my_outputs')
%   generate_figure_s5('figure_6_simulation.mat')
%
% Inputs:
%   results - Monte Carlo results structure OR filename of .mat file
%             (typically the Figure 6 simulation data)
%
% Optional Name-Value Pairs:
%   'OutputFolder' - Output folder (default: 'outputs'); a 'figure_s5/'
%                    subfolder is created within it
%   'CloseFigures' - Close the figure after saving (default: false)
%
% Outputs:
%   fig - Figure handle
%
% Saved files (OutputFolder/figure_s5/):
%   - Figure_S5.fig / .png        (600 dpi raster)
%   - figure_s5_metrics.csv       DC gain, corner frequency, equivalent time
%                                 constant, circadian magnitude/phase
%
% See also: generate_figure_10, generate_figure_s4, reproduce_paper,
%           select_tier_samples

p = inputParser;
addRequired(p, 'results');
addParameter(p, 'OutputFolder', 'outputs', @ischar);
addParameter(p, 'CloseFigures', false, @islogical);
parse(p, results, varargin{:});

fig = generate_figure_10(results, ...
    'Tier',         'extra', ...
    'FigureName',   'Figure_S5', ...
    'OutputFolder', p.Results.OutputFolder, ...
    'CloseFigures', p.Results.CloseFigures);

end
