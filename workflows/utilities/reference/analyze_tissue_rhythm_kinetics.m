function [T, E, R] = analyze_tissue_rhythm_kinetics(varargin)
% ANALYZE_TISSUE_RHYTHM_KINETICS What sets how much a tissue damps and delays
% the plasma free-hormone rhythm? Answer: the tissue's turnover time, which in
% the default parameter set is dominated by EFFLUX, not uptake or blood flow.
%
% THE QUESTION. With a thyroid-led rhythm (T4 synthesis for T4, intrathyroidal
% conversion for T3), tissue T4/T3 in RB and liver are damped and lag plasma
% fT4B/fT3B. The draft discussion attributed this to tissue perfusion. Is that
% right?
%
% PART 1 - ANALYTIC (instant). Each tissue compartment is one pool:
%     dT/dt = k_up*f_blood/V_t - fu*(k_eff/V_t + k_conv + k_met)*T
% Uptake only scales the input, so it changes neither the PERCENT amplitude nor
% the timing. The loss rate lambda = fu*(k_eff/V_t + k_conv + k_met) sets the
% time constant tau = 1/lambda, and with it
%     ratio = 1/sqrt(1 + (w*tau)^2),   lag = atan(w*tau)/w.
% Part 1 prints each term's share of lambda and the predicted ratio/lag.
%
% PART 2 - SENSITIVITY SWEEP (seconds, 'Sweep', true). Scales each candidate
% parameter x0.5 and x2, re-solves the steady state, and reads the full-model
% linear response at 1/day. Ratio = tissue %amp / plasma free %amp; lag = hours
% the tissue peaks after plasma free hormone.
%
% PART 3 - EC-LED INPUT (seconds, 'ECLed', true). Same idea, but the rhythm
% now starts inside the tissue: a 24 h oscillation in that tissue's own
% T4->T3 conversion (DIO; k24 in RB, k26 in liver), with the thyroid held
% constant. Read out tissue T3 against the conversion rhythm itself:
%     ratio = |H(w)| / |H(0)|  (share of the slow-limit response that
%             survives at 24 h; 1 = copied in full),
%     lag   = hours tissue T3 peaks after the conversion rate peaks,
%     gain  = % tissue T3 swing per % conversion swing, at 24 h.
% Also reports how much of the swing reaches plasma fT3. Shifting the DIO
% phase or amplitude needs no run: the response is linear, so tissue T3
% shifts and scales with it one for one.
%
% PART 4 - BOTH TISSUES TOGETHER (seconds, 'Routes', true). RB and liver
% conversion oscillate 100% at the same phase, as same_phase_extra does in the
% paper's EC scenarios. Splits each tissue's T3 supply into local conversion
% and uptake from blood, and gives each route's share of RB's T3 RHYTHM (its
% supply oscillation projected onto the total, so shares sum to 100%). No share
% is given for liver: most of its "blood" inflow is its own T3 coming back.
%
% Syntax:
%   analyze_tissue_rhythm_kinetics                 % Part 1 only
%   T = analyze_tissue_rhythm_kinetics('Sweep', true)
%   [~, E] = analyze_tissue_rhythm_kinetics('ECLed', true)
%   [~, ~, R] = analyze_tissue_rhythm_kinetics('Routes', true)
%
% Output:
%   T - table of Part 2 results (empty when Sweep is false)
%   E - table of Part 3 results (empty when ECLed is false)
%   R - table of Part 4 results (empty when Routes is false)
%
% Caveats: one parameter set (initialize_pbk_model defaults); linearised about
% steady state, like every other amplitude result in the paper; which loss term
% dominates is a PARAMETER fact (k_eff vs k_met), the uptake-does-not-matter
% result is STRUCTURAL.
%
% See also: setup_state_space_matrices, initialize_pbk_model

p = inputParser;
addParameter(p, 'Sweep', false, @islogical);
addParameter(p, 'ECLed', false, @islogical);
addParameter(p, 'Routes', false, @islogical);
parse(p, varargin{:});

[p0, y0] = initialize_pbk_model();
w = 2*pi/86400;
lagh = @(z) mod(-angle(z)*24/(2*pi), 24);

%% Part 1: analytic one-pool time constants
rows = {
 'T4 RB',    p0.fuT4RBT, p0.k28/p0.VRBT, p0.k24, p0.k32
 'T4 liver', p0.fuT4LT,  p0.k30/p0.VLT,  p0.k26, p0.k34
 'T3 RB',    p0.fuT3RBT, p0.k29/p0.VRBT, 0,      p0.k33
 'T3 liver', p0.fuT3LT,  p0.k31/p0.VLT,  0,      p0.k35};
fprintf('\nPART 1  one-pool prediction (default parameters)\n');
fprintf('%-9s | %%efflux %%conv %%metab | tau(h) | ratio   lag(h)\n', 'tissue');
for r = 1:size(rows, 1)
    [nm, fu, ef, cv, mt] = rows{r, :};
    lam = fu*(ef + cv + mt);  tau = 1/lam;
    fprintf('%-9s | %6.1f %6.1f %6.1f | %6.2f | %5.3f %6.2f\n', nm, ...
        100*fu*ef/lam, 100*fu*cv/lam, 100*fu*mt/lam, tau/3600, ...
        1/sqrt(1 + (w*tau)^2), atan(w*tau)/w/3600);
