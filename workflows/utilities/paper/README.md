# Utilities the paper depends on

The figures themselves are drawn by `reproduce_paper` at the repo root. The
scripts here are not figure generators, but the manuscript relies on a choice
they made or a file they write. Scripts kept for reference only are indexed in
[../reference/README.md](../reference/README.md).

| Script | What it does | Output |
|---|---|---|
| `select_figure9_samples.m` | Shows how the three representative samples behind Figures 9, 10, S4 and S5 (IC-dominated, balanced, EC-dominated) were chosen, and overlays them on the Figure 7, 8 and S2 scatters. The rule itself is `lib/analysis/select_tier_samples.m`. Needs the Figure S3 ODE cache (`data/paper/figure_s3_ode_cache.mat`). | `outputs/exploratory/figure_9_sample_selection/` |

It runs from any working directory.
