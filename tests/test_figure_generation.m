% TEST_FIGURE_GENERATION
% Quick test script to verify the new figure generation workflow
%
% Tests:
% 1. Config loading
% 2. Loading new structured format results
% 3. Generating the Figure 4 composite
%
% Run this to verify everything works before running full Monte Carlo

clear; clc;

fprintf('=== Testing Figure Generation Workflow ===\n\n');

%% Test 1: Load configuration
fprintf('Test 1: Loading filtering bounds configuration...\n');
try
    bounds = config_filtering_bounds();
    assert(bounds.fT3B_phase_min == -45, 'fT3B_phase_min incorrect');
    assert(bounds.ratio_max == 3, 'ratio_max incorrect');
    fprintf('✓ Config loaded successfully\n\n');
catch ME
    fprintf('✗ Failed: %s\n', ME.message);
    rethrow(ME);
end

%% Test 2: Locate a results file
% Prefer the committed fixture, which is in git and therefore present on a
% fresh clone. The old list below it named files that exist nowhere in this
% repo -- figure_three_scenario_simulation.mat and friends were never produced
% under those names -- so this check never found anything and the test bailed
% out every time. Because it bailed with `return`, it exited 0 and reported
% success, exactly like test_legacy_file_loading did.
fprintf('Test 2: Locating a results file...\n');
test_root = fileparts(mfilename('fullpath'));
repo_root = fileparts(test_root);

candidates = {
    fullfile(repo_root, 'tests', 'fixtures', 'legacy_figure_3_subsample.mat'), ...
    fullfile(repo_root, 'data', 'paper', 'figure_4_simulation.mat'), ...
    fullfile(repo_root, 'data', 'paper', 'figure_6_simulation.mat')
};

found_file = '';
for i = 1:length(candidates)
    if isfile(candidates{i})
        found_file = candidates{i};
        break;
    end
end

if isempty(found_file)
    error('testFigureGeneration:noResults', ...
        ['No Monte Carlo results found. Looked for:\n  %s\n' ...
         'The first is committed and should always exist; if it does not, ' ...
         'see tests/fixtures/README.md.'], strjoin(candidates, '\n  '));
else
    fprintf('✓ Found results file: %s\n\n', found_file);
end

%% Test 3: Load results
fprintf('Test 3: Loading Monte Carlo results...\n');
try
    results = load_monte_carlo_results(found_file, 'ApplyPhaseMod', true);
    n_samples = length(results.outputs.phase_change.fT4B);
    fprintf('✓ Loaded %d samples successfully\n\n', n_samples);
catch ME
    fprintf('✗ Failed to load: %s\n', ME.message);
    rethrow(ME);
end

