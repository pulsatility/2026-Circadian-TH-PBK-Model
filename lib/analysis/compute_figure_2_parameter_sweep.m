function sweep = compute_figure_2_parameter_sweep()
% COMPUTE_FIGURE_2_PARAMETER_SWEEP Per-parameter circadian response of fT4B/fT3B.
%
% The quantities behind Figure 2: for each of the 20 swept model parameters,
% the phase and relative amplitude of the fT4B and fT3B response to a 24 h
% sinusoidal perturbation of that parameter, read from the model linearised
% at steady state. Deterministic: no random sampling.
%
% Output:
%   sweep - struct array, one element per swept parameter, with fields:
%     .name          parameter name as it appears in the model param struct
%     .category      one of cfg.parameters.categories
%     .phase_fT4B    fT4B response phase, wrapped to (-180, 180] degrees
%     .phase_fT3B    fT3B response phase, wrapped to (-180, 180] degrees
%     .phase_fT4B_raw, .phase_fT3B_raw
%                    the same phases as bode() reports them, unwrapped
%                    (the compass panels A-F plot these)
%     .phase_diff_h  (phase_fT4B_raw - phase_fT3B_raw) / 15, i.e. hours --
%                    Panel G's x before wrapping into [-12, 12)
%     .PAR           percent-amplitude ratio fT3B:fT4B -- Panel G's y
%
% WRAPPED VS RAW. bode() returns phase unwrapped, and five of the twenty
% parameters land outside a single cycle -- k28's fT3B phase is -424.77 deg,
% k27's fT4B phase is +224.58 deg. A difference of two unwrapped phases is
% still meaningful; an absolute phase on an axis is not, so .phase_fT4B and
% .phase_fT3B are wrapped for plotting while .phase_diff_h uses the raw pair.
%
% Wrapping is plain mod-360, NOT PHASE_MOD. PHASE_MOD deliberately folds
% antiphase onto in-phase (179.9 -> -0.1), which is right for the Monte Carlo
% sampling it was written for and wrong here: it would collapse a parameter
% that drives fT4B in antiphase onto one that drives it in phase.
%
% Example:
%   sweep = compute_figure_2_parameter_sweep();
%   [sweep.name; num2cell([sweep.PAR])]
%
% See also: build_figure_2_panels, generate_figure_2

cfg = config_pbk_analysis();

%% Steady state
% ODE to get near steady state, then fsolve to land on it exactly. fsolve's
% Jacobian output is the A matrix, which is why the fsolve step is required
% and not just a refinement.
fprintf('Initializing PBK model...\n');
[param, y0_initial] = initialize_pbk_model();

fprintf('Simulating to steady state (this takes ~30 s)...\n');
tspan = 0:1000:(1000 * 24 * 3600);
ode_options = odeset('RelTol', 1e-8, 'AbsTol', 1e-10);
[~, y] = ode15s('TH_PBK_Nonspatial_ODE', tspan, y0_initial, ode_options, param);

fprintf('Refining steady state with fsolve...\n');
fsolve_options = optimoptions('fsolve', 'Display', 'off');
fun = @(yy) TH_PBK_Nonspatial_ODE_Bode(yy, [], param);
[y, ~, exitflag, ~, jacobian] = fsolve(fun, y(end, :), fsolve_options);
if exitflag <= 0
    warning('computeFigure2ParameterSweep:fsolve', ...
        'fsolve did not converge (exitflag = %d)', exitflag);
end

A = jacobian;
D = 0;

% Output matrix. Only rows 1 and 2 (fT4B, fT3B) are read below; rows 3-6
% match setup_state_space_matrices so the indexes agree if this is extended.
% C must have exactly as many rows as steady_state_level has entries: bode()
% returns one magnitude per OUTPUT, and the elementwise divide below pairs
% them positionally.
C = zeros(6, length(y));
C(1,1)  = 1;             % fT4B
C(2,5)  = 1;             % fT3B
C(3,12) = 1;             % fT4T
C(4,16) = 1;             % fT3T
C(5,[1,2,3,4]) = 1;      % Total T4 in plasma
C(6,[5,6,7,8]) = 1;      % Total T3 in plasma

steady_state_level = [y([1,5,12,16]), sum(y(1:4)), sum(y(5:8))]';

