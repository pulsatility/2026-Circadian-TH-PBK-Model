function [param, y0] = initialize_pbk_model(varargin)
% INITIALIZE_PBK_MODEL Set up thyroid hormone physiologically-based kinetic model
%
% This function initializes all parameters and initial conditions for the
% nonspatial thyroid hormone PBK model used in Bode/frequency response analysis.
%
% Syntax:
%   [param, y0] = initialize_pbk_model()
%   [param, y0] = initialize_pbk_model('BW', 80)
%   [param, y0] = initialize_pbk_model('BW', 80, 'k20', 1.8)
%
% Outputs:
%   param - Struct containing all model parameters with fields:
%       Flow parameters: QC, QT, QRB, QL (L/s)
%       Volume parameters: VB, VTB, VRBB, VRBT, VLB, VLT (L)
%       Free fractions: fuT4RBT, fuT3RBT, fuT4LT, fuT3LT (dimensionless)
%       Binding protein totals: TBGtot, TTRtot, ALBtot (pM*L)
%       Dissociation constants: kdT4TBG, kdT4TTR, kdT4ALB, kdT3TBG, kdT3TTR, kdT3ALB (pM)
%       Rate constants: k1-k43 (various units, see code for details)
%   y0 - Initial condition vector (46×1) for ODE solver
%
% Optional Name-Value Pairs:
%   'BW' - Body weight (kg), default: 75
%   'QTC' - Thyroid cardiac output fraction, default: 0.015
%   'QLC' - Liver cardiac output fraction, default: 0.25
%   'VTC' - Thyroid volume fraction, default: 0.0003
%   'VLC' - Liver volume fraction, default: 0.0257
%   'VPC' - Plasma volume fraction, default: 0.0424
%   'HCT' - Hematocrit, default: 0.44
%   'VTBC' - Thyroid blood volume fraction, default: 0.18
%   'VLBC' - Liver blood volume fraction, default: 0.11
%   'VRBBC' - Rest-of-body blood volume fraction, default: 0.0236
%   'k20' - T4 thyroidal synthesis rate (pmol/s), default: 1.6
%   'k22' - T3 thyroidal synthesis rate (pmol/s), default: 1.6/14
%   'a1' - Liver T4-to-T3 conversion fraction, default: 0.25
%   'a2' - RB T4-to-T3 conversion fraction, default: 0.25
%   ... (any other parameter can be overridden)
%
% Units:
%   Time: seconds
%   Concentration: pM (picomolar)
%   Volume: L (liters)
%
% Examples:
%   % Default 75 kg person
%   [param, y0] = initialize_pbk_model();
%
%   % 80 kg person
%   [param, y0] = initialize_pbk_model('BW', 80);
%
%   % Custom synthesis rates
%   [param, y0] = initialize_pbk_model('k20', 1.8, 'k22', 0.15);
%
% See also: setup_state_space_matrices, TH_PBK_Nonspatial_ODE

% Parse inputs
p = inputParser;
p.KeepUnmatched = true;  % Allow any parameter to be overridden

% Physiological parameters (defaults from original code)
addParameter(p, 'BW', 75, @(x) validateattributes(x, {'numeric'}, {'scalar', 'positive'}));
addParameter(p, 'QTC', 0.015, @(x) validateattributes(x, {'numeric'}, {'scalar', 'positive'}));
addParameter(p, 'QLC', 0.25, @(x) validateattributes(x, {'numeric'}, {'scalar', 'positive'}));
addParameter(p, 'VTC', 0.0003, @(x) validateattributes(x, {'numeric'}, {'scalar', 'positive'}));
addParameter(p, 'VLC', 0.0257, @(x) validateattributes(x, {'numeric'}, {'scalar', 'positive'}));
addParameter(p, 'VPC', 0.0424, @(x) validateattributes(x, {'numeric'}, {'scalar', 'positive'}));
addParameter(p, 'HCT', 0.44, @(x) validateattributes(x, {'numeric'}, {'scalar', 'nonnegative', '<', 1}));
addParameter(p, 'VTBC', 0.18, @(x) validateattributes(x, {'numeric'}, {'scalar', 'positive'}));
addParameter(p, 'VLBC', 0.11, @(x) validateattributes(x, {'numeric'}, {'scalar', 'positive'}));
addParameter(p, 'VRBBC', 0.0236, @(x) validateattributes(x, {'numeric'}, {'scalar', 'positive'}));

