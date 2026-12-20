function [A, C, D, steady_state_level, ref_values, y_ss] = setup_state_space_matrices(param, y0, varargin)
% SETUP_STATE_SPACE_MATRICES Create state-space representation for Bode analysis
%
% This function finds the steady state of the thyroid hormone PBK model and
% constructs the linearized state-space representation (A, C, D matrices) for
% frequency response analysis.
%
% Syntax:
%   [A, C, D, ss_level, ref_vals, y_ss] = setup_state_space_matrices(param, y0)
%   [A, C, D, ss_level, ref_vals, y_ss] = setup_state_space_matrices(param, y0, options)
%   [A, C, D, ss_level, ref_vals, y_ss] = setup_state_space_matrices(param, y0, 'SimulateSteadyState', true)
%
% Inputs:
%   param - Parameter struct from initialize_pbk_model
%   y0 - Initial condition vector (46×1)
%   options - (Optional) Options struct for ode15s and fsolve
%
% Optional Name-Value Pairs:
%   'SimulateSteadyState' - Run ODE simulation first (default: true)
%   'SimulationDays' - Number of days to simulate (default: 1000)
%   'OdeOptions' - Options for ode15s (default: RelTol=1e-8, AbsTol=1e-10)
%   'FsolveOptions' - Options for fsolve (default: Display='off')
%
% Outputs:
%   A - Jacobian matrix (46×46) representing system dynamics
%   C - Output matrix (10×46) mapping states to observables
%   D - Feedthrough matrix (scalar, always 0)
%   steady_state_level - Baseline concentrations for 10 outputs (10×1)
%   ref_values - Struct with reference synthesis/conversion rates:
%       .T3_de_novo_synthesis
%       .T4_de_novo_synthesis
%       .T4_to_T3_intrathyroidal
%       .T4_to_T3_RB
%       .T4_to_T3_liver
%   y_ss - Steady-state vector (46×1)
%
% State-Space Representation:
%   dx/dt = A*x + B*u
%   y = C*x + D*u
%
% Output Mapping (10 observables):
%   1. fT4B - Free T4 in body blood
%   2. fT3B - Free T3 in body blood
%   3. fT4T - Free T4 in thyroid
%   4. fT3T - Free T3 in thyroid
%   5. Total T4 in plasma (sum of free + bound in body blood)
%   6. Total T3 in plasma (sum of free + bound in body blood)
%   7. T4RBT - T4 in rest-of-body tissue
%   8. T3RBT - T3 in rest-of-body tissue
%   9. T4LT - T4 in liver tissue
%   10. T3LT - T3 in liver tissue
%
% Examples:
%   % Basic usage
%   [param, y0] = initialize_pbk_model();
%   [A, C, D, ss_level, ref_vals, y_ss] = setup_state_space_matrices(param, y0);
%
%   % With custom options
%   opts = optimoptions('fsolve', 'Display', 'iter', 'MaxIterations', 1000);
%   [A, C, D, ss_level, ref_vals, y_ss] = setup_state_space_matrices(param, y0, opts);
%
%   % Skip ODE simulation (use provided y0 as initial guess for fsolve)
%   [A, C, D, ss_level, ref_vals, y_ss] = setup_state_space_matrices(param, y0, ...
%       'SimulateSteadyState', false);
%
% See also: initialize_pbk_model, TH_PBK_Nonspatial_ODE, TH_PBK_Nonspatial_ODE_Bode

% Parse inputs
p = inputParser;
addOptional(p, 'options', [], @(x) isempty(x) || isstruct(x) || isa(x, 'optim.options.SolverOptions'));
addParameter(p, 'SimulateSteadyState', true, @islogical);
addParameter(p, 'SimulationDays', 1000, @(x) validateattributes(x, {'numeric'}, {'scalar', 'positive'}));
addParameter(p, 'OdeOptions', odeset('RelTol', 1e-8, 'AbsTol', 1e-10), @(x) isstruct(x) || isa(x, 'optim.options.SolverOptions'));
addParameter(p, 'FsolveOptions', optimoptions('fsolve', 'Display', 'off'), @(x) isstruct(x) || isa(x, 'optim.options.SolverOptions'));