end

T = table();  E = table();  R = table();
if p.Results.ECLed, E = ec_led_sweep(p0, y0, w, lagh); end
if p.Results.Routes, R = both_tissue_routes(p0, y0, w, lagh); end
if ~p.Results.Sweep, return; end

%% Part 2: full-model sensitivity sweep
cases = {
 'baseline',                {}
 'Cardiac output (all Q)',  {'QC','QT','QRB','QL'}
 'Perfusion QRB',           {'QRB'}
 'Perfusion QL',            {'QL'}
 'T4 uptake RB k21',        {'k21'}
 'T4 efflux RB k28',        {'k28'}
 'T4 conv RB k24',          {'k24'}
 'T4 metab RB k32',         {'k32'}
 'T4 uptake L k25',         {'k25'}
 'T4 efflux L k30',         {'k30'}
 'T4 conv L k26',           {'k26'}
 'T4 metab L k34',          {'k34'}
 'T3 uptake RB k23',        {'k23'}
 'T3 efflux RB k29',        {'k29'}
 'T3 metab RB k33',         {'k33'}
 'T3 uptake L k27',         {'k27'}
 'T3 efflux L k31',         {'k31'}
 'T3 metab L k35',          {'k35'}};
regional_only = {'QRB', 'QL'};   % keep QC = QT + QRB + QL when one region changes

out = {};
for c = 1:size(cases, 1)
    scales = [0.5 2];  if c == 1, scales = 1; end
    for s = scales
        pp = p0;  nm = cases{c, 2};
        for j = 1:numel(nm), pp.(nm{j}) = pp.(nm{j}) * s; end
        if isscalar(nm) && ismember(nm{1}, regional_only)
            pp.QC = pp.QT + pp.QRB + pp.QL;
        end
        [A, C, D, ssl, ~, y] = setup_state_space_matrices(pp, y0);
        n = numel(y);
        B4 = zeros(n, 1);  B4(12) = pp.k20/pp.VTB;                        % T4 synthesis
        B3 = zeros(n, 1);  B3(12) = -pp.k22/pp.VTB;  B3(16) = pp.k22/pp.VTB; % IC conversion
        H4 = squeeze(freqresp(ss(A, B4, C, D), w)) ./ ssl(:);
        H3 = squeeze(freqresp(ss(A, B3, C, D), w)) ./ ssl(:);
        % C rows: 1 fT4B, 2 fT3B, 7 T4RBT, 8 T3RBT, 9 T4LT, 10 T3LT
        z = [H4(7)/H4(1), H4(9)/H4(1), H3(8)/H3(2), H3(10)/H3(2)];
        out(end+1, :) = {cases{c, 1}, s, abs(z(1)), lagh(z(1)), abs(z(2)), lagh(z(2)), ...
                         abs(z(3)), lagh(z(3)), abs(z(4)), lagh(z(4))}; %#ok<AGROW>
    end
end
T = cell2table(out, 'VariableNames', {'Parameter', 'Scale', ...
    'T4_RB_ratio', 'T4_RB_lag_h', 'T4_L_ratio', 'T4_L_lag_h', ...
    'T3_RB_ratio', 'T3_RB_lag_h', 'T3_L_ratio', 'T3_L_lag_h'});
fprintf('\nPART 2  full-model sweep (thyroid-led input, 1/day)\n');
disp(T);
end

function E = ec_led_sweep(p0, y0, w, lagh)
% Part 3: tissue T3 driven by its own conversion rhythm (thyroid constant).
cases = {
 'baseline',                {}
 'Cardiac output (all Q)',  {'QC','QT','QRB','QL'}
 'Perfusion QRB',           {'QRB'}
 'Perfusion QL',            {'QL'}
 'T3 uptake RB k23',        {'k23'}
 'T3 efflux RB k29',        {'k29'}
 'T3 metab RB k33',         {'k33'}
 'T3 uptake L k27',         {'k27'}
 'T3 efflux L k31',         {'k31'}
 'T3 metab L k35',          {'k35'}
 'Conversion RB k24',       {'k24'}
 'Conversion L k26',        {'k26'}};
