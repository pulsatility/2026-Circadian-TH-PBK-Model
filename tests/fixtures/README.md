# tests/fixtures/

Small committed data files so the test suite runs on a fresh clone.

## Why this exists

`data/paper/` holds 657 MB of Monte Carlo runs and is gitignored, so a clone
has no data at all. Before these fixtures, every test that touched real data
either failed or — worse, as `test_legacy_file_loading` did for months —
silently skipped its checks and reported success.

A fixture is the difference between a suite that only its author can run and
one that anyone, or any CI runner, can.

## legacy_figure_3_subsample.mat

500 Monte Carlo samples (~108 KB) subsampled from
`data/paper/figure_4_simulation.mat` (1,000,000 samples, 214 MB).

Deliberately in the **pre-Phase-3.1 "legacy" format**: 34 loose variable
arrays rather than a `results` struct. That is the point — it exercises the
`'legacy'` branch of `load_monte_carlo_results`, which has ~40 call sites and
reads all three large paper runs. Saved as `-v7`, matching the originals.

Every variable is subsampled with the **same indices**, so sample *i* remains a
coherent draw across all 34 arrays. Subsampling each variable independently
would produce rows that never existed — amplitudes from one draw paired with
phases from another — and the test would validate nonsense.

### Rebuilding

```
run('tests/fixtures/make_legacy_fixture.m')
```

Needs `data/paper/`, so only someone with the full runs can do this.

Seeded with `rng(42)`, so the selected samples are identical on every rebuild
(verified: all 34 variables match). The `.mat` file itself is *not* byte-identical
between rebuilds — MATLAB stamps a creation timestamp into the header — so
expect a diff if you regenerate it even when nothing has changed. Do not commit
such a diff without a reason.

## Adding a fixture

`.mat` is gitignored repo-wide; `tests/fixtures/*.mat` is a negated exception
(see `.gitignore`). Keep fixtures small enough that nobody has to think about
their size — well under 1 MB. If one is growing past that, subsample harder
rather than raising the limit.
