function T = analyze_tissue_rhythm_tier_sweep(varargin)
% ANALYZE_TISSUE_RHYTHM_TIER_SWEEP Which tissue, flow, volume and binding
% parameters move tissue T3 rhythm relative to plasma fT3, in each of the
% paper's three conversion scenarios?
%
% Takes the representative IC-dominant, balanced and EC-dominant Monte Carlo
% samples (select_tier_samples on data/paper/figure_6_simulation.mat, as
% Figures 10, S4, S5 do), scales one parameter at a time x0.5 and x2,
% re-solves the steady state, rebuilds that sample's input with
% create_B_matrix and reads the linear response at 1/day.
%   ratio = tissue T3 % amplitude / plasma fT3B % amplitude
%   lag   = hours tissue T3 peaks after fT3B (negative = before)
% Beta is a fold of each process's own steady-state flux, so scaling a rate
% constant also scales that process's absolute oscillation.
%
% LIVER TIMING TEST ('LiverShift', true). Does blood drive liver T3, or liver
% drive blood? In the EC-dominant sample, shifts only the liver's conversion
% phase by +6 and -6 h and reports where plasma fT3 and liver T3 peak, with
% default liver T3 efflux (k31) and with it slowed 100x. Runs instead of the
% sweep.
%
% Syntax:
%   T = analyze_tissue_rhythm_tier_sweep()                    % seconds
%   T = analyze_tissue_rhythm_tier_sweep('LiverShift', true)  % seconds
%
% Output:
%   T - table. The sweep also writes it to
%       outputs/exploratory/tissue_rhythm_sweep/tier_parameter_sweep.csv;
%       the liver timing test writes nothing.
%
% See also: analyze_tissue_rhythm_kinetics, select_tier_samples, create_B_matrix

p = inputParser;
addParameter(p, 'LiverShift', false, @islogical);
parse(p, varargin{:});

repo_root = fileparts(fileparts(fileparts(fileparts(mfilename('fullpath')))));
tiers = load_tier_inputs(fullfile(repo_root, 'data', 'paper', 'figure_6_simulation.mat'));
[p0, y0] = initialize_pbk_model();

if p.Results.LiverShift
    T = liver_shift_test(p0, y0, tiers(3));
    return;
end

T = parameter_sweep(p0, y0, tiers);
out_dir = fullfile(repo_root, 'outputs', 'exploratory', 'tissue_rhythm_sweep');
if ~exist(out_dir, 'dir'), mkdir(out_dir); end
writetable(T, fullfile(out_dir, 'tier_parameter_sweep.csv'));
end

function T = parameter_sweep(p0, y0, tiers)
% One row per scenario x parameter x scale.
cases = {
 'baseline',          {}
 'T4 uptake RB k21',  {'k21'}
 'T4 uptake L k25',   {'k25'}
 'T3 uptake RB k23',  {'k23'}
 'T3 uptake L k27',   {'k27'}
 'Conversion RB k24', {'k24'}
 'Conversion L k26',  {'k26'}
 'T4 efflux RB k28',  {'k28'}
 'T4 efflux L k30',   {'k30'}
 'T3 efflux RB k29',  {'k29'}
 'T3 efflux L k31',   {'k31'}
 'T4 metab RB k32',   {'k32'}
 'T4 metab L k34',    {'k34'}
 'T3 metab RB k33',   {'k33'}
 'T3 metab L k35',    {'k35'}
 'Perfusion QRB',     {'QRB'}
 'Perfusion QL',      {'QL'}
 'Cardiac output',    {'QC', 'QT', 'QRB', 'QL'}
 'Tissue vol RB VRBT', {'VRBT'}
 'Tissue vol L VLT',  {'VLT'}
 'TBG total',         {'TBGtot'}
 'TTR total',         {'TTRtot'}
 'ALB total',         {'ALBtot'}};
regional_only = {'QRB', 'QL'};   % keep QC = QT + QRB + QL when one region changes

rows = cell(1, numel(tiers));    % one block per scenario, joined at the end
for c = 1:size(cases, 1)
    scales = [0.5 2];  if c == 1, scales = 1; end
    for s = scales
        param = p0;  names = cases{c, 2};
        for j = 1:numel(names), param.(names{j}) = param.(names{j}) * s; end
        if isscalar(names) && ismember(names{1}, regional_only)
            param.QC = param.QT + param.QRB + param.QL;
        end
        % The steady state does not depend on the scenario, so solve it once.
        [A, C, D, ss_out, ~, y] = setup_state_space_matrices(param, y0);
        for t = 1:numel(tiers)
            H = circadian_response(A, C, D, ss_out, y, param, tiers(t));
            % C rows: 2 fT3B, 8 T3RBT, 10 T3LT
            zRB = H(8)/H(2);  zL = H(10)/H(2);
            rows{t}(end+1, :) = {tiers(t).name, cases{c, 1}, s, ...
                abs(zRB), lag_hours(zRB), abs(zL), lag_hours(zL), ...
                100*abs(H(2)), 100*abs(H(8)), 100*abs(H(10))};
        end
    end
