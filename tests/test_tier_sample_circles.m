% TEST_TIER_SAMPLE_CIRCLES
% Every sample circle on Figures 7, 8 and S2 must sit on a plotted point.
%
% WHY THIS EXISTS. The circles and the cloud are drawn separately. When the
% amplitude axes moved to percent, only the cloud was scaled, so the circles
% sat 100x too low and still looked plausible on a log axis.
%
% Requires generated figures: reproduce_paper(Figures=["7" "8" "S2"]).
% Anything not generated is SKIPPED rather than failed.
%
% Usage:
%   run('tests/test_tier_sample_circles.m')

clear; clc;
fprintf('=== Tier sample circles sit on their points ===\n\n');

repo_root = fileparts(fileparts(mfilename('fullpath')));
figures = {'figure_7', 'Figure_7_combined'; ...
           'figure_8', 'Figure_8_combined'; ...
           'figure_s2', 'Figure_S2_combined'};
n_panels_expected = 4;
n_circles_expected = 3;
failures = {};
n_checked = 0;

for i = 1:size(figures, 1)
    fig_path = fullfile(repo_root, 'outputs', figures{i,1}, [figures{i,2} '.fig']);
    if ~exist(fig_path, 'file')
        fprintf('  SKIP  %s: not generated\n', figures{i,1});
        continue;
    end
    f = openfig(fig_path, 'invisible');
    n_panels = 0;
    for ax = findall(f, 'Type', 'axes')'
        s = findall(ax, 'Type', 'scatter');
        n_points = arrayfun(@(h) numel(h.XData), s);
        if ~any(n_points > 1), continue; end
        n_panels = n_panels + 1;
        name = sprintf('%s [%s]', figures{i,1}, ax.XLabel.String);
        cloud = s(n_points > 1);
        circles = s(n_points == 1);
        if numel(circles) ~= n_circles_expected
            failures{end+1} = sprintf('%s: %d circles, expected %d', ...
                name, numel(circles), n_circles_expected); %#ok<SAGROW>
        end
        for c = circles'
            rel = @(a, b) abs(a - b) ./ max(abs(b), eps);
            on_point = any(rel(cloud(1).XData, c.XData) < 1e-9 & ...
                           rel(cloud(1).YData, c.YData) < 1e-9);
            if ~on_point
                failures{end+1} = sprintf('%s: circle at (%.4g, %.4g) is on no plotted point', ...
                    name, c.XData, c.YData); %#ok<SAGROW>
            end
        end
    end
    close(f);
    if n_panels ~= n_panels_expected
        failures{end+1} = sprintf('%s: %d scatter panels, expected %d', ...
            figures{i,1}, n_panels, n_panels_expected); %#ok<SAGROW>
    end
    n_checked = n_checked + 1;
    fprintf('  checked %s: %d panels\n', figures{i,1}, n_panels);
end

if ~isempty(failures)
    fprintf('  FAIL  %s\n', failures{:});
    error('testTierSampleCircles:failures', ...
        'TEST_TIER_SAMPLE_CIRCLES: %d problem(s); first: %s', numel(failures), failures{1});
end
if n_checked == 0
    fprintf('TEST_TIER_SAMPLE_CIRCLES: SKIP (nothing generated)\n');
else
    fprintf('TEST_TIER_SAMPLE_CIRCLES: PASS\n');
end
