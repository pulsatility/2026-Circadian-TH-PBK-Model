% MAKE_LEGACY_FIXTURE Rebuild the committed legacy-format test fixture.
%
% Subsamples data/paper/figure_4_simulation.mat (1,000,000 samples, 214 MB)
% down to 500 samples (~108 KB) so the test suite can run on a fresh clone,
% which has no data/ directory at all.
%
% You only need this if the fixture is lost or the legacy format changes.
% Requires data/paper/, which is gitignored -- see data/README.md.
%
% Usage:
%   run('tests/fixtures/make_legacy_fixture.m')

% Build a small legacy-format fixture by subsampling the full Figure 4 run.
% Every variable is subsampled with the SAME indices, so sample i stays a
% coherent draw across all 34 arrays -- picking per-variable would produce
% rows that never existed.
% Anchor to the repo root from this file's own location, so the script works
% from any working directory.
here = fileparts(mfilename('fullpath'));
root = fileparts(fileparts(here));
src  = fullfile(root, 'data', 'paper', 'figure_4_simulation.mat');
dst  = fullfile(root, 'tests', 'fixtures', 'legacy_figure_3_subsample.mat');

N_KEEP = 500;
data = load(src);
names = fieldnames(data);

n_full = numel(data.(names{1}));
rng(42);                                  % deterministic fixture
idx = sort(randperm(n_full, N_KEEP));

out = struct();
for i = 1:numel(names)
    v = data.(names{i});
    if numel(v) ~= n_full
        error('Variable %s has %d elements, expected %d', names{i}, numel(v), n_full);
    end
    out.(names{i}) = v(idx);
end

% Save as v7 (same format family as the original), not v7.3.
save(dst, '-struct', 'out', '-v7');

info = dir(dst);
fprintf('wrote %s\n', dst);
fprintf('  variables: %d\n', numel(fieldnames(out)));
fprintf('  samples:   %d (from %d)\n', N_KEEP, n_full);
fprintf('  size:      %.1f KB\n', info.bytes/1024);
