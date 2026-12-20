% TEST_LEGACY_ALPHA_T4_LIVER
% Pins how convert_legacy_results fills in a liver T4 phase that a legacy
% file never saved.
%
% WHY. data/paper/figure_6_simulation.mat has no alpha_T4_due_to_liver_conversion.
% Before 2026-09-30 the loader left the field out, and every consumer that
% re-simulates Fig 6 samples (time-domain runs, Bode panels) defaulted it to
% 0. That makes liver conversion add T4 in phase with the T3 it produces,
% which is not what the original run did: its saved Bode output is
% reproduced only when alpha_T4_liver = alpha_T4_RB.
%
% Synthetic legacy structs keep this in the fast tier (no data/ needed).
% Fails by throwing, never by return -- see tests/README.md.

fprintf('=== Testing legacy alpha_T4_liver inference ===\n');

base = struct( ...
    'percentage_change_fT4B', [0.1 0.2 0.3], ...
    'percentage_change_fT3B', [0.2 0.3 0.4], ...
    'phase_change_fT4B',      [10 20 30], ...
    'phase_change_fT3B',      [-10 -20 -30]);

%% Shared RB/liver phase: copy the RB T4 phase
d = base;
d.alpha_T3_due_to_RB_conversion    = [30 -90 170];
d.alpha_T4_due_to_RB_conversion    = [-150 90 -10];
d.alpha_T3_due_to_liver_conversion = d.alpha_T3_due_to_RB_conversion;
r = quietly(@() convert_legacy_results(d));
assert(isequal(r.inputs.phases.alpha_T4_liver, d.alpha_T4_due_to_RB_conversion), ...
    'Shared phase: alpha_T4_liver should equal alpha_T4_RB, got %s', ...
    mat2str(r.inputs.phases.alpha_T4_liver));
assert(isfield(r.metadata, 'inferred_fields') && isfield(r.metadata.inferred_fields, 'alpha_T4_liver'), ...
    'Inferred alpha_T4_liver must be recorded in metadata.inferred_fields');
fprintf('  shared phase -> copied from RB, recorded in metadata\n');

%% Independent liver phase: antiphase of the liver T3 phase
d = base;
d.alpha_T3_due_to_RB_conversion    = [30 -90 170];
d.alpha_T4_due_to_RB_conversion    = [-150 90 -10];
d.alpha_T3_due_to_liver_conversion = [45 -120 100];
r = quietly(@() convert_legacy_results(d));
expected = PHASE_MOD(d.alpha_T3_due_to_liver_conversion - 180);
assert(isequal(r.inputs.phases.alpha_T4_liver, expected), ...
    'Independent phase: expected %s, got %s', mat2str(expected), ...
    mat2str(r.inputs.phases.alpha_T4_liver));
fprintf('  independent phase -> PHASE_MOD(alpha_T3_liver - 180)\n');

%% A stored value always wins
d.alpha_T4_due_to_liver_conversion = [1 2 3];
r = convert_legacy_results(d);
assert(isequal(r.inputs.phases.alpha_T4_liver, [1 2 3]), 'Stored alpha_T4_liver was overwritten');
assert(~isfield(r.metadata, 'inferred_fields'), 'Nothing should be marked inferred when the field is stored');
fprintf('  stored value -> kept as is\n');

fprintf('✓ test_legacy_alpha_T4_liver passed\n');

function out = quietly(fn)
    s = warning('off', 'convert_legacy_results:inferredAlphaT4Liver');
    c = onCleanup(@() warning(s));
    out = fn();
end
