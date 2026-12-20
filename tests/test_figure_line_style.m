% TEST_FIGURE_LINE_STYLE
% No line in a paper figure is thinner than 1 pt, and no solid gridline sits
% behind the dashed circadian line.
%
% WHY THIS EXISTS. MATLAB draws histogram outlines at 0.5 pt unless told
% otherwise, so a new panel falls under the journal's 1 pt minimum by default.
%
% Requires generated figures. Anything not generated is SKIPPED.
%
% Usage:
%   run('tests/test_figure_line_style.m')

clear; clc;
fprintf('=== Figure line style ===\n\n');

repo_root = fileparts(fileparts(mfilename('fullpath')));
figures = {'figure_2/Figure_2_combined', 'figure_3/Figure_3_combined', ...
    'figure_4/Figure_4_combined', 'figure_5/Figure_5_combined', ...
    'figure_6/Figure_6_combined', 'figure_7/Figure_7_combined', ...
    'figure_8/Figure_8_combined', 'figure_9/Figure_9_combined', ...
    'figure_10/Figure_10', 'figure_s1/Figure_S1_combined', ...
    'figure_s2/Figure_S2_combined', 'figure_s3/Figure_S3_combined', ...
    'figure_s4/Figure_S4', 'figure_s5/Figure_S5'};
bode_figures = {'figure_10/Figure_10', 'figure_s4/Figure_S4', 'figure_s5/Figure_S5'};
min_width_pt = 1;
outlined = {'line', 'histogram', 'bar', 'constantline', 'axes'};
failures = {};
n_checked = 0;

for i = 1:numel(figures)
    fig_path = fullfile(repo_root, 'outputs', [figures{i} '.fig']);
    if ~exist(fig_path, 'file')
        fprintf('  SKIP  %s: not generated\n', figures{i});
        continue;
    end
    f = openfig(fig_path, 'invisible');

    for h = findall(f, '-property', 'LineWidth')'
        if ~ismember(h.Type, outlined), continue; end
        % Not drawn: hidden or colourless axes, marker-only lines.
        if strcmp(h.Type, 'axes') && (strcmp(h.Visible, 'off') || ...
                (strcmp(h.XColor, 'none') && strcmp(h.YColor, 'none')))
            continue;
        end
        if strcmp(h.Type, 'line') && strcmp(h.LineStyle, 'none'), continue; end
        if h.LineWidth < min_width_pt - 1e-6
            failures{end+1} = sprintf('%s: %s at %.2f pt', ...
                figures{i}, h.Type, h.LineWidth); %#ok<SAGROW>
        end
    end

    if ismember(figures{i}, bode_figures)
        dashed = findall(f, 'Type', 'constantline');
        if numel(dashed) ~= 12
            failures{end+1} = sprintf('%s: %d circadian lines, expected 12', ...
                figures{i}, numel(dashed)); %#ok<SAGROW>
        end
        % Read the PNG, not the grid properties: MATLAB can report the
        % gridline off and still draw it.
        img = double(imread(fullfile(repo_root, 'outputs', [figures{i} '.png'])));
        [h_px, w_px, ~] = size(img);
        for dash = dashed'
            ax = ancestor(dash, 'axes');
            ax.Units = 'normalized';
            pos = ax.InnerPosition;
            xl = log10(ax.XLim);
            col = round(w_px * (pos(1) + pos(3) * (0 - xl(1)) / diff(xl)));
            rows = round(h_px * (1 - pos(2) - pos(4) * 0.95)) : ...
                   round(h_px * (1 - pos(2) - pos(4) * 0.05));
            % A reopened figure lays out ~10 px off its PNG, so find the line:
            % the middle of the dark columns nearby.
            near = col + (-20:20);
            dark = mean(all(img(rows, near, :) < 130, 3), 1);
            dash_dark = max(dark);
            px = squeeze(img(rows, round(median(near(dark >= 0.9 * dash_dark))), :));
            gap_gray = mean(all(abs(px - 204) < 12, 2));   % grid colour [0.8 0.8 0.8]
            if dash_dark < 0.2
                failures{end+1} = sprintf('%s: dashed line not found at 1/day', ...
                    figures{i}); %#ok<SAGROW>
            elseif gap_gray > 0.15
                failures{end+1} = sprintf('%s: gridline behind the circadian line', ...
                    figures{i}); %#ok<SAGROW>
            end
        end
    end
    close(f);
    n_checked = n_checked + 1;
    fprintf('  checked %s\n', figures{i});
end

if ~isempty(failures)
    fprintf('  FAIL  %s\n', strjoin(unique(failures), sprintf('\n  FAIL  ')));
    error('testFigureLineStyle:failures', ...
        'TEST_FIGURE_LINE_STYLE: %d problem(s); first: %s', numel(failures), failures{1});
end
if n_checked == 0
    fprintf('TEST_FIGURE_LINE_STYLE: SKIP (nothing generated)\n');
else
    fprintf('TEST_FIGURE_LINE_STYLE: PASS\n');
end
