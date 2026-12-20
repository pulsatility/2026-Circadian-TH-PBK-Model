# tests/

```
matlab -batch "setup_paths; addpath('tests'); run_all_tests"
```

Exits 0 when everything passes and 1 when anything fails, so it can gate a push.

_Current as of 2026-12-18._

## Tiers

| Tier | Tests | Time | Needs |
|---|---|---|---|
| `fast` | 11 | ~20 s | nothing beyond the repo |
| `slow` | 10 | minutes | `data/paper/`, generated figures, or a model solve |

```
run_all_tests('Tier', 'fast')    % about 20 s, no data needed
run_all_tests('Stop', true)      % halt at the first failure
```

The fast tier runs on a fresh clone because it uses `tests/fixtures/` (108 KB,
committed) rather than the 657 MB in `data/paper/`. See
`tests/fixtures/README.md`.

## What each test covers

| Test | Tier | Covers |
|---|---|---|
| `test_model_invariants` | fast | Linearity, superposition, stability, DC gain, `PHASE_MOD` |
| `test_legacy_file_loading` | fast | The archived runs' loose-variable `.mat` layout loads and converts |
| `test_figure_generation` | fast | Figure 4 composite builds and saves; 2×2 panel layout, PAR colorbar and log-axis ticks |
| `test_fT3_source_contributions` | fast | Per-process fT3 waves add up to the saved Bode output; fair-split share stays in [0, 1] and agrees with the size comparison on who leads |
| `test_initialize_pbk_model` | fast | Model setup and parameter counts |
| `test_generate_monte_carlo_scenarios` | fast | Sampling, seeding, phase ranges |
| `test_function_resolution` | fast | The right function wins on the path; retired names no longer resolve |
| `test_figure_s_numbering` | fast | Each `generate_figure_sN` draws the manuscript's Figure SN, saves under `figure_sN/`, and is what `reproduce_paper` draws for "SN" |
| `test_folder_creation` | fast | Just-in-time output folders |
| `test_output_path_resolution` | fast | `outputs/` resolves against the repo root, not the working directory |
| `test_core_functions` | slow | End-to-end pipeline at n=10 |
| `test_figure_2_layout` | slow | Figure 2 arrow legend + compass grid geometry (errors if the `.fig` is older than the generator) |
| `test_figure_2_sweep` | slow | The Figure 2 parameter sweep reproduces the published Panel G coordinates |
| `test_run_monte_carlo` | slow | A seeded run is exactly reproducible, a saved run loads back, and drawing Figure S3 for it never touches the deposited ODE cache |
| `test_axis_terminology` | slow | amplitude (Fig 7/8/S2) vs magnitude (Fig 10/S4/S5); (%) labels backed by scaled data |
| `test_tier_sample_circles` | slow | Fig 7/8/S2 sample circles each sit on a plotted point |
| `test_figure_line_style` | slow | no line under 1 pt in any composite; no solid gridline behind the dashed 1/day line (Fig 10/S4/S5) |
| `test_figure_10_layout` | slow | Figure 10, S4 and S5 layout invariants (skips any not yet generated) |
| `test_figure_3_ranges` | slow | PAR/phase/alpha/beta ranges quoted in the manuscript, and which filter produces each |
| `test_published_axes` | slow | Fig 6B, 10, S4, S5 y-axis ticks match the submitted figures |
| `test_beta_group_parity` | slow | Figure 6 G/H/I selection: regression-locked counts, shared-helper sharing, bin conservation |

## Writing a test here

Two rules, both learned the hard way.

**Fail by throwing.** `return` exits a MATLAB script with status 0, so a test
that bails out that way reports success no matter what it printed. Both
`test_legacy_file_loading` and `test_figure_generation` sat green for months
this way — the second was also calling a function that had not existed since
`b2f3736`, which nobody saw because it never got that far. Use `error()` or
`rethrow(ME)`.

**Anchor paths to the repo root**, not the working directory:

```matlab
test_root = fileparts(mfilename('fullpath'));
repo_root = fileparts(test_root);
```

`run()` sets the working directory to the script's own folder, so a relative
path silently resolves under `tests/` and every file looks missing — which
makes a test skip everything and pass vacuously.

Then add it to the `suite` table in `run_all_tests.m` with its tier.
