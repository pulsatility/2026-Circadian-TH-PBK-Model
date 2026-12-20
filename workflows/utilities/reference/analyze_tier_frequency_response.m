function fig = analyze_tier_frequency_response(results, varargin)
% ANALYZE_TIER_FREQUENCY_RESPONSE Figure 10's layout at a chosen conversion tier.
%
% NOT A PAPER FIGURE, but the paper figures exist: the intra and extra tiers
% ARE Figures S4 and S5 (generate_figure_s4 / generate_figure_s5), and the
% balanced tier is Figure 10. Use those for anything that goes in the
% manuscript. This stays for exploratory runs -- it writes to a neutral
% tier_frequency_response_<tier>/ folder under a name that claims no figure
% number, so a scratch render cannot be mistaken for a submitted one.
%
% WHAT IT SHOWS. Twelve panels: columns are species (T4 left, T3 right), rows
% descend plasma magnitude, plasma phase, RB tissue magnitude, RB tissue phase,
% liver magnitude, liver phase. Two traces per panel -- the whole THBP binding
% pool against none of it. Identical to Figure 10 in every respect except which
% conversion tier's sample is drawn, which is what makes the three comparable:
% any difference between them is attributable to the conversion route rather
% than to how the panel was laid out.
%
% WHAT IT IS FOR. The tiers are defined by the ratio of intrathyroidal to
% peripheral conversion amplitude (see select_tier_samples). The finding
% Figures S4/9/S5 carry is that RB tissue T3 circadian magnitude spans
% 1.16/3.29/3.64 % across intrathyroidal/balanced/extrathyroidal, a 3.1-fold
% range that is invisible in plasma (5.56/5.61/5.52 %) -- plasma is not a proxy
% for tissue exposure. T4 by contrast is route-invariant (corner
% 0.0178/0.0177/0.0179 /day, circadian magnitude 3.18/3.15/3.13 %). Both are
% readable off the metrics CSVs this writes.
%
% Values verified 2026-09-08 against samples MC 424434/356442/424516. Figures
% generated before that date may differ: select_tier_samples was resolving its
% ODE cache against the working directory, so running it from this folder chose
% different samples than running it from workflows/.
%
% PHASE IS NOT COMPARABLE BETWEEN TIERS. Each tier is a different Monte Carlo
% sample carrying a different input phase alpha, and phase is reported relative
% to TSH (including alpha). Magnitude is percent of each scenario's own steady
% state and compares freely. Read the phase rows for the SHAPE of the roll-off
% across tiers, never for absolute lag.
%
% Syntax:
%   fig = analyze_tier_frequency_response(results, 'Tier', 'intra')
%   analyze_tier_frequency_response('figure_6_simulation.mat', 'Tier', 'extra')
%
% Inputs:
%   results - Monte Carlo results structure OR filename of .mat file
%             (typically the Figure 6 simulation data)
%
% Optional Name-Value Pairs:
%   'Tier'         - 'intra' (high intrathyroidal), 'balanced', or 'extra'
%                    (high extrathyroidal). Default 'intra'. Note 'balanced'
%                    reproduces Figure 10 itself -- use generate_figure_10 for
%                    the paper figure rather than this.
%   'OutputFolder' - Default 'outputs/exploratory' (not a paper figure); a
%                    tier-named subfolder is created.
%   'CloseFigures' - Close the figure after saving (default: false)
%
% Saved files (OutputFolder/tier_frequency_response_<tier>/):
%   - Tier_frequency_response_<tier>.fig / .png
%   - tier_frequency_response_<tier>_metrics.csv
%
% See also: generate_figure_10, select_tier_samples,
%           regenerate_tier_frequency_response, analyze_thbp_scenario_blocks

p = inputParser;
addRequired(p, 'results');
addParameter(p, 'Tier', 'intra', ...
    @(s) any(strcmpi(s, {'intra','balanced','extra'})));
addParameter(p, 'OutputFolder', fullfile('outputs', 'exploratory'), @ischar);
addParameter(p, 'CloseFigures', false, @islogical);
parse(p, results, varargin{:});

tier = lower(p.Results.Tier);

% Delegate to the figure function, overriding the name so nothing this writes
% claims to be a paper figure. generate_figure_10 derives its output folder and
% CSV name from FigureName, so one override renames all three.
fig = generate_figure_10(results, ...
    'Tier',         tier, ...
    'FigureName',   ['Tier_frequency_response_' tier], ...
    'OutputFolder', p.Results.OutputFolder, ...
    'CloseFigures', p.Results.CloseFigures);

end
