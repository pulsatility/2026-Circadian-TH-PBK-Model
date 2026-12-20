% TEST_FIGURE_S_NUMBERING
% Each supplementary generator draws the figure the manuscript gives its
% number, saves under the matching outputs/figure_sN/ folder, and is what
% reproduce_paper draws for label "SN".
%
% WHY THIS EXISTS. On 2026-12-04 every supplementary generator moved up one
% number (S1..S4 -> S2..S5) and generate_figure_6_supplement became S1, to
% match the manuscript. After a shift like that every OLD name still resolves
% -- generate_figure_s1 exists, it just draws a different figure -- so
% test_function_resolution cannot tell a stale caller from a correct one. This
% test pins number -> content instead: if someone renumbers again, or a file
% is renamed without its body, the plotting call or the folder will disagree
% with the number and this throws.
%
% Static: reads the source, needs no data/. Fast tier.
%
% Usage:
%   run('tests/test_figure_s_numbering.m')

fprintf('=== Supplementary figure numbering ===\n\n');

test_root = fileparts(mfilename('fullpath'));
repo_root = fileparts(test_root);

% {number, what the manuscript calls it, a call only that figure's generator makes}
expected = { ...
    1, 'alpha/beta parameter distributions', 'plot_alpha_raw_pair(';
    2, 'liver/RB tissue relationships',      'plot_liver_rb_tissue_relationships(';
    3, 'Bode vs ODE verification',           'plot_bode_vs_ode_scatter(';
    4, 'IC-dominated frequency response',    '''Tier'',         ''intra''';
    5, 'EC-dominated frequency response',    '''Tier'',         ''extra''' };

failures = {};
for k = 1:size(expected, 1)
    n = expected{k, 1};
    gen_name = sprintf('generate_figure_s%d', n);
    gen_file = fullfile(repo_root, 'lib', 'visualization', [gen_name '.m']);

    if ~isfile(gen_file)
        failures{end+1} = sprintf('S%d: %s missing', n, gen_name); %#ok<SAGROW>
        continue;
    end
    src = fileread(gen_file);

    % Function name matches file name (MATLAB would bind the file name anyway,
    % but a mismatched declaration means a half-finished rename).
    if ~contains(src, sprintf('function fig = %s(', gen_name))
        failures{end+1} = sprintf('S%d: %s does not declare function %s', n, gen_name, gen_name); %#ok<SAGROW>
    end
    % Draws the right content.
    if ~contains(src, expected{k, 3})
        failures{end+1} = sprintf('S%d (%s): %s does not contain %s', ...
            n, expected{k, 2}, gen_name, expected{k, 3}); %#ok<SAGROW>
    end
    % Saves under its own number. S1-S3 name the folder directly; S4/S5 pass
    % FigureName, which generate_figure_10 lowercases into the folder name.
    if ~(contains(src, sprintf('''figure_s%d''', n)) || contains(src, sprintf('''Figure_S%d''', n)))
        failures{end+1} = sprintf('S%d: %s does not save under figure_s%d', n, gen_name, n); %#ok<SAGROW>
    end
    % No other S-number's folder or file name leaks into the code lines.
    code = strjoin(regexprep(strsplit(src, newline), '^\s*%.*$', ''), newline);
    others = setdiff(1:5, n);
    for m = others
        if contains(code, sprintf('figure_s%d''', m)) || contains(code, sprintf('Figure_S%d''', m)) ...
                || contains(code, sprintf('Figure_S%d_combined', m))
            failures{end+1} = sprintf('S%d: %s code mentions S%d''s output', n, gen_name, m); %#ok<SAGROW>
        end
    end

    % reproduce_paper maps the label "SN" to this generator.
    plan_row = regexp(fileread(fullfile(repo_root, 'reproduce_paper.m')), ...
        sprintf('"S%d",\\s*@(\\w+)', n), 'tokens', 'once');
    if isempty(plan_row) || ~strcmp(plan_row{1}, gen_name)
        failures{end+1} = sprintf('S%d: reproduce_paper does not map "S%d" to %s', n, n, gen_name); %#ok<SAGROW>
    end

    fprintf('  checked S%d  %-36s %s\n', n, expected{k, 2}, gen_name);
end

% Nothing beyond S5, and the pre-renumbering name is gone.
if isfile(fullfile(repo_root, 'lib', 'visualization', 'generate_figure_s6.m'))
    failures{end+1} = 'generate_figure_s6 exists but the manuscript has no Figure S6';
end
if isfile(fullfile(repo_root, 'lib', 'visualization', 'generate_figure_6_supplement.m'))
    failures{end+1} = 'generate_figure_6_supplement.m still exists (renamed generate_figure_s1 on 2026-12-04)';
end

if ~isempty(failures)
    fprintf('\n');
    fprintf('  FAIL  %s\n', failures{:});
    error('TEST_FIGURE_S_NUMBERING: FAIL (%d problem(s))', numel(failures));
end
fprintf('\nTEST_FIGURE_S_NUMBERING: PASS\n');
