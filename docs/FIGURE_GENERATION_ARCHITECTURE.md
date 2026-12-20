# How the figures are made

_Current as of 2026-12-18._

This is the map from model to figure. To run it, see the
[README](../README.md); for any one function, `help <function_name>`.

## Pipeline

```
initialize_pbk_model            parameters and initial state (models/)
  -> setup_state_space_matrices ode15s to day 1000, fsolve to the steady state,
                                linearised A matrix (lib/analysis/)
  -> generate_monte_carlo_parameters
                                samples amplitudes (beta) and phases (alpha) of
                                the circadian inputs, by scenario
                                (lib/data_generation/)
  -> run_bode_monte_carlo       per sample: B and C matrices, ss, bode at
                                1/24 h; phase and relative amplitude of every
                                output (lib/analysis/)
  -> generate_figure_N          reads the results and draws figure N
                                (lib/visualization/)
```

`run_monte_carlo(scenario, ...)` wraps the first four steps and saves a seeded
run. `reproduce_paper` calls the generators, on the archived runs or on new
ones. Figure 2 does not sample at all: `compute_figure_2_parameter_sweep`
oscillates one model parameter at a time, and `build_figure_2_panels` draws
its compass tiles and Panel G before `generate_figure_2` assembles them.

## Which run feeds which figure

| Scenario | What oscillates | Figures |
|---|---|---|
| none | one parameter at a time | 2 |
| `figure_3` | T3 and T4 de novo synthesis only, one shared phase; only T4's amplitude is sampled | 3 |
| `figure_4` | T3 and T4 de novo synthesis and intrathyroidal conversion, one shared phase | 4 |
| `figure_5` | the same inputs, independent phases | 5 |
| `figure_6` | every synthesis and conversion process, independent phases | 6, 7, 8, 9, 10, S1-S5 |

Figures 4, 5, 6 and S1 also read the `figure_4` run, because they colour
points by whether fT4 falls inside Figure 4's fT4 phase range
(`load_figure4_t4_range`). Figures 9, 10, S4 and S5 draw three representative
samples of the `figure_6` run, chosen by `select_tier_samples`. Figure S3
compares Bode against full ODE solutions for every valid sample of that run,
cached in `data/paper/figure_s3_ode_cache.mat`. That file is only read: `load_ode_cache` uses it
when it matches the run being drawn, and any other run is solved and cached
in `data/current/figure_s3_ode_cache.mat`.

`reproduce_paper`'s `figure_plan` holds this table as code.

## Results files

`run_bode_monte_carlo` returns a `results` struct:

- `results.inputs`: the sampled amplitudes and phases, and `inputs.metadata`
  (scenario, seed, sampling ranges);
- `results.outputs.phase_change.<output>`: phase in degrees;
- `results.outputs.percentage_change.<output>`: relative amplitude, as a
  fraction (see below);
- `results.derived`: amplitude ratios such as `fT3_to_fT4_ratio` (PAR);
- `results.metadata`: sample count, frequency and steady-state levels.

The ten outputs are free, total and tissue T4 and T3: `fT4B`, `fT3B`,
`fT4T`, `fT3T`, `TotalT4B`, `TotalT3B`, `T4RBT`, `T3RBT`, `T4LT`, `T3LT`.

The archived `figure_4`, `figure_5` and `figure_6` runs predate this struct:
they hold loose variables. `load_monte_carlo_results` detects that layout and
converts it (`convert_legacy_results`), so every generator reads both.

## Figure style

All figures are drawn at their printed size: 6.93 in wide, at most 8.75 in tall,
Arial 8 pt, panel letters 10 pt bold, lines at least 1 pt. These values live
only in `config/config_pbk_analysis.m`; the figure-specific `config_*.m` files
inherit from it. Every generator uses the same four helpers, in order:

1. `new_paper_figure` creates an invisible figure at the exact size. A visible
   one in a headless session is clamped to the virtual screen.
2. `apply_figure_typography` applies the type rules to the finished figure.
3. `place_panel_letters` puts each letter just above the top-left of its
   panel's outer box, aligned by row and column.
4. `save_figure_composite` writes `.fig`, `.png` and `.tif` (LZW, RGB).

Where a figure picks its own y-axis ticks (Figure 6B's counts, the Bode panels
of Figures 10, S4 and S5), it computes them from the plotted data, never from
MATLAB's automatic limits: those depend on the axes' pixel size when read, so
the same data could get different axes in another session (as of 2026-12-20).
`test_published_axes` pins those ticks to the submitted figures.

Labels follow `param_label`: the process is a subscript and the unit is the
only bracket, as in `α_DNS (h)` or `β_T4 DNS / β_IC`. Colours are in
[COLOR_PALETTE.md](COLOR_PALETTE.md).

## Amplitude vs magnitude

The two words name different things, and the axes use them accordingly.

| Word | Means | Axes |
|---|---|---|
| amplitude | one signal's peak deviation from its own mean, relative to that mean | Figures 7, 8, S2 |
| magnitude | the system gain \|H(jω)\| across frequency | Figures 10, S4, S5 |

`percentage_change` looks like a Bode gain but is not one: `create_B_matrix`
builds B from the sampled betas, so the input size is already in it, and
dividing by the steady state gives `(peak - mesor) / mesor`. Despite its name
the field holds a fraction; plots multiply by 100 when they draw it.
`test_axis_terminology` reads the plotted values back to check that scaling.
PAR is the ratio of two such amplitudes, fT3 over fT4.

## Sample selection

`config_filtering_bounds` sets which samples count as physiological (phase and
PAR bounds). `select_beta_groups` applies them and splits the valid samples by
Figure 4's fT4 phase range; the Figure 6 beta panels and the density view in
`inspect_beta_density` both use it. On `figure_6_simulation.mat` it gives:

| Quantity | Value |
|---|---|
| valid samples | 17,092 of 1,000,000 |
| inside Figure 4's fT4 phase range | 6,134 |
| outside it | 10,958 |
| Figure 4's fT4 phase range | [-58.82°, -4.84°] |

`test_beta_group_parity` pins these counts.

## Phases

- Every phase is folded into [-180°, 180°] by `PHASE_MOD`, exactly once. It
  treats a phase and its antiphase as the same (179.9° becomes -0.1°), which
  is intended: T4 input phases are built as `PHASE_MOD(alpha_T3 - 180)`.
  Generators check whether the loader already applied it.
- Conversion phases are named from T3's side, because conversion makes T3:
  `alpha_T3_intrathyroidal`, `alpha_T3_RB`, `alpha_T3_liver`. Synthesis is
  `alpha_T4_de_novo_synthesis`.

## Where output goes

Every generator takes `'OutputFolder'`, default `'outputs'`. A relative folder
resolves against the repo root (`resolve_output_folder`), not the working
directory, so a script gives the same result wherever it is run from.

```
outputs/
  figure_2/ ... figure_10/, figure_s1/ ... figure_s5/   the paper's figures
  figure_2_compass/       Figure 2's tiles and Panel G (inputs to Figure 2)
  exploratory/            output of workflows/utilities/reference/, not in the paper
```

## Tests

`tests/run_all_tests` runs everything; `run_all_tests('Tier','fast')` runs the
tests that need no data (about 15 s). See [tests/README.md](../tests/README.md).