parse(p, varargin{:});

simulate_ss = p.Results.SimulateSteadyState;
sim_days = p.Results.SimulationDays;
ode_opts = p.Results.OdeOptions;
fsolve_opts = p.Results.FsolveOptions;

% Handle legacy positional options argument
if ~isempty(p.Results.options)
    % If options struct provided as positional argument, use it only for fsolve
    % (optimoptions is not valid for ode15s; keep default odeset for ODE)
    fsolve_opts = p.Results.options;
end

%% Simulate to Approximate Steady State (Optional)
if simulate_ss
    tspan = 0:1000:(sim_days * 24 * 3600);  % Time points in seconds
    [t, y] = ode15s('TH_PBK_Nonspatial_ODE', tspan, y0, ode_opts, param);
    y0_refined = y(end, :);
else
    y0_refined = y0;
end

%% Find Exact Steady State Using fsolve
fun = @(y) TH_PBK_Nonspatial_ODE_Bode(y, [], param);
[y_ss, fval, exitflag, output, jacobian] = fsolve(fun, y0_refined, fsolve_opts);

if exitflag <= 0
    warning('fsolve did not converge successfully (exitflag = %d). Results may be unreliable.', exitflag);
end

%% Construct State-Space Matrices

% A matrix: Jacobian at steady state
A = jacobian;

% D matrix: No direct feedthrough
D = 0;

% C matrix: Output mapping (10 outputs from 46 states)
n_states = length(y_ss);
C = zeros(10, n_states);

% Output 1: fT4B (state 1)
C(1, 1) = 1;

% Output 2: fT3B (state 5)
C(2, 5) = 1;

% Output 3: fT4T (state 12)
C(3, 12) = 1;

% Output 4: fT3T (state 16)
C(4, 16) = 1;

% Output 5: Total T4 in plasma (sum of states 1-4: fT4B, T4TBGB, T4TTRB, T4ALBB)
C(5, [1, 2, 3, 4]) = 1;

% Output 6: Total T3 in plasma (sum of states 5-8: fT3B, T3TBGB, T3TTRB, T3ALBB)
C(6, [5, 6, 7, 8]) = 1;

% Output 7: T4RBT (state 34)
C(7, 34) = 1;

% Output 8: T3RBT (state 35)
C(8, 35) = 1;

% Output 9: T4LT (state 44)
C(9, 44) = 1;

% Output 10: T3LT (state 45)
C(10, 45) = 1;

%% Calculate Steady-State Levels
% These are the baseline values of the 10 outputs at steady state
steady_state_level = [
    y_ss(1);              % fT4B
    y_ss(5);              % fT3B
    y_ss(12);             % fT4T
    y_ss(16);             % fT3T
    sum(y_ss([1:4]));     % Total T4 in plasma
    sum(y_ss([5:8]));     % Total T3 in plasma
    y_ss(34);             % T4RBT
    y_ss(35);             % T3RBT
    y_ss(44);             % T4LT
    y_ss(45);             % T3LT
];

%% Calculate Reference Values
% These are the steady-state synthesis and conversion rates used to
% normalize circadian oscillation amplitudes in Monte Carlo analysis

ref_values = struct();

% Thyroidal de novo synthesis rates (normalized by thyroid plasma volume)
ref_values.T3_de_novo_synthesis = param.k22 / param.VTB;
ref_values.T4_de_novo_synthesis = param.k20 / param.VTB;

% Intrathyroidal T4-to-T3 conversion (set same as T3 de novo synthesis)
ref_values.T4_to_T3_intrathyroidal = param.k22 / param.VTB;

% Extrathyroidal T4-to-T3 conversion in rest-of-body tissue
ref_values.T4_to_T3_RB = param.k24 * y_ss(34) * param.fuT4RBT;

% Extrathyroidal T4-to-T3 conversion in liver tissue
ref_values.T4_to_T3_liver = param.k26 * y_ss(44) * param.fuT4LT;


end