regional_only = {'QRB', 'QL'};
% State indices: 34 T4RBT, 35 T3RBT, 44 T4LT, 45 T3LT. C rows: 2 fT3B, 8 T3RBT, 10 T3LT.
out = {};
for c = 1:size(cases, 1)
    scales = [0.5 2];  if c == 1, scales = 1; end
    for s = scales
        pp = p0;  nm = cases{c, 2};
        for j = 1:numel(nm), pp.(nm{j}) = pp.(nm{j}) * s; end
        if isscalar(nm) && ismember(nm{1}, regional_only)
            pp.QC = pp.QT + pp.QRB + pp.QL;
        end
        [A, C, D, ssl, ~, y] = setup_state_space_matrices(pp, y0);
        n = numel(y);
        % Unit fractional modulation of each tissue's conversion rate:
        % u = 1 means conversion is 100% above its steady-state flux.
        rRB = pp.k24*pp.fuT4RBT*y(34);  rL = pp.k26*pp.fuT4LT*y(44);
        BRB = zeros(n, 1);  BRB(34) = -rRB;  BRB(35) = rRB;
        BL  = zeros(n, 1);  BL(44)  = -rL;   BL(45)  = rL;
        sysRB = ss(A, BRB, C, D);  sysL = ss(A, BL, C, D);
        HRB = squeeze(freqresp(sysRB, w)) ./ ssl(:);  HRB0 = dcgain(sysRB) ./ ssl(:);
        HL  = squeeze(freqresp(sysL,  w)) ./ ssl(:);  HL0  = dcgain(sysL)  ./ ssl(:);
        zRB = HRB(8);  zL = HL(10);
        out(end+1, :) = {cases{c, 1}, s, ...
            abs(zRB)/abs(HRB0(8)), lagh(zRB), 100*abs(zRB), 100*abs(HRB(2)), lagh(HRB(2)), ...
            abs(zL)/abs(HL0(10)),  lagh(zL),  100*abs(zL),  100*abs(HL(2)),  lagh(HL(2))}; %#ok<AGROW>
    end
end
E = cell2table(out, 'VariableNames', {'Parameter', 'Scale', ...
    'RB_ratio', 'RB_lag_h', 'RB_gain_pct', 'RB_to_fT3B_pct', 'RB_to_fT3B_lag_h', ...
    'L_ratio', 'L_lag_h', 'L_gain_pct', 'L_to_fT3B_pct', 'L_to_fT3B_lag_h'});
fprintf('\nPART 3  EC-led input: tissue T3 vs its own conversion rhythm (1/day)\n');
fprintf('gain = %% tissue T3 swing per 100%% conversion swing; *_to_fT3B = same for plasma fT3\n');
disp(E);
end

function R = both_tissue_routes(p0, y0, w, lagh)
% Part 4: where each tissue's T3 rhythm comes from, conversion-led.
[A, ~, ~, ~, ~, y] = setup_state_space_matrices(p0, y0);
n = numel(y);
% State indices: 5 fT3B, 27 fT3RB, 34 T4RBT, 35 T3RBT, 40 fT3L, 44 T4LT, 45 T3LT.
convRB = p0.k24*p0.fuT4RBT*y(34);  convL = p0.k26*p0.fuT4LT*y(44);
supplyRB = p0.k23*y(27)/p0.VRBT + convRB;   % steady T3 supply: uptake + conversion
supplyL  = p0.k27*y(40)/p0.VLT  + convL;
BRB = zeros(n, 1);  BRB(34) = -convRB;  BRB(35) = convRB;
BL  = zeros(n, 1);  BL(44)  = -convL;   BL(45)  = convL;
states = @(B) squeeze(freqresp(ss(A, B, eye(n), 0), w));
xRB = states(BRB);  xL = states(BL);
drives = {'RB only', xRB, [1 0]; 'Liver only', xL, [0 1]; 'Both', xRB + xL, [1 1]};
out = {};
for c = 1:size(drives, 1)
    [name, x, u] = drives{c, :};
    RBlocal = (p0.k24*p0.fuT4RBT*x(34) + convRB*u(1)) / supplyRB;
    RBblood = p0.k23*x(27)/p0.VRBT / supplyRB;
    Llocal  = (p0.k26*p0.fuT4LT*x(44) + convL*u(2)) / supplyL;
    Lblood  = p0.k27*x(40)/p0.VLT / supplyL;
    z = {'Plasma fT3',               x(5)/y(5)
         'RB supply: conversion',    RBlocal
         'RB supply: blood',         RBblood
         'RB supply: total',         RBlocal + RBblood
         'RB tissue T3',             x(35)/y(35)
         'Liver supply: conversion', Llocal
         'Liver supply: blood',      Lblood
         'Liver supply: total',      Llocal + Lblood
         'Liver tissue T3',          x(45)/y(45)};
    total = RBlocal + RBblood;
    share = nan(size(z, 1), 1);
    share(2) = 100*real(RBlocal*conj(total))/abs(total)^2;
    share(3) = 100 - share(2);
    for k = 1:size(z, 1)
        out(end+1, :) = {name, z{k, 1}, 100*abs(z{k, 2}), lagh(z{k, 2}), share(k)}; %#ok<AGROW>
    end
end
R = cell2table(out, 'VariableNames', {'Driven', 'Quantity', 'Amplitude_pct', ...
    'Peak_h_after_conversion', 'Share_of_RB_rhythm_pct'});
fprintf('\nPART 4  both tissues'' conversion, 100%% swing, same phase (1/day)\n');
fprintf('average T3 supply made locally: RB %.0f%%, liver %.0f%%\n', ...
    100*convRB/supplyRB, 100*convL/supplyL);
disp(R);
end
