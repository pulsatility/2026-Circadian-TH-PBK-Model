% TEST_INITIALIZE_PBK_MODEL Test that initialize_pbk_model produces identical results
%
% This script verifies that the new initialize_pbk_model function produces
% the parameter and initial condition values the paper's simulations used,
% transcribed from the original inline setup code.

fprintf('Testing initialize_pbk_model.m...\n\n');

%% Test 1: Default parameters
fprintf('Test 1: Default parameters\n');
[param_new, y0_new] = initialize_pbk_model();

% Run original code for comparison
BW    = 75;
QTC   = 0.015;
QLC   = 0.25;
QRBC  = 1 - QTC - QLC;
VTC   = 0.0003;
VLC   = 0.0257;
VPC   = 0.0424;
VRBC  = 0.91 - VTC - VLC - VPC;
HCT   = 0.44;
VTBC  = 0.18;
VLBC  = 0.11;
VRBBC = 0.0236;
VT    = VTC*BW;
VRB   = VRBC*BW;
VL    = VLC*BW;
VPtot = VPC*BW;

param_orig.QC   = 15*BW^0.74/3600*(1-HCT);
param_orig.QT   = QTC*param_orig.QC;
param_orig.QRB  = QRBC*param_orig.QC;
param_orig.QL   = QLC*param_orig.QC;
param_orig.VTB  = VT*VTBC*(1-HCT);
param_orig.VRBB = VRB*VRBBC*(1-HCT);
param_orig.VRBT = VRB*(1-VRBBC);
param_orig.VLB  = VL*VLBC*(1-HCT);
param_orig.VLT  = VL*(1-VLBC);
param_orig.VB   = VPtot - param_orig.VTB - param_orig.VRBB - param_orig.VLB;

param_orig.fuT4RBT = 0.1;
param_orig.fuT3RBT = 0.01;
param_orig.fuT4LT  = 0.1;
param_orig.fuT3LT  = 0.01;

param_orig.TBGtot = 3.515E5*VPtot;
param_orig.TTRtot = 5.35E6*VPtot;
param_orig.ALBtot = 6.45E8*VPtot;

param_orig.kdT4TBG = 60;
param_orig.kdT4TTR = 5000;
param_orig.kdT4ALB = 1.33E6;
param_orig.kdT3TBG = 1100;
param_orig.kdT3TTR = 3.25E5;
param_orig.kdT3ALB = 9.75E6;

param_orig.k2 = 0.018;
param_orig.k4 = 0.0832;
param_orig.k6 = 1.3;
param_orig.k8 = 0.165;
param_orig.k10 = 0.69;
param_orig.k12 = 2.2;

param_orig.k1 = param_orig.k2/param_orig.kdT4TBG;
param_orig.k3 = param_orig.k4/param_orig.kdT4TTR;
param_orig.k5 = param_orig.k6/param_orig.kdT4ALB;
param_orig.k7 = param_orig.k8/param_orig.kdT3TBG;
param_orig.k9 = param_orig.k10/param_orig.kdT3TTR;
param_orig.k11 = param_orig.k12/param_orig.kdT3ALB;

param_orig.k20 = 1.6;
param_orig.k21 = 1;
param_orig.k22 = 1.6/14;
param_orig.k23 = 0.15;

a1 = 0.25;
a2 = 0.25;

param_orig.k24 = 1.7084E-6/param_orig.fuT4RBT*a2;
param_orig.k25 = 4.243;
param_orig.k26 = 1.44E-6/param_orig.fuT4LT*a1;
param_orig.k27 = 1.398;
param_orig.k28 = 0.00141/param_orig.fuT4RBT;
param_orig.k29 = 8.9E-4/param_orig.fuT3RBT;
param_orig.k30 = 2.786E-4/param_orig.fuT4LT;
param_orig.k31 = 1.9688E-3/param_orig.fuT3LT;
param_orig.k32 = 1.7084E-6/param_orig.fuT4RBT*(1-a2);
param_orig.k33 = 6.3349E-6/param_orig.fuT3RBT;
param_orig.k34 = 1.44E-6/param_orig.fuT4LT*(1-a1);
param_orig.k35 = 3.4229E-5/param_orig.fuT3LT;

param_orig.k37 = 0;
param_orig.k36 = 0;

param_orig.kdXTTR = 5000;
param_orig.k39 = 0;
param_orig.k38 = param_orig.k39/param_orig.kdXTTR;

param_orig.kdXTBG = 60;
param_orig.k43 = 0;
param_orig.k42 = param_orig.k43/param_orig.kdXTBG;