% Kinetic parameters
addParameter(p, 'k20', 1.6, @(x) validateattributes(x, {'numeric'}, {'scalar', 'nonnegative'}));
addParameter(p, 'k22', 1.6/14, @(x) validateattributes(x, {'numeric'}, {'scalar', 'nonnegative'}));
addParameter(p, 'a1', 0.25, @(x) validateattributes(x, {'numeric'}, {'scalar', 'nonnegative'}));
addParameter(p, 'a2', 0.25, @(x) validateattributes(x, {'numeric'}, {'scalar', 'nonnegative'}));

parse(p, varargin{:});

% Extract parsed values
BW = p.Results.BW;
QTC = p.Results.QTC;
QLC = p.Results.QLC;
VTC = p.Results.VTC;
VLC = p.Results.VLC;
VPC = p.Results.VPC;
HCT = p.Results.HCT;
VTBC = p.Results.VTBC;
VLBC = p.Results.VLBC;
VRBBC = p.Results.VRBBC;
a1 = p.Results.a1;
a2 = p.Results.a2;

%% -------------------------- Physiological Parameters -----------------------------%%

% Cardiac output fractions
QRBC = 1 - QTC - QLC;
VRBC = 0.91 - VTC - VLC - VPC;

% Absolute volumes (L)
VT = VTC * BW;
VRB = VRBC * BW;
VL = VLC * BW;
VPtot = VPC * BW;  % Total plasma volume

% Flow rates (L/s)
param.QC = 15 * BW^0.74 / 3600 * (1 - HCT);  % Plasma cardiac output
param.QT = QTC * param.QC;   % Plasma flow rate to Thyroid
param.QRB = QRBC * param.QC; % Plasma flow rate to Rest of Body
param.QL = QLC * param.QC;   % Plasma flow rate to Liver

% Compartment volumes (L)
param.VTB = VT * VTBC * (1 - HCT);     % Plasma volume in Thyroid
param.VRBB = VRB * VRBBC * (1 - HCT);  % Plasma volume in RB
param.VRBT = VRB * (1 - VRBBC);        % Tissue volume in RB
param.VLB = VL * VLBC * (1 - HCT);     % Plasma volume in Liver
param.VLT = VL * (1 - VLBC);           % Tissue volume in Liver
param.VB = VPtot - param.VTB - param.VRBB - param.VLB; % Plasma volume of Body Blood compartment

% Free fractions in tissues
param.fuT4RBT = 0.1;
param.fuT3RBT = 0.01;
param.fuT4LT = 0.1;
param.fuT3LT = 0.01;

% Total binding proteins (pM*L)
param.TBGtot = 3.515E5 * VPtot;
param.TTRtot = 5.35E6 * VPtot;
param.ALBtot = 6.45E8 * VPtot;

% Dissociation constants (pM)
param.kdT4TBG = 60;
param.kdT4TTR = 5000;
param.kdT4ALB = 1.33E6;
param.kdT3TBG = 1100;
param.kdT3TTR = 3.25E5;
param.kdT3ALB = 9.75E6;

%% -------------------------- Kinetic Parameters -----------------------------%%

% Dissociation rate constants (1/s)
param.k2 = 0.018;
param.k4 = 0.0832;
param.k6 = 1.3;
param.k8 = 0.165;
param.k10 = 0.69;
param.k12 = 2.2;

% Association rate constants (1/pM/s)
param.k1 = param.k2 / param.kdT4TBG;
param.k3 = param.k4 / param.kdT4TTR;
param.k5 = param.k6 / param.kdT4ALB;
param.k7 = param.k8 / param.kdT3TBG;
param.k9 = param.k10 / param.kdT3TTR;
param.k11 = param.k12 / param.kdT3ALB;

% Thyroidal synthesis rates (pmol/s)
param.k20 = p.Results.k20;
param.k21 = 1;
param.k22 = p.Results.k22;
param.k23 = 0.15;

% Tissue conversion and clearance rates
param.k24 = 1.7084E-6 / param.fuT4RBT * a2;
param.k25 = 4.243;
param.k26 = 1.44E-6 / param.fuT4LT * a1;
param.k27 = 1.398;
param.k28 = 0.00141 / param.fuT4RBT;
param.k29 = 8.9E-4 / param.fuT3RBT;
param.k30 = 2.786E-4 / param.fuT4LT;
param.k31 = 1.9688E-3 / param.fuT3LT;
param.k32 = 1.7084E-6 / param.fuT4RBT * (1 - a2);
param.k33 = 6.3349E-6 / param.fuT3RBT;
param.k34 = 1.44E-6 / param.fuT4LT * (1 - a1);
param.k35 = 3.4229E-5 / param.fuT3LT;

