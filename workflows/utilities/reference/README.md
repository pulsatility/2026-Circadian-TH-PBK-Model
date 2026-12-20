# Utilities kept for reference

Nothing in the figures uses these scripts. They back statements made in the
text, or checks made while writing it. Each writes under
`outputs/exploratory/` or nowhere, and runs from any working directory.

| Script | What it shows | Output |
|---|---|---|
| `analyze_thbp_complement_pairs.m` | Pairs each THBP composition with its exact complement: no single binding protein carries the circadian buffering (each pair within 1.0-1.4x, against 21.4x for all vs none). | `thbp_complement_pairs/` (figures, tracked `*_metrics.csv`) |
| `analyze_thbp_scenario_blocks.m` | The singly- and doubly-populated THBP compositions behave alike. | `thbp_scenario_blocks/` (figures, tracked `*_metrics.csv`) |
| `analyze_tissue_rhythm_kinetics.m` | Tissue T3 rhythms are set by tissue turnover (mostly efflux), not perfusion. Findings in [docs/tissue_rhythm_kinetics.md](../../../docs/tissue_rhythm_kinetics.md). | Returns tables |
| `analyze_tissue_rhythm_tier_sweep.m` | One-at-a-time sweep of every tissue, flow, volume and THBP parameter in the three representative samples. | `tissue_rhythm_sweep/` (tracked CSV) |
| `analyze_tier_frequency_response.m` | Figure 10's layout at any conversion tier. | `tier_frequency_response_<tier>/` |
| `regenerate_tier_frequency_response.m` | Runs the above for the IC- and EC-dominated tiers. | as above |
| `inspect_ratio_range.m` | Prints the PAR range of a Monte Carlo run. | Console |
| `inspect_beta_density.m` | 2-D density of the beta scatters, where the sample groups overplot. | `beta_density/` |

Paths in the Output column are under `outputs/exploratory/`.