% Original initial conditions
init_orig.fT4B    = 15;
init_orig.T4TBGB  = 0;
init_orig.T4TTRB  = 0;
init_orig.T4ALBB  = 0;
init_orig.fT3B    = 5;
init_orig.T3TBGB  = 0;
init_orig.T3TTRB  = 0;
init_orig.T3ALBB  = 0;
init_orig.TBGB    = param_orig.TBGtot/param_orig.VB;
init_orig.TTRB    = param_orig.TTRtot/param_orig.VB;
init_orig.ALBB    = param_orig.ALBtot/param_orig.VB;

init_orig.fT4T    = 15;
init_orig.T4TBGT  = 0;
init_orig.T4TTRT  = 0;
init_orig.T4ALBT  = 0;
init_orig.fT3T    = 5;
init_orig.T3TBGT  = 0;
init_orig.T3TTRT  = 0;
init_orig.T3ALBT  = 0;
init_orig.TBGT    = 0;
init_orig.TTRT    = 0;
init_orig.ALBT    = 0;

init_orig.fT4RB    = 15;
init_orig.T4TBGRB  = 0;
init_orig.T4TTRRB  = 0;
init_orig.T4ALBRB  = 0;
init_orig.fT3RB    = 5;
init_orig.T3TBGRB  = 0;
init_orig.T3TTRRB  = 0;
init_orig.T3ALBRB  = 0;
init_orig.TBGRB    = 0;
init_orig.TTRRB    = 0;
init_orig.ALBRB    = 0;
init_orig.T4RBT    = 0;
init_orig.T3RBT    = 0;

init_orig.fT4L    = 15;
init_orig.T4TBGL  = 0;
init_orig.T4TTRL  = 0;
init_orig.T4ALBL  = 0;
init_orig.fT3L    = 5;
init_orig.T3TBGL  = 0;
init_orig.T3TTRL  = 0;
init_orig.T3ALBL  = 0;
init_orig.T4LT    = 0;
init_orig.T3LT    = 0;

init_orig.XB      = 0;
init_orig.XTTRB   = 0;
init_orig.XT      = 0;
init_orig.XTTRT   = 0;
init_orig.XRB     = 0;
init_orig.XTTRRB  = 0;
init_orig.XL      = 0;
init_orig.XTTRL   = 0;
init_orig.XTBGB   = 0;
init_orig.XTBGT   = 0;
init_orig.XTBGRB  = 0;
init_orig.XTBGL   = 0;

y0_orig = cell2mat(struct2cell(init_orig));

% Compare parameters
param_fields = fieldnames(param_orig);
param_match = true;
for i = 1:length(param_fields)
    field = param_fields{i};
    if abs(param_new.(field) - param_orig.(field)) > 1e-12
        fprintf('  MISMATCH: %s (new: %.10e, orig: %.10e)\n', field, param_new.(field), param_orig.(field));
        param_match = false;
    end
end

% Compare initial conditions
if max(abs(y0_new - y0_orig)) > 1e-12
    fprintf('  MISMATCH: Initial conditions differ (max diff: %.10e)\n', max(abs(y0_new - y0_orig)));
    param_match = false;
end

if param_match
    fprintf('  PASS: All parameters and initial conditions match\n');
else
    fprintf('  FAIL: Some values do not match\n');
end

%% Test 2: Custom body weight
fprintf('\nTest 2: Custom body weight (BW=80)\n');
[param_80, y0_80] = initialize_pbk_model('BW', 80);

% Verify VB scales with BW
expected_VB = 0.0424 * 80 - param_80.VTB - param_80.VRBB - param_80.VLB;
if abs(param_80.VB - expected_VB) < 1e-10
    fprintf('  PASS: VB scales correctly with BW\n');
else
    fprintf('  FAIL: VB scaling issue\n');
end

% Verify it's different from default
if abs(param_80.VB - param_new.VB) > 1e-6
    fprintf('  PASS: Parameters change with BW override\n');
else
    fprintf('  FAIL: BW override had no effect\n');
end

%% Test 3: Custom synthesis rates
fprintf('\nTest 3: Custom synthesis rates\n');
[param_custom, ~] = initialize_pbk_model('k20', 2.0, 'k22', 0.2);

if abs(param_custom.k20 - 2.0) < 1e-10 && abs(param_custom.k22 - 0.2) < 1e-10
    fprintf('  PASS: Custom synthesis rates applied correctly\n');
else
    fprintf('  FAIL: Synthesis rate override failed\n');
end

%% Summary
fprintf('\n=== Test Summary ===\n');
fprintf('Function created: initialize_pbk_model.m\n');
fprintf('Default parameters: %d fields\n', length(fieldnames(param_new)));
fprintf('Initial condition vector: %d elements\n', length(y0_new));
fprintf('\nAll tests completed!\n');
