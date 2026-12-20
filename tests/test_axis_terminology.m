% TEST_AXIS_TERMINOLOGY
% Pins the amplitude-vs-magnitude convention on the generated figures.
%
% WHY THIS EXISTS. Both words are correct English for "how big the response
% is", so nothing about a wrong label looks wrong -- the figure renders, the
% axis is right, and only a reader who knows control theory notices that a
% quantity has been given the name of a different quantity. That makes this
% exactly the kind of thing that drifts back.
%
% The convention (docs/FIGURE_GENERATION_ARCHITECTURE.md, "Amplitude vs
% magnitude"):
%
%   amplitude - a property of one SIGNAL: its peak deviation from its own
%               mean. Figures 7, 8 and S2 plot percentage_change, which is
%               (peak - mesor)/mesor because create_B_matrix folds the sampled
%               beta_* input scaling into B. Not a per-unit gain.
%
%   magnitude - a property of the SYSTEM: |H(jw)|, output amplitude over input
%               amplitude. The frequency sweeps of Figures 10, S4 and S5.
%
% Also pinned: every response axis is labelled (%), AND the data behind it is
% actually scaled by 100. Those are separate facts and only the pair is
% correct -- percentage_change is stored as a FRACTION despite its name
% (median ~0.8), so a (%) label over unscaled data understates the axis
% 100-fold while looking completely normal. The scaling is applied at plot
% time in each plotting function; the stored field stays a fraction, because
% ~50 other files read it.
%
% These are terminology guards, not a check that the figures are CORRECT.
%
% Requires generated figures: reproduce_paper(Figures=["7" "8" "S2" "10"]).
% Anything not generated is SKIPPED rather than failed.
%
% Usage:
%   run('tests/test_axis_terminology.m')

clear; clc;
fprintf('=== Axis terminology (amplitude vs magnitude) ===\n\n');

% Anchor to the REPO ROOT, not the working directory: run() sets cwd to this
% script's own folder, so a cwd-relative path resolves as tests/workflows/...
% and every figure is reported missing -- the test would pass vacuously.
test_root = fileparts(mfilename('fullpath'));
repo_root = fileparts(test_root);

% {label, subfolder, basename, expected word, forbidden word, allow '%'}
specs = { ...
% Stems, because Figure 10 abbreviates "magnitude" to "mag". All four carry a
% (%) sign and all four scale their data by 100 at plot time to earn it.
% Figure S2 panels B/D plot the same percentage_change quantity as 6C/F and
% 7C/F -- tissue against tissue rather than tissue against blood -- so it
% takes the same word and the same scaling.
    'Figure 7',  'figure_7',  'Figure_7_combined',  'amp', 'mag'; ...
    'Figure 8',  'figure_8',  'Figure_8_combined',  'amp', 'mag'; ...
    'Figure S2', 'figure_s2', 'Figure_S2_combined', 'amp', 'mag'; ...
    'Figure 10',  'figure_10',  'Figure_10',           'mag', 'amp' };

results = {};   % {name, passed, detail}
n_skip  = 0;

for i = 1:size(specs, 1)
    label     = specs{i,1};
    want      = specs{i,4};
    forbidden = specs{i,5};

    fig_path = fullfile(repo_root, 'outputs', specs{i,2}, [specs{i,3} '.fig']);
    if ~exist(fig_path, 'file')
        fig_path = fullfile(repo_root, 'outputs', specs{i,2}, [specs{i,3} '.fig']);
    end
    if ~exist(fig_path, 'file')
        fprintf('SKIP %s: not generated.\n', label);
        n_skip = n_skip + 1;
        continue;
    end
    fprintf('Reading: %s\n', fig_path);
    f = openfig(fig_path, 'invisible');

    % Collect every axis label that talks about response size.
    labels = {};
    for a = findall(f, 'Type', 'axes')'
        for side = {'XLabel', 'YLabel'}
            t = get(get(a, side{1}), 'String');
            % Figure 10's y labels are two lines ({name, 'magnitude (%)'})
            if iscell(t), t = strjoin(t, ' '); end
            % Figure 10 abbreviates to "mag (%)", so match the stem rather than
            % the whole word -- searching for "magnitude" finds nothing there
            % and the check passes vacuously.
            if ischar(t) && (contains(lower(t), 'amp') || contains(lower(t), 'mag'))
                labels{end+1} = t; %#ok<SAGROW>
            end
        end
    end
    close(f);

    if isempty(labels)
        results(end+1,:) = {[label ': has response-size axes'], false, ...
            'no amplitude/magnitude axis label found'}; %#ok<SAGROW>
        continue;
    end

    %% The expected word is used, and the wrong one never appears
    n_want = sum(cellfun(@(t) contains(lower(t), want), labels));
    n_bad  = sum(cellfun(@(t) contains(lower(t), forbidden), labels));
    results(end+1,:) = {sprintf('%s: response axes say "%s"', label, want), ...
        n_want == numel(labels) && n_bad == 0, ...
        sprintf('%d/%d say %s, %d say %s | %s', n_want, numel(labels), want, ...
            n_bad, forbidden, strjoin(labels, ' ; '))}; %#ok<SAGROW>

    %% A (%) label must be backed by percent-SCALED data
    % This is the check that matters. Both halves render identically -- a
    % fraction under a (%) label looks like a perfectly good plot, just with
    % every number 100x too small. So the label is verified against the data
    % behind it rather than on its own.
    %
    % percentage_change is stored as a FRACTION (median ~0.8), so a correctly
    % scaled percent axis has a median near 80. The threshold sits at 10:
    % comfortably above any plausible fraction, far below any plausible
    % percent, and log-scale data spanning decades cannot straddle it by
    % accident.
    has_pct = all(cellfun(@(t) contains(t, '%'), labels));
    vals = [];
    f2 = openfig(fig_path, 'invisible');
    for a = findall(f2, 'Type', 'axes')'
        t = get(get(a, 'XLabel'), 'String');
        if ischar(t) && (contains(lower(t), 'amp') || contains(lower(t), 'mag'))
            for sc = findobj(a, 'Type', 'scatter')'
                vals = [vals, sc.YData]; %#ok<AGROW>
            end
            for ln = findobj(a, 'Type', 'line')'
                vals = [vals, ln.YData]; %#ok<AGROW>
            end
        end
    end
    close(f2);
    vals = vals(isfinite(vals) & vals > 0);

    results(end+1,:) = {[label ': response axes are labelled (%)'], ...
        has_pct, sprintf('all labelled: %d | %s', has_pct, ...
            strjoin(labels, ' ; '))}; %#ok<SAGROW>

    if isempty(vals)
        fprintf('   (no plotted values found on %s''s response axes; scale check skipped)\n', label);
        n_skip = n_skip + 1;
    else
        med = median(vals);
        results(end+1,:) = {[label ': (%) label is backed by scaled data'], ...
            med > 10, sprintf('median plotted value %.4g (a fraction would be ~100x smaller)', med)}; %#ok<SAGROW>
    end
end

%% The STORED field must stay a fraction
% The * 100 belongs at plot time only. percentage_change is read by ~50 files
% -- PAR, the filtering bounds, every other figure -- and scaling the stored
% field would silently shift all of them by 100x while every plot that already
% scales at draw time would then be 100x too big. This pins the field itself.
d_path = fullfile(repo_root, 'data', 'paper', 'figure_6_simulation.mat');
if ~exist(d_path, 'file')
    fprintf('SKIP: no figure_6_simulation.mat; cannot check the fraction claim.\n');
    n_skip = n_skip + 1;
else
    d = load(d_path);
    % The paper datasets are in the LEGACY FLAT format
    % (percentage_change_fT4B at the top level), not the nested
    % outputs.percentage_change struct that run_bode_monte_carlo returns.
    % Both are accepted so this keeps working whichever a clone has.
    v = [];
    if isfield(d, 'percentage_change_fT4B')
        v = d.percentage_change_fT4B;
    else
        fn = fieldnames(d);
        r  = d.(fn{1});
        if isstruct(r) && isfield(r, 'outputs') && ...
                isfield(r.outputs, 'percentage_change')
            v = r.outputs.percentage_change.fT4B;
        end
    end

    if isempty(v)
        results(end+1,:) = {'percentage_change is a fraction, not a percent', ...
            false, 'no percentage_change field found in either format'}; %#ok<SAGROW>
    else
        v = v(isfinite(v) & v > 0);
        med = median(v);
        % A fraction sits near 1; a percent-scaled field would sit near 100.
        results(end+1,:) = {'stored percentage_change is still a fraction', ...
            med < 10, sprintf('median %.4g (percent-scaled would be ~100x)', med)}; %#ok<SAGROW>
    end
end

%% Report
n_pass = 0; n_fail = 0;
for i = 1:size(results, 1)
    if results{i,2}
        fprintf('  PASS  %s\n', results{i,1});
        n_pass = n_pass + 1;
    else
        fprintf('  FAIL  %s  (%s)\n', results{i,1}, results{i,3});
        n_fail = n_fail + 1;
    end
end
fprintf('\n=== %d passed, %d failed, %d skipped ===\n', n_pass, n_fail, n_skip);

% Fail by THROWING. A script that merely prints "FAIL" and ends returns status
% 0, and run_all_tests records it as a pass.
if n_fail > 0
    error('testAxisTerminology:failures', ...
        'TEST_AXIS_TERMINOLOGY: %d of %d check(s) failed.', ...
        n_fail, n_pass + n_fail);
end
if n_pass == 0
    fprintf('TEST_AXIS_TERMINOLOGY: SKIP (nothing generated)\n');
else
    fprintf('TEST_AXIS_TERMINOLOGY: PASS\n');
end
