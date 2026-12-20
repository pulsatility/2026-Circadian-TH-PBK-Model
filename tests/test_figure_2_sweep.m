% TEST_FIGURE_2_SWEEP
% The Figure 2 parameter sweep reproduces the published Panel G coordinates.
%
% WHY THIS EXISTS. Figure 2 is rebuilt from the model every time (no archived
% data), so nothing else would notice if a change to the model, the steady
% state or the parameter -> input table moved a point. The expected values
% below are Panel G as published: the fT4B - fT3B phase difference, wrapped
% into [-12, 12) h as drawn, and the PAR. They were read from the Figure_2G.fig
% behind the submitted figure and agree with this sweep to 2e-3 h and 9e-5
% relative PAR (measured 2026-12-18).
%
% Tolerances sit above the solver's own noise. The A matrix is fsolve's
% finite-difference Jacobian; perturbing fsolve's start by 1e-10 relative moves
% points up to 6.5e-3 h and 1.4e-4 relative in PAR (measured 2026-12-11).
%
% Needs no data/ but solves the model to steady state (~30 s). Slow tier.
%
% Usage:
%   run('tests/test_figure_2_sweep.m')

fprintf('=== Figure 2 parameter sweep ===\n\n');

% {parameter, published phase difference (h, wrapped), published PAR}
published = {
    'QT',      10.85771,  39.8694
    'TBGtot',  -1.04153,  38.2573
    'TTRtot',  -0.92461,  37.6727
    'ALBtot',  -1.04283,  38.2962
    'k20',      3.56573,   0.0657931
    'k21',      1.46582,   0.0805301
    'k22',      2.00017, 857.739
    'k23',      2.02141, 863.028
    'k24',     11.05793,  25.1582
    'k25',     -5.91028,   0.125326
    'k26',      9.26756,  42.9422
    'k27',      1.96370, 887.81
    'k28',      1.46582,   0.0805301
    'k29',      2.02141, 863.028
    'k30',     -5.91028,   0.125326
    'k31',      1.96370, 887.81
    'k32',      3.82390,   0.203006
    'k33',      2.02141, 863.028
    'k34',      1.00284,   0.140608
    'k35',      1.96370, 887.81
};
TOL_H   = 2e-2;   % hours
TOL_PAR = 5e-4;   % relative

sweep = compute_figure_2_parameter_sweep();

failures = {};
if numel(sweep) ~= size(published, 1)
    failures{end+1} = sprintf('swept %d parameters, published %d', numel(sweep), size(published, 1));
end
for k = 1:size(published, 1)
    name = published{k, 1};
    s = sweep(strcmp({sweep.name}, name));
    if isempty(s)
        failures{end+1} = sprintf('%s: not swept', name); %#ok<SAGROW>
        continue;
    end
    x = mod(s.phase_diff_h + 12, 24) - 12;
    dx = abs(x - published{k, 2});
    dy = abs(s.PAR - published{k, 3}) / published{k, 3};
    if dx > TOL_H || dy > TOL_PAR
        failures{end+1} = sprintf('%s: (%.4f h, PAR %.5g), published (%.4f h, PAR %.5g)', ...
            name, x, s.PAR, published{k, 2}, published{k, 3}); %#ok<SAGROW>
    end
end

% Plotted absolute phases are wrapped to one cycle; the difference uses the
% raw pair. Computing it from the wrapped pair would shift five parameters by
% a full 24 h before wrapping, which this names directly.
wrapped = [[sweep.phase_fT4B], [sweep.phase_fT3B]];
if any(wrapped <= -180.0001 | wrapped > 180.0001)
    failures{end+1} = sprintf('plotted phases outside (-180, 180]: [%.2f, %.2f]', min(wrapped), max(wrapped));
end
raw_diff = ([sweep.phase_fT4B_raw] - [sweep.phase_fT3B_raw]) / 15;
if max(abs(raw_diff - [sweep.phase_diff_h])) > 1e-9
    failures{end+1} = 'phase_diff_h is not computed from the raw phases';
end

if ~isempty(failures)
    fprintf('  FAIL  %s\n', failures{:});
    error('testFigure2Sweep:failures', 'TEST_FIGURE_2_SWEEP: %d check(s) failed.', numel(failures));
end
fprintf('  PASS  %d parameters match published Panel G; phase wrapping correct\n', numel(sweep));
fprintf('TEST_FIGURE_2_SWEEP: PASS\n');