%% Test 4: Generate Figures 3a and 3b
fprintf('Test 4: Generating Figures 3a and 3b...\n');
try
    % Create test output folder.
    %
    % Resolve it the same way the generator will. A relative OutputFolder
    % resolves against the REPO ROOT (see resolve_output_folder), not against
    % the working directory, and run() sets cwd to tests/. Checking a
    % cwd-relative path here would look for the figure in tests/test_outputs/
    % while the generator wrote it to <repo>/test_outputs/ -- which passed
    % only as long as a stale tests/test_outputs/ from an older run existed.
    test_output = resolve_output_folder('test_outputs');
    if ~exist(test_output, 'dir')
        mkdir(test_output);
    end

    % Generate the figure.
    %
    % This called generate_figures_3ab until 2026-08-23. That function was
    % renamed to generate_figure_4 in b2f3736 and the two separate panels
    % became ONE composite written as Figure_4_combined.{fig,png} into a
    % figure_4/ subfolder. The test was never updated, so it had been calling
    % a function that does not exist -- invisibly, because Test 2 always
    % bailed out before reaching this line.
    %
    % 2026-09-12: the composite dropped from six panels (2x3) to three (3x1);
    % 2026-10-08: it grew to four (2x2), adding the fT3-source share as C;
    % 2026-11-24: it grew to five, adding fT4B phase by fT3 source as E,
    % centred in a third row.
    % The filename and subfolder are unchanged, so the assertion below still
    % pins the right artifact.
    % Keep the figure open (CloseFigures false) so the layout itself can be
    % checked -- asserting only that a .fig landed on disk would stay green if
    % a panel silently disappeared, which is exactly the change being made here.
    fig4 = generate_figure_4(results, ...
        'OutputFolder', test_output, ...
        'CloseFigures', false);

    % Verify the composite was created. generate_figure_4 creates a
    % 'figure_4' subfolder inside OutputFolder.
    expected_fig = fullfile(test_output, 'figure_4', 'Figure_4_combined.fig');
    assert(isfile(expected_fig), ...
        'Figure 4 composite not saved (expected %s)', expected_fig);

    % Pin the panel count and arrangement: Figure 4 is a 3x4 grid of
    % two-column panels (A polar projection, B beta-ratio scatter, C share of
    % the fT3 rhythm made by IC, D beta-beta scatter shaded by PAR, and E --
    % centred in row 3 -- fT4B phase for DNS-led over IC-led, in a nested 2x1
    % layout).
    tls = findobj(fig4, 'Type', 'tiledlayout');
    tl4 = tls(arrayfun(@(t) isa(t.Parent, 'matlab.ui.Figure'), tls));
    tlE = tls(arrayfun(@(t) isa(t.Parent, 'matlab.graphics.layout.TiledChartLayout'), tls));
    assert(isscalar(tl4) && isscalar(tlE), ...
        'Expected one top-level and one nested tiledlayout in Figure 4 (found %d)', numel(tls));
    assert(isequal(tl4.GridSize, [3 4]), ...
        'Figure 4 should be a 3x4 grid (got %dx%d)', ...
        tl4.GridSize(1), tl4.GridSize(2));
    assert(isequal(tlE.GridSize, [2 1]) && tlE.Layout.Tile == 10 && ...
        isequal(tlE.Layout.TileSpan, [1 2]), ...
        'Figure 4 panel E should be a 2x1 stack centred in row 3 (tile 10, span 1x2)');

    % One polaraxes (panel A), three cartesian axes (panels B, C, D) and E's
    % two stacked axes. Panel C also carries a transparent overlay axes for
    % its top "from DNS" scale (tag fT3ShareDNSAxis); it is part of C, not a
    % panel of its own.
    n_polar = numel(findobj(fig4, 'Type', 'polaraxes'));
    n_E     = numel(findobj(tlE, 'Type', 'axes'));
    n_cart  = numel(findobj(fig4, 'Type', 'axes', '-not', 'Tag', 'fT3ShareDNSAxis')) - n_E;
    n_dns   = numel(findobj(fig4, 'Type', 'axes', 'Tag', 'fT3ShareDNSAxis'));
    assert(n_dns == 1, ...
        'Figure 4 panel C should have one top DNS-share axis (found %d)', n_dns);
    assert(n_polar == 1, ...
        'Figure 4 panel A should be the only polaraxes (found %d)', n_polar);
    assert(n_cart == 3, ...
        'Figure 4 should have exactly 3 cartesian panels B, C and D (found %d)', n_cart);
    assert(n_E == 2, 'Figure 4 panel E should have 2 stacked axes (found %d)', n_E);

    % Panel letters are drawn as annotations; exactly A-E and nothing else.
    % findall, not findobj: annotation objects live on a hidden-handle axes, so
    % findobj skips them and returns an empty GraphicsPlaceholder.
    letters = sort(string({findall(fig4, 'Type', 'textboxshape').String}));
    assert(isequal(letters, ["A" "B" "C" "D" "E"]), ...
        'Figure 4 panel letters should be A-E (got %s)', strjoin(letters, ', '));

    % D is shaded by PAR on a colorbar, not split into two colours with a
    % legend; the colorbar must span exactly the admissible PAR range.
    cb = findobj(fig4, 'Type', 'colorbar');
    assert(isscalar(cb), 'Figure 4 should have one colorbar (panel D; found %d)', numel(cb));
    assert(max(abs(cb.Limits - log10([bounds.ratio_min bounds.ratio_max]))) < 1e-9, ...
        'Panel D colorbar should span the admissible PAR range');

    % Pin the log-axis tick treatment. These are cosmetic rules that would
    % regress silently: before 2026-09-12 a bare `axis tight` left the
    % beta-beta panel (C then, D now) without its 10^3 tick (data maxed at
    % 997.5, just inside the decade) and panel B with only 3 ticks across ~12
    % decades. Below, axC is that beta-beta panel, whatever its letter.
    %
    % Identify the panels by their x-label rather than by child order, which
    % findobj returns in reverse creation order and is easy to get backwards.
    cart = findobj(fig4, 'Type', 'axes', '-not', 'Tag', 'fT3ShareDNSAxis');
    cart = setdiff(cart, findobj(tlE, 'Type', 'axes'), 'stable');   % E is pinned above
    xlabels = string(arrayfun(@(a) string(a.XLabel.String), cart));
    % B's x label is the beta ratio, written '\beta_{T4 DNS} / \beta_{IC}'
    % since 2026-12-04 (it used to contain the word "ratio").
    axB = cart(contains(xlabels, "/"));
    axC = cart(~contains(xlabels, "/") & ~contains(xlabels, "rhythm"));
    assert(isscalar(axB) && isscalar(axC), ...
        'Could not identify panels B and D by x-label');

    % Log axes sit on exact powers of 10 so the enclosing decade tick is always
    % reachable. Panel C's x-axis is the exception: its lower limit is pulled in
    % to 0.5 ('XLimMin') to drop the dead half-decade below the data, which
    % starts at 0.93.
    for spec = {axB, 'X'; axC, 'Y'}'
        [a, which_ax] = spec{:};
        lim = get(a, [which_ax 'Lim']);
        assert(all(abs(log10(lim) - round(log10(lim))) < 1e-9), ...
            'Panel %s axis limits [%g %g] are not whole decades', ...
            which_ax, lim(1), lim(2));
    end
    assert(abs(axC.XLim(1) - 0.5) < 1e-9, ...
        'Panel C x-axis should start at 0.5 (got %g)', axC.XLim(1));
    assert(abs(log10(axC.XLim(2)) - round(log10(axC.XLim(2)))) < 1e-9, ...
        'Panel C x-axis upper limit should still be a whole decade (got %g)', axC.XLim(2));

    % Panel C keeps 10^3: the beta data maxes just under 1000, and the whole
    % point of snapping limits out is that this tick survives.
    assert(any(abs(axC.XTick - 1e3) < 1e-6), ...
        'Panel C x-axis lost its 10^3 tick');
    assert(any(abs(axC.YTick - 1e3) < 1e-6), ...
        'Panel C y-axis lost its 10^3 tick');

    % Panel B needs enough ticks to read a position off; 3 across 12 decades
    % was the bug.
    assert(numel(axB.XTick) >= 6, ...
        'Panel B x-axis has only %d ticks; too sparse to read', numel(axB.XTick));

    % Panel B blanks its lowest x-tick LABEL (tick mark kept, text hidden) --
    % same convention as plot_phase_relationship's 'BlankOutermostYTick'.
    assert(isempty(strtrim(axB.XTickLabel{1})), ...
        'Panel B should blank its lowest x-tick label');
    assert(numel(axB.XTickLabel) == numel(axB.XTick), ...
        'Panel B blanked a tick instead of just its label');

    % Panel C's lowest y-label is NOT blanked: 1e-3 is a real data boundary
    % (beta IC bottoms out there exactly), and pulling the x-axis in to 0.5
    % freed the bottom-left corner it used to collide in.
    assert(~isempty(strtrim(axC.YTickLabel{1})), ...
        'Panel C should label its lowest y-tick (10^{-3})');
    assert(any(abs(axC.YTick - 1e-3) < 1e-12), ...
        'Panel C y-axis lost its 10^{-3} tick');
    assert(numel(axC.YTickLabel) == numel(axC.YTick), ...
        'Panel C tick labels and ticks are out of sync');

    % Minor ticks stay off: once limits are decade-aligned, minor ticks at
    % 2..9 of every decade merge into a solid band along the spines.
    assert(strcmp(axB.XAxis.MinorTick, 'off'), ...
        'Panel B minor x-ticks should be off');
    assert(strcmp(axC.XAxis.MinorTick, 'off') && strcmp(axC.YAxis.MinorTick, 'off'), ...
        'Panel C minor ticks should be off');

    close(fig4);

    fprintf('✓ Figures generated and saved successfully\n\n');
