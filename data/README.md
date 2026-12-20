# data/

Simulation output. None of it is in git (about 0.9 GB).

## data/paper/: the runs behind the published figures

Download these from Zenodo (DOI in the [README](../README.md#data)) into
`data/paper/`, keeping the file names.

| File | Size | Samples | Figures | SHA-256 |
|---|---|---|---|---|
| `figure_3_simulation.mat` | 222 MB | 1,000,000 | 3 | `66f8a4c0…eaeb4` |
| `figure_4_simulation.mat` | 214 MB | 1,000,000 | 4, and the fT4 range used by 5, 6, S1 | `19bf4166…5e561` |
| `figure_5_simulation.mat` | 230 MB | 1,000,000 | 5 | `b81be29b…0569a` |
| `figure_6_simulation.mat` | 246 MB | 1,000,000 | 6-10, S1-S5 | `5a16faf5…c4d88` |
| `figure_s3_ode_cache.mat` | 1 MB | | S3 | `05610688…153fa` |

Check a download against the `SHA256SUMS` file in the deposit with
`shasum -a 256 -c SHA256SUMS`.

The Figure 4, 5 and 6 runs were made before results were saved as a single
`results` struct; `load_monte_carlo_results` converts their layout on load.
Those runs drew one phase for T4 conversion in RB and liver and stored it once,
as `alpha_T4_RB`; the loader copies it to `alpha_T4_liver`.
They were also made before sampling was seeded, so a new run reproduces them
statistically (the same distributions and conclusions), not digit for digit.
These files are the record of what the figures show.

`figure_s3_ode_cache.mat` holds full ODE solutions for the 17,092 valid samples
of the Figure 6 run, which Figure S3 compares against the Bode results. Without
it, Figure S3 re-solves them (several hours). The code only reads it: a new
run gets its own cache in `data/current/`.

## data/current/: new runs

`run_monte_carlo` and `reproduce_paper(Simulate=true)` save here as
`<scenario>_<samples>_seed<seed>.mat`. These runs are seeded: the same
scenario, sample count, seed and MATLAB release give the same numbers.
Delete them freely.