end
T = cell2table(vertcat(rows{:}), 'VariableNames', {'Scenario', 'Parameter', 'Scale', ...
    'RB_ratio', 'RB_lag_h', 'L_ratio', 'L_lag_h', 'fT3B_pct', 'T3RB_pct', 'T3L_pct'});
disp(T);
end

function T = liver_shift_test(p0, y0, tier)
% Peak times are hours relative to TSH; + means earlier.
DEG_PER_HOUR = 15;
out = {};
for k31_scale = [1 0.01]
    param = p0;  param.k31 = param.k31 * k31_scale;
    [A, C, D, ss_out, ~, y] = setup_state_space_matrices(param, y0);
    for shift_h = [0 6 -6]
        shifted = tier;
        shifted.alpha_T3_liver = tier.alpha_T3_liver + shift_h*DEG_PER_HOUR;
        shifted.alpha_T4_liver = shifted.alpha_T3_liver - 180;  % T4 is used as T3 is made
        H = circadian_response(A, C, D, ss_out, y, param, shifted);
        out(end+1, :) = {k31_scale, shift_h, shifted.alpha_T3_liver/DEG_PER_HOUR, ...
            -lag_hours(H(2)), -lag_hours(H(10))}; %#ok<AGROW>
    end
end
T = cell2table(out, 'VariableNames', {'k31_scale', 'Liver_shift_h', ...
    'Liver_DIO_peak_h', 'fT3B_peak_h', 'Liver_T3_peak_h'});
disp(T);
end

function tiers = load_tier_inputs(data_file)
% Circadian inputs (beta folds, alpha phases) of the three scenario samples.
raw = load_monte_carlo_results(data_file);
phase_folded = load_monte_carlo_results(data_file, 'ApplyPhaseMod', true);
[i_intra, i_balanced, i_extra] = select_tier_samples(phase_folded);
names = {'IC-dominant', 'Balanced', 'EC-dominant'};
samples = [i_intra, i_balanced, i_extra];
amp = raw.inputs.amplitudes;  ph = raw.inputs.phases;
for t = 3:-1:1
    i = samples(t);
    beta = [amp.beta_T4_to_T3_intrathyroidal_fold(i), amp.beta_T4_de_novo_synthesis_fold(i), ...
            amp.beta_T3_de_novo_synthesis_fold(i), amp.beta_T4_to_T3_RB_fold(i), ...
            amp.beta_T4_to_T3_liver_fold(i)];
    % Fold of 1 or more would make a rate negative; rescale all five together.
    if max(abs(beta)) > 0.9999, beta = beta * 0.9999/max(abs(beta)); end
    tiers(t) = struct('name', names{t}, 'beta', beta, ...
        'alpha_T3_dn', ph.alpha_T3_de_novo_synthesis(i), ...
        'alpha_T4_dn', ph.alpha_T4_de_novo_synthesis(i), ...
        'alpha_T3_intra', ph.alpha_T3_intrathyroidal(i), ...
        'alpha_T4_intra', ph.alpha_T4_intrathyroidal(i), ...
        'alpha_T3_RB', ph.alpha_T3_RB(i), 'alpha_T4_RB', ph.alpha_T4_RB(i), ...
        'alpha_T3_liver', ph.alpha_T3_liver(i), 'alpha_T4_liver', ph.alpha_T4_liver(i));
end
end

function H = circadian_response(A, C, D, ss_out, y, param, tier)
% Output phasors at 1/day, as a fraction of each output's steady state.
b = num2cell(tier.beta);
B = create_B_matrix(y, param, b{:}, tier.alpha_T3_dn, tier.alpha_T4_dn, ...
    tier.alpha_T3_intra, tier.alpha_T4_intra, tier.alpha_T3_RB, tier.alpha_T4_RB, ...
    tier.alpha_T3_liver, tier.alpha_T4_liver);
H = squeeze(freqresp(ss(A, B, C, D), 2*pi/86400)) ./ ss_out(:);
end

function h = lag_hours(z)
% Phase lag in hours, in [-12, 12); positive = later.
h = mod(-angle(z)*24/(2*pi) + 12, 24) - 12;
end