catch ME
    fprintf('✗ Failed to generate figures: %s\n', ME.message);
    fprintf('  Stack trace:\n');
    for i = 1:length(ME.stack)
        fprintf('    %s (line %d)\n', ME.stack(i).name, ME.stack(i).line);
    end
    rethrow(ME);
end

%% Test 5: Direct plotting function
fprintf('Test 5: Testing plot_3d_scatter_phase_magnitude directly...\n');
try
    fig = plot_3d_scatter_phase_magnitude(results, ...
        'FilterBounds', false, ...
        'Title', 'Test Plot');

    % Verify figure was created
    assert(isvalid(fig), 'Figure handle invalid');

    close(fig);
    fprintf('✓ Direct plotting function works\n\n');
catch ME
    fprintf('✗ Failed: %s\n', ME.message);
    rethrow(ME);
end

%% Summary
fprintf('===========================================\n');
fprintf('All tests passed successfully!\n');
fprintf('===========================================\n\n');

fprintf('Key features verified:\n');
fprintf('  ✓ Configuration loading\n');
fprintf('  ✓ Results file loading (new structured format)\n');
fprintf('  ✓ Phase modulation application\n');
fprintf('  ✓ Figure 4 composite generation (A-D 2x2 plus E centred below: polar, beta ratio, fT3 source share, beta-beta, fT4B by source)\n');
fprintf('  ✓ File saving\n');
fprintf('  ✓ Direct plotting function\n\n');