%% Parameter -> input (B matrix) mapping
% Each row is {param name, category, spec}, where spec is an N x 3 matrix of
% [state_index, magnitude, phase_deg] -- one row per state the parameter
% perturbs. Magnitudes that are volume ratios are given as function handles of
% param, since param is not available until runtime.
%
one = @(~) 1;
spec = {
  'k20',    'Thyroidal Synthesis', {12, one, 0}
  'k22',    'Thyroidal Synthesis', {16, one, 0}
  'QT',     'Conversion',          {12, one, 180; 16, one, 0}
  'k24',    'Conversion',          {34, one, 180; 35, one, 0}
  'k26',    'Conversion',          {44, one, 180; 45, one, 0}
  'k32',    'Metabolism',          {34, one, 180}
  'k33',    'Metabolism',          {35, one, 180}
  'k34',    'Metabolism',          {44, one, 180}
  'k35',    'Metabolism',          {45, one, 180}
  'k21',    'Influx',              {23, one, 180; 34, @(p) p.VRBB/p.VRBT, 0}
  'k28',    'Efflux',              {23, @(p) p.VRBT/p.VRBB, 0; 34, one, 180}
  'k23',    'Influx',              {27, one, 180; 35, @(p) p.VRBB/p.VRBT, 0}
  'k29',    'Efflux',              {27, @(p) p.VRBT/p.VRBB, 0; 35, one, 180}
  'k25',    'Influx',              {36, one, 180; 44, @(p) p.VLB/p.VLT, 0}
  'k30',    'Efflux',              {36, @(p) p.VLT/p.VLB, 0; 44, one, 180}
  'k27',    'Influx',              {40, one, 180; 45, @(p) p.VLB/p.VLT, 0}
  'k31',    'Efflux',              {40, @(p) p.VLT/p.VLB, 0; 45, one, 180}
  'TBGtot', 'THBP',                {9,  one, 0; 37, one, 0; 41, one, 0}
  'TTRtot', 'THBP',                {10, one, 0; 38, one, 0; 42, one, 0}
  'ALBtot', 'THBP',                {11, one, 0; 39, one, 0; 43, one, 0}
};

% Iterate in the model's own field order, not the table's: it sets the order
% the Panel G points are drawn in, which decides which marker sits on top
% where two coincide.
param_names = fieldnames(param);
W_circadian = cfg.bode.circadian_frequency;

sweep = struct('name', {}, 'category', {}, 'phase_fT4B', {}, ...
               'phase_fT3B', {}, 'phase_fT4B_raw', {}, 'phase_fT3B_raw', {}, ...
               'phase_diff_h', {}, 'PAR', {});

for i = 1:numel(param_names)
    row = find(strcmp(spec(:,1), param_names{i}), 1);
    if isempty(row)
        continue;   % not a swept parameter
    end

    B = zeros(length(y), 1);
    entries = spec{row, 3};
    for e = 1:size(entries, 1)
        idx  = entries{e, 1};
        magf = entries{e, 2};
        ph   = entries{e, 3};
        B(idx) = pol2rec(magf(param), ph);
    end

    sys = ss(A, B, C, D);
    [mag_A, phase_A] = bode(sys, W_circadian);
    % bode() at a SINGLE frequency returns [nOutputs x nInputs x 1], not a
    % column, so both need squeezing before they can be divided elementwise by
    % steady_state_level or indexed as phase_A(1)/phase_A(2).
    mag_A   = squeeze(mag_A);
    phase_A = squeeze(phase_A);

    percentage_change = mag_A ./ steady_state_level;

    phase_fT4B = phase_A(1);
    phase_fT3B = phase_A(2);

    sweep(end+1) = struct( ...
        'name',           param_names{i}, ...
        'category',       spec{row, 2}, ...
        'phase_fT4B',     wrap_deg(phase_fT4B), ...
        'phase_fT3B',     wrap_deg(phase_fT3B), ...
        'phase_fT4B_raw', phase_fT4B, ...
        'phase_fT3B_raw', phase_fT3B, ...
        ... % from the RAW pair, so this still reproduces Figure 2G exactly
        'phase_diff_h',   (phase_fT4B - phase_fT3B) / 15, ...
        'PAR',            percentage_change(2) / percentage_change(1)); %#ok<AGROW>
end

fprintf('Swept %d parameters.\n', numel(sweep));
end

%% ------------------------------------------------------------------------
function w = wrap_deg(phase_deg)
% WRAP_DEG Wrap a phase in degrees onto (-180, 180].
% Plain modulo-360. See the note in this file's header on why PHASE_MOD, which
% additionally folds antiphase onto in-phase, is not what is wanted here.
w = mod(phase_deg + 180, 360) - 180;
end
