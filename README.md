# Circadian thyroid hormone PBK model

MATLAB code for:

> Bagga AD, Johnson BP, Zhang Q. Control Theory and Physiologically Based
> Kinetic Modeling Identify Potential Mechanisms of Thyroid Hormone Circadian
> Rhythm. 2026.

The model is the human thyroid hormone PBK model of
[Bagga et al. (2023)](https://doi.org/10.3389/fendo.2023.1168663). Here it is
linearised at steady state, and its 24 h frequency response gives the phase
and amplitude of every hormone rhythm. Monte Carlo sampling over the phases
and amplitudes of the circadian inputs then shows which combinations reproduce
the human fT4 and fT3 rhythms.

## Requirements

- MATLAB (tested on R2026a)
- Control System Toolbox
- Optimization Toolbox

`reproduce_paper` checks for both toolboxes before it starts.

## Reproduce the figures

1. Download the simulation data (below) into `data/paper/`.
2. In MATLAB, from this folder:

   ```matlab
   reproduce_paper
   ```

This draws Figures 2-10 and S1-S5 into `outputs/figure_<n>/` as `.fig`,
`.png` and `.tif`. It takes about 7 minutes on an Apple M4 Pro. To draw only
some of them:

```matlab
reproduce_paper(Figures=["4" "S3"])
```

Figure 2 needs no data: it is computed from the model each time (about a
minute).

## Run your own simulations

```matlab
reproduce_paper(Simulate=true)
```

This runs a new seeded Monte Carlo for each scenario (10,000 samples each by
default, about 2.5 minutes per scenario) and draws the figures from those runs
instead of the archived ones. With the defaults the whole thing takes about
20 minutes, most of it Figure S3, which checks the Bode results against full
ODE solutions of every valid sample. The paper used 1,000,000 samples per scenario:

```matlab
reproduce_paper(Simulate=true, Samples=1e6, Seed=1)
```

Runtime grows linearly with the sample count. Runs are saved to `data/current/`
and reused if you ask for the same scenario, sample count and seed again.

To run a single scenario and work with the results directly:

```matlab
setup_paths
results = run_monte_carlo('figure_6', Samples=1e4, Seed=1);
generate_figure_7(results)
```

`help run_monte_carlo` lists the scenarios and the sampling options (phase
ranges, amplitude distributions) it passes on to
`generate_monte_carlo_parameters`.

| Scenario | What oscillates | Figures |
|---|---|---|
| `figure_3` | T3 and T4 de novo synthesis only, one shared phase; only T4's amplitude is sampled | 3 |
| `figure_4` | T3 and T4 de novo synthesis and intrathyroidal conversion, one shared phase | 4 |
| `figure_5` | the same inputs, independent phases | 5 |
| `figure_6` | every synthesis and conversion process, independent phases | 6-10, S1-S5 |

A seeded run gives the same numbers for the same scenario, sample count, seed
and MATLAB release. The archived runs predate seeding, so a new run matches
them statistically rather than digit for digit.

## Data

The four archived Monte Carlo runs (1,000,000 samples each) and the ODE cache
behind Figure S3 are on Zenodo: DATA_DOI. [data/README.md](data/README.md)
lists the files and their checksums.

## Repository layout

```
reproduce_paper.m     draws every figure
setup_paths.m         adds the code folders to the MATLAB path
models/               the PBK model: ODEs, parameters, input matrix
lib/analysis/         steady state, linearisation, Monte Carlo, Figure 2 sweep
lib/data_generation/  sampling of input phases and amplitudes
lib/visualization/    one generate_figure_<n> per figure, and its panels
config/               figure style and physiological filtering bounds
workflows/utilities/  analyses quoted in the text but not drawn as figures
tests/                test suite
docs/                 how the pipeline fits together
```

[docs/FIGURE_GENERATION_ARCHITECTURE.md](docs/FIGURE_GENERATION_ARCHITECTURE.md)
explains how a model run becomes each figure. Every function has help text:
`help generate_figure_6`.

## Tests

```matlab
setup_paths; addpath('tests'); run_all_tests
```

`run_all_tests('Tier','fast')` runs the tests that need no downloaded data
(about 15 s). The full suite needs the data and a prior `reproduce_paper` run.

## Citation and license

Cite the paper above; [CITATION.cff](CITATION.cff) has the details for this
code. Code archive: CODE_DOI. MIT license, see [LICENSE](LICENSE).