% Parameters for X (unused tracer/competitor)
param.k37 = 0;
param.k36 = 0;

% X binding to TTR
param.kdXTTR = 5000;
param.k39 = 0;
param.k38 = param.k39 / param.kdXTTR;

% X binding to TBG
param.kdXTBG = 60;
param.k43 = 0;
param.k42 = param.k43 / param.kdXTBG;

% Apply any unmatched parameter overrides
unmatched_fields = fieldnames(p.Unmatched);
for i = 1:length(unmatched_fields)
    field = unmatched_fields{i};
    param.(field) = p.Unmatched.(field);
end

%% -------------------------- Initial Conditions -----------------------------%%

% Body Blood compartment (B)
init.fT4B = 15;     % Free T4 (pM)
init.T4TBGB = 0;    % T4-TBG complex (pM)
init.T4TTRB = 0;    % T4-TTR complex (pM)
init.T4ALBB = 0;    % T4-ALB complex (pM)
init.fT3B = 5;      % Free T3 (pM)
init.T3TBGB = 0;    % T3-TBG complex (pM)
init.T3TTRB = 0;    % T3-TTR complex (pM)
init.T3ALBB = 0;    % T3-ALB complex (pM)
init.TBGB = param.TBGtot / param.VB;  % Free TBG (pM)
init.TTRB = param.TTRtot / param.VB;  % Free TTR (pM)
init.ALBB = param.ALBtot / param.VB;  % Free ALB (pM)

% Thyroid compartment (T)
init.fT4T = 15;     % Free T4 (pM)
init.T4TBGT = 0;    % T4-TBG complex (pM)
init.T4TTRT = 0;    % T4-TTR complex (pM)
init.T4ALBT = 0;    % T4-ALB complex (pM)
init.fT3T = 5;      % Free T3 (pM)
init.T3TBGT = 0;    % T3-TBG complex (pM)
init.T3TTRT = 0;    % T3-TTR complex (pM)
init.T3ALBT = 0;    % T3-ALB complex (pM)
init.TBGT = 0;      % Free TBG (pM)
init.TTRT = 0;      % Free TTR (pM)
init.ALBT = 0;      % Free ALB (pM)

% Rest of Body compartment (RB)
init.fT4RB = 15;    % Free T4 in plasma (pM)
init.T4TBGRB = 0;   % T4-TBG complex (pM)
init.T4TTRRB = 0;   % T4-TTR complex (pM)
init.T4ALBRB = 0;   % T4-ALB complex (pM)
init.fT3RB = 5;     % Free T3 in plasma (pM)
init.T3TBGRB = 0;   % T3-TBG complex (pM)
init.T3TTRRB = 0;   % T3-TTR complex (pM)
init.T3ALBRB = 0;   % T3-ALB complex (pM)
init.TBGRB = 0;     % Free TBG (pM)
init.TTRRB = 0;     % Free TTR (pM)
init.ALBRB = 0;     % Free ALB (pM)
init.T4RBT = 0;     % T4 in RB tissue (pmol)
init.T3RBT = 0;     % T3 in RB tissue (pmol)

% Liver compartment (L)
init.fT4L = 15;     % Free T4 in plasma (pM)
init.T4TBGL = 0;    % T4-TBG complex (pM)
init.T4TTRL = 0;    % T4-TTR complex (pM)
init.T4ALBL = 0;    % T4-ALB complex (pM)
init.fT3L = 5;      % Free T3 in plasma (pM)
init.T3TBGL = 0;    % T3-TBG complex (pM)
init.T3TTRL = 0;    % T3-TTR complex (pM)
init.T3ALBL = 0;    % T3-ALB complex (pM)
init.T4LT = 0;      % T4 in liver tissue (pmol)
init.T3LT = 0;      % T3 in liver tissue (pmol)

% X compartments (unused tracer)
init.XB = 0;
init.XTTRB = 0;
init.XT = 0;
init.XTTRT = 0;
init.XRB = 0;
init.XTTRRB = 0;
init.XL = 0;
init.XTTRL = 0;
init.XTBGB = 0;
init.XTBGT = 0;
init.XTBGRB = 0;
init.XTBGL = 0;

% Convert struct to vector (46 elements in specific order)
y0 = cell2mat(struct2cell(init));

end
