% TEST_PUBLISHED_AXES
% The y-axes that reproduce_paper draws match the published figures.
%
% Ticks on these panels are computed, not left to MATLAB, because MATLAB's
% automatic limits depend on the axes' size in pixels at the moment they are
% read. The same data gave Figure S5's T3RBT phase panel -6..3 in the session
% that produced the submitted figures and -10..5 in a headless run, and
% Figure 6B's count axis 1000/2000 in one and 500/1000/1500/2000 in the other.
% The values below are read off the submitted figures (2026-12-18).
%
% Requires generated figures: run reproduce_paper(Figures=["6" "10" "S4" "S5"])
% first. A missing figure is a failure, not a skip.

clear;
repo = fileparts(fileparts(mfilename('fullpath')));
addpath(repo); setup_paths;
out = fullfile(repo, 'outputs');

% {figure file, y-axis label, expected YTick}
expected = {
    'figure_s5/Figure_S5.fig',  '{\itT3RBT} phase (h)', [-6 -3 0 3]
    'figure_s5/Figure_S5.fig',  '{\itT3LT} phase (h)',  [-6 -3 0 3]
    'figure_s5/Figure_S5.fig',  '{\itT4RBT} phase (h)', [-20 -10 0 10]
    'figure_s5/Figure_S5.fig',  '{\itfT4} phase (h)',   [-10 -5 0 5]
    'figure_s4/Figure_S4.fig',  '{\itT3LT} phase (h)',  [-30 -15 0 15]
    'figure_s4/Figure_S4.fig',  '{\itT3RBT} phase (h)', [-40 -20 0 20]
    'figure_10/Figure_10.fig',  '{\itfT4} phase (h)',   [-18 -12 -6 0]
    'figure_10/Figure_10.fig',  '{\itT3LT} phase (h)',  [-9 -6 -3 0]
};
for k = 1:size(expected, 1)
    fig = open_generated(fullfile(out, expected{k,1}));
    ax = axes_by_ylabel(fig, expected{k,2});
    assert(isequal(ax.YTick, expected{k,3}), ...
        '%s, %s: YTick %s, published %s', expected{k,1}, expected{k,2}, ...
        mat2str(ax.YTick), mat2str(expected{k,3}));
    close(fig);
end

% Figure 6B: both count axes tick at 1000 and 2000.
fig = open_generated(fullfile(out, 'figure_6', 'Figure_6_combined.fig'));
for xl = ["{\itfT4} phase (h)" "\alpha_{DNS} (h)"]
    ax = findobj(fig, 'Type', 'axes');
    ax = ax(arrayfun(@(a) strcmp(char(a.XLabel.String), xl) && strcmp(char(a.YLabel.String), 'Count') ...
        && numel(findobj(a, 'Type', 'histogram')) > 0 && a.Position(4) > 0.3, ax));
    assert(numel(ax) == 1, 'Figure 6B: expected one count axis labelled %s, found %d', xl, numel(ax));
    assert(isequal(ax.YTick, [1000 2000]), 'Figure 6B (%s): YTick %s, published [1000 2000]', ...
        xl, mat2str(ax.YTick));
end
close(fig);

fprintf('test_published_axes: all %d axes match the published figures\n', size(expected, 1) + 2);

function fig = open_generated(path)
assert(isfile(path), '%s not found: run reproduce_paper first', path);
fig = openfig(path, 'invisible');
end

function ax = axes_by_ylabel(fig, label)
ax = findobj(fig, 'Type', 'axes');
ax = ax(arrayfun(@(a) strcmp(char(strjoin(string(a.YLabel.String), ' ')), label), ax));
assert(numel(ax) == 1, 'expected one axes labelled %s, found %d', label, numel(ax));
end
