# What sets the tissue T4/T3 rhythm relative to plasma?

Research note for the discussion paragraph "TH circadian rhythm in peripheral
tissue". Exploratory, not a paper figure. Status: **open** (updated 2026-12-12).
Scripts are in `workflows/utilities/reference/`:

| Section | Reproduce with |
|---|---|
| Main result | `analyze_tissue_rhythm_tier_sweep` |
| Default parameters, thyroid-led | `analyze_tissue_rhythm_kinetics('Sweep', true)` |
| Default parameters, one tissue's conversion | `analyze_tissue_rhythm_kinetics('ECLed', true)` |
| Both tissues together; route shares | `analyze_tissue_rhythm_kinetics('Routes', true)` |
| Why liver tracks plasma (timing test) | `analyze_tissue_rhythm_tier_sweep('LiverShift', true)` |

## Short answer

- **Liver T3 moves with plasma fT3**, whatever the rhythm source or parameter
  change. T3 crosses between them in minutes, so they act as one pool.
- **RB T3 has a smaller, later rhythm than plasma.** It is closest to plasma when
  extrathyroidal conversion (EC) drives the rhythm, furthest when
  intrathyroidal conversion (IC) does.
- **IC-dominant:** RB's own T3 clearance (mainly efflux) sets the difference.
- **Balanced and EC-dominant:** the split of conversion between RB and liver
  matters about as much as RB T3 efflux.
- **Perfusion and cardiac output do essentially nothing** in any scenario.

## Main result: every parameter, by rhythm source (2026-12-10)

The columns are the source of the T3 rhythm: the paper's representative
IC-dominant, balanced and EC-dominant Monte Carlo samples (MC 424434, 356442,
424516; `select_tier_samples`, as in Figures 10, S4 and S5). Each parameter is
changed alone, with the steady state re-solved.

Cells read **amplitude ratio / lag**, going from parameter x0.5 → x2:

- Amplitude ratio = tissue T3 % amplitude / plasma fT3B % amplitude (1 = same swing).
- Lag = hours tissue T3 peaks after plasma fT3B (negative = before).
- Bold = the ratio moves by 0.2 or more.

### RB T3 vs plasma fT3

| Parameter | IC-dominant | Balanced | EC-dominant |
|---|---|---|---|
| **Baseline** | **0.21 / 4.8 h** | **0.59 / 3.1 h** | **0.67 / 1.6 h** |
| *T4→T3 conversion* | | | |
| RB k24 | 0.23 → 0.20 / 4.9 → 4.6 h | **0.45 → 0.82 / 3.7 → 2.4 h** | **0.49 → 0.90 / 2.6 → 0.6 h** |
| Liver k26 | 0.20 → 0.23 / 4.8 → 4.8 h | **0.74 → 0.47 / 3.2 → 3.3 h** | **0.94 → 0.48 / 0.7 → 2.5 h** |
| *T4 uptake* | | | |
| RB k21 | 0.22 → 0.20 / 4.9 → 4.7 h | **0.46 → 0.77 / 3.5 → 2.9 h** | **0.48 → 0.93 / 2.6 → 0.6 h** |
| Liver k25 | 0.20 → 0.22 / 4.7 → 4.8 h | **0.76 → 0.46 / 2.9 → 3.5 h** | **0.92 → 0.49 / 0.7 → 2.5 h** |
| *T3 uptake* | | | |
| RB k23 | 0.19 → 0.22 / 4.6 → 4.9 h | 0.72 → 0.53 / 2.3 → 3.8 h | **0.84 → 0.59 / 0.7 → 2.5 h** |
| Liver k27 | 0.22 → 0.19 / 4.8 → 4.7 h | 0.56 → 0.66 / 3.4 → 2.8 h | 0.62 → 0.75 / 2.0 → 1.1 h |
| *T4 efflux* | | | |
| RB k28 | 0.20 → 0.23 / 4.8 → 4.8 h | **0.77 → 0.46 / 2.8 → 3.5 h** | **0.89 → 0.49 / 0.7 → 2.6 h** |
| Liver k30 | 0.23 → 0.20 / 4.8 → 4.8 h | **0.46 → 0.76 / 3.5 → 2.9 h** | **0.49 → 0.91 / 2.5 → 0.8 h** |
| *T3 efflux* | | | |
| RB k29 | **0.13 → 0.36 / 5.1 → 4.1 h** | **0.37 → 0.90 / 3.9 → 1.9 h** | **0.44 → 0.92 / 2.4 → 0.6 h** |
| Liver k31 | 0.19 → 0.22 / 4.7 → 4.8 h | 0.67 → 0.55 / 2.8 → 3.4 h | 0.75 → 0.62 / 1.1 → 2.1 h |
| *T4 metabolism* | | | |
| RB k32 | 0.21 → 0.22 / 4.8 → 4.8 h | 0.62 → 0.55 / 2.9 → 3.6 h | 0.67 → 0.66 / 1.6 → 1.7 h |
| Liver k34 | 0.21 → 0.22 / 4.8 → 4.8 h | 0.60 → 0.58 / 3.0 → 3.4 h | 0.66 → 0.67 / 1.7 → 1.6 h |
| *T3 metabolism* | | | |
| RB k33 | 0.19 → 0.24 / 4.9 → 4.5 h | 0.55 → 0.67 / 3.3 → 2.9 h | 0.62 → 0.75 / 1.8 → 1.4 h |
| Liver k35 | 0.22 → 0.19 / 4.8 → 4.8 h | 0.60 → 0.58 / 3.0 → 3.4 h | 0.67 → 0.67 / 1.5 → 1.8 h |
| *Tissue volume* | | | |
| RB VRBT | **0.38 → 0.12 / 4.1 → 5.2 h** | **0.72 → 0.47 / 2.5 → 3.9 h** | 0.74 → 0.63 / 1.6 → 1.6 h |
| Liver VLT | 0.22 → 0.21 / 4.8 → 4.7 h | 0.70 → 0.51 / 3.2 → 3.1 h | **0.84 → 0.54 / 1.2 → 1.9 h** |
| *Blood flow* | | | |
| Perfusion QRB | 0.21 → 0.21 / 4.8 → 4.8 h | 0.59 → 0.59 / 3.1 → 3.1 h | 0.66 → 0.67 / 1.7 → 1.6 h |
| Perfusion QL | 0.21 → 0.21 / 4.8 → 4.8 h | 0.60 → 0.59 / 3.1 → 3.1 h | 0.67 → 0.66 / 1.6 → 1.7 h |
| Cardiac output | 0.21 → 0.21 / 4.8 → 4.8 h | 0.59 → 0.59 / 3.1 → 3.1 h | 0.66 → 0.67 / 1.6 → 1.7 h |
| *Binding proteins* | | | |
| TBG | 0.21 → 0.21 / 4.8 → 4.8 h | 0.57 → 0.64 / 3.4 → 2.7 h | 0.64 → 0.74 / 1.9 → 1.1 h |
| TTR | 0.21 → 0.21 / 4.8 → 4.8 h | 0.59 → 0.60 / 3.2 → 3.1 h | 0.66 → 0.67 / 1.7 → 1.6 h |
| ALB | 0.21 → 0.21 / 4.8 → 4.8 h | 0.59 → 0.61 / 3.2 → 3.0 h | 0.66 → 0.68 / 1.7 → 1.5 h |

### Liver T3 vs plasma fT3

| Parameter | IC-dominant | Balanced | EC-dominant |
|---|---|---|---|
| **Baseline** | **0.97 / 0.3 h** | **1.10 / 0.0 h** | **1.09 / -0.4 h** |
| *T4→T3 conversion* | | | |
| RB k24 | 0.96 → 0.98 / 0.3 → 0.3 h | 1.10 → 1.08 / 0.0 → 0.0 h | 1.11 → 1.05 / -0.4 → -0.3 h |
| Liver k26 | 0.98 → 0.96 / 0.3 → 0.2 h | 1.08 → 1.11 / 0.1 → -0.1 h | 1.05 → 1.11 / -0.3 → -0.4 h |
| *T4 uptake* | | | |
| RB k21 | 0.96 → 0.98 / 0.3 → 0.3 h | 1.11 → 1.08 / 0.0 → 0.1 h | 1.11 → 1.05 / -0.4 → -0.3 h |
| Liver k25 | 0.98 → 0.96 / 0.3 → 0.3 h | 1.08 → 1.11 / 0.1 → -0.1 h | 1.05 → 1.11 / -0.3 → -0.4 h |
| *T3 uptake* | | | |
| RB k23 | 0.98 → 0.96 / 0.3 → 0.3 h | 1.06 → 1.17 / 0.0 → 0.0 h | 1.04 → 1.18 / -0.3 → -0.5 h |
| Liver k27 | 0.97 → 0.97 / 0.2 → 0.4 h | 1.15 → 1.08 / -0.1 → 0.1 h | 1.15 → 1.06 / -0.6 → -0.2 h |
| *T4 efflux* | | | |
| RB k28 | 0.98 → 0.96 / 0.3 → 0.3 h | 1.08 → 1.11 / 0.1 → 0.0 h | 1.05 → 1.11 / -0.3 → -0.4 h |
| Liver k30 | 0.97 → 0.98 / 0.3 → 0.3 h | 1.11 → 1.08 / -0.1 → 0.1 h | 1.11 → 1.05 / -0.4 → -0.3 h |
| *T3 efflux* | | | |
| RB k29 | 0.96 → 0.98 / 0.3 → 0.3 h | 1.10 → 1.07 / 0.1 → -0.1 h | 1.12 → 1.04 / -0.3 → -0.3 h |
| Liver k31 | 0.95 → 0.98 / 0.6 → 0.1 h | 1.12 → 1.09 / 0.2 → -0.1 h | 1.09 → 1.09 / -0.3 → -0.4 h |
| *T4 metabolism* | | | |
| RB k32 | 0.97 → 0.98 / 0.3 → 0.3 h | 1.10 → 1.09 / -0.1 → 0.1 h | 1.09 → 1.09 / -0.4 → -0.4 h |
| Liver k34 | 0.97 → 0.98 / 0.3 → 0.3 h | 1.10 → 1.09 / 0.0 → 0.1 h | 1.09 → 1.09 / -0.4 → -0.4 h |
| *T3 metabolism* | | | |
| RB k33 | 0.98 → 0.96 / 0.3 → 0.3 h | 1.11 → 1.08 / 0.0 → 0.0 h | 1.10 → 1.08 / -0.4 → -0.4 h |
| Liver k35 | 0.98 → 0.96 / 0.3 → 0.3 h | 1.09 → 1.11 / 0.0 → 0.0 h | 1.08 → 1.11 / -0.4 → -0.4 h |
| *Tissue volume* | | | |
| RB VRBT | 0.97 → 0.97 / 0.3 → 0.3 h | 1.09 → 1.09 / -0.1 → 0.2 h | 1.07 → 1.10 / -0.4 → -0.3 h |
| Liver VLT | 0.99 → 0.94 / 0.1 → 0.5 h | 1.07 → 1.13 / 0.0 → 0.1 h | 1.06 → 1.12 / -0.3 → -0.4 h |
| *Blood flow* | | | |
| Perfusion QRB | 0.97 → 0.97 / 0.3 → 0.3 h | 1.10 → 1.10 / 0.0 → 0.0 h | 1.09 → 1.09 / -0.4 → -0.4 h |
| Perfusion QL | 0.97 → 0.98 / 0.3 → 0.2 h | 1.12 → 1.09 / 0.0 → 0.0 h | 1.11 → 1.08 / -0.4 → -0.3 h |
| Cardiac output | 0.97 → 0.98 / 0.3 → 0.2 h | 1.12 → 1.09 / 0.0 → 0.0 h | 1.11 → 1.08 / -0.4 → -0.3 h |
| *Binding proteins* | | | |
| TBG | 0.97 → 0.98 / 0.3 → 0.2 h | 1.11 → 1.09 / 0.1 → -0.1 h | 1.10 → 1.07 / -0.3 → -0.5 h |
| TTR | 0.97 → 0.97 / 0.3 → 0.3 h | 1.10 → 1.10 / 0.0 → 0.0 h | 1.09 → 1.09 / -0.4 → -0.4 h |
| ALB | 0.97 → 0.97 / 0.3 → 0.3 h | 1.10 → 1.09 / 0.0 → 0.0 h | 1.09 → 1.08 / -0.4 → -0.4 h |

### Reading the tables

- **IC-dominant: only RB's own T3 kinetics matter.** T3 efflux k29 (0.13->0.36)
  and tissue volume VRBT (0.38->0.12) set RB's time constant; T3 metabolism k33
  a little. Every T4-side parameter, conversion, flow and binding protein does
  almost nothing.
- **Balanced and EC-dominant: the RB vs liver split of conversion becomes the
  main lever.** Anything that raises RB conversion flux (T4 uptake k21, RB
  conversion k24, lower RB T4 efflux k28) pulls RB T3 towards plasma (EC: up to
  0.93, lag 0.6 h). Anything that raises liver conversion flux (k25, k26, lower
  k30) pushes it away (EC: down to 0.48, lag 2.5 h), because plasma is then
  driven more by liver than by RB. These are as large as RB T3 efflux.
- **T3 uptake into RB (k23) matters only once EC is on.** It sets the mix of
  local and blood-borne T3, which only matters when the local part oscillates.
  More uptake makes RB look *less* like plasma (EC: 0.84->0.59, 0.7->2.5 h).
- **RB T3 metabolism (k33) has a small effect; T4 metabolism, TTR, ALB,
  perfusion and cardiac output do little or nothing** in any scenario. TBG has a
  modest effect in the EC scenarios.
- **Liver T3 stays locked to plasma in every scenario and under every change**
  (ratio 0.94-1.18, |lag| <= 0.6 h). Fast two-way exchange makes the two one
  pool; no single parameter x0.5-x2 breaks it.
- Plasma fT3B amplitude itself moves with whole-body T3 clearance and with the
  RB/liver conversion split (e.g. T3 metabolism k33 4.0->8.1 %), so ratios are
  relative to a moving reference.
- Beta is a fold of each process's own flux, so scaling a conversion rate also
  scales its absolute oscillation.
- One sample per scenario. The loader copies alpha_T4_liver from alpha_T4_RB for
  this legacy file, as the figure pipeline does.

## Background: the draft claim

The draft says that when intrathyroidal processes drive the circulating T3
rhythm, *tissue perfusion rate* determines the amplitude and phase of tissue T3.
Is that what the model does?

## Default parameters, thyroid-led rhythm

The model does not support the claim. Tissue rhythms are set by each tissue's
**turnover time** (how fast hormone leaves the tissue). In the default parameters that is dominated by **efflux**.
Blood flow, cardiac output and uptake have essentially no effect on the rhythm.

Why, structurally: each tissue is a single pool,
`dT/dt = k_up*f_blood/V_t - fu*(k_eff/V_t + k_conv + k_met)*T`.
Uptake only scales the input, so it moves the tissue *concentration* but not the
*percent* amplitude or the timing. The loss rate sets the time constant
`tau`, and `ratio = 1/sqrt(1+(w*tau)^2)`, `lag = atan(w*tau)/w`.

| Tissue | Loss-rate share efflux / conv / metab | tau | One-pool ratio / lag | Full model ratio / lag |
|---|---|---|---|---|
| T4 RB | 93 / 2 / 5 % | 11.3 h | 0.32 / 4.75 h | 0.32 / 4.78 h |
| T4 liver | 99 / 0 / 1 % | 1.7 h | 0.91 / 1.6 h | 0.88 / 1.9 h |
| T3 RB | 70 / 0 / 30 % | 13.4 h | 0.28 / 4.94 h | 0.20 / 4.94 h |
| T3 liver | 97 / 0 / 3 % | 0.24 h | 1.00 / 0.23 h | 0.97 / 0.33 h |

Ratio = tissue % amplitude / plasma free % amplitude (fT4B for T4, fT3B for T3);
lag = hours the tissue peaks after plasma free hormone. Thyroid-led input (T4
synthesis for T4, IC conversion for T3). The one-pool model reproduces the lags;
the residual ratio gap (mostly T3 RB) is the tissue-blood compartment: the
tissue sees fT3RB, not fT3B.

### Sensitivity sweep (each parameter x0.5 -> x2, steady state re-solved)

| Changed | T4 RB ratio / lag | T4 liver ratio / lag | T3 RB ratio / lag | T3 liver ratio / lag |
|---|---|---|---|---|
| Cardiac output (all Q) | 0.32->0.32 / 4.8->4.8 h | 0.87->0.89 / 2.0->1.8 h | 0.20->0.20 / 4.9->4.9 h | 0.96->0.97 / 0.40->0.30 h |
| Perfusion QRB or QL | no change | 0.87->0.89 / 2.0->1.8 h | no change | 0.96->0.97 / 0.40->0.30 h |
| Uptake | 0.32->0.32 / 4.8->4.8 h | 0.90->0.85 / 1.7->2.1 h | 0.18->0.21 / 4.9->4.9 h | 0.96->0.97 / 0.28->0.43 h |
| **Efflux** | **0.18->0.54 / 5.3->3.8 h** | **0.69->0.97 / 3.1->1.0 h** | **0.12->0.34 / 5.3->4.3 h** | 0.95->0.98 / **0.64->0.17 h** |
| Conversion | no change | no change | n/a | n/a |
| Metabolism | 0.31->0.33 / 4.8->4.7 h | no change | 0.19->0.23 / 5.1->4.6 h | 0.97->0.96 / 0.34->0.32 h |

Blood circulates in about a minute against a 24 h rhythm and hours-long tissue
kinetics, so flow is never rate-limiting. Small cross-effects (e.g. liver T4
uptake nudging RB T3) come from steady-state shifts through liver THBP
conservation.

## Default parameters, conversion-led rhythm: does DIO1/2 set tissue T3? (2026-12-08)

The draft's second sentence: when extrathyroidal conversion drives tissue T3,
DIO1/2 circadian expression determines the amplitude and phase of tissue T3.

**Setup.** Oscillate one tissue's own T4->T3 conversion (k24 for RB, k26 for
liver) at 24 h, thyroid held constant. Read tissue T3 against the conversion
rhythm. Ratio = |H(1/day)| / |H(0)|, i.e. the share of the slow-limit response
that survives at 24 h. Lag = hours tissue T3 peaks after conversion peaks.
Gain = % tissue T3 swing for a 100% conversion swing.

| Tissue | Local conversion share of tissue T3 supply | Ratio | Lag | Gain | Plasma fT3 gain / lag |
|---|---|---|---|---|---|
| RB | 26 % | 0.15 | 5.3 h | 6.7 % | 3.7 % / 7.9 h |
| Liver | 2 % | 0.44 | 2.9 h | 11.7 % | 10.1 % / 3.3 h |

**Answer: only for the timing reference, and not for the size.**

- *Phase.* DIO sets the clock: the model is linear, so shifting the DIO peak
  shifts tissue T3 by the same hours. But tissue T3 peaks 3-5 h after
  conversion, not with it.
- *Amplitude.* Heavily cut down: a 100% swing in conversion gives a 7% (RB) or
  12% (liver) swing in tissue T3.
- *Liver does not keep its own T3.* Only 2% of liver T3 comes from local
  conversion and 97% of liver T3 leaves by efflux within minutes. Locally made
  T3 goes into blood, and liver and plasma then move together (lag 2.9 h vs
  3.3 h; gain 11.7% vs 10.1%). The liver drives this shared rhythm; see
  "Why liver tracks plasma" below.
- *RB keeps more.* About a quarter of RB T3 is made locally, and the lag (5.3 h)
  sits near the one-pool turnover prediction (4.9 h), with some pull from the
  slower plasma route (7.9 h).
- *Perfusion and cardiac output again do nothing* (all changes < 0.05 in ratio,
  < 0.05 h in lag).
- *New vs the thyroid-led case: uptake matters here.* Tissue T3 is now a mix of
  local (rhythmic) and plasma-borne supply, and uptake sets that mix. Halving or
  doubling RB uptake k23 moves RB ratio 0.18 -> 0.13; liver uptake k27 moves liver
  lag 2.5 -> 3.4 h. Efflux and local metabolism also shift both numbers.

**Both tissues together, as in the paper's EC scenarios.** With
`same_phase_extra`, `generate_monte_carlo_parameters` gives liver the same
conversion phase and fold amplitude as RB. Driving both at 100%, same phase
(sum of the two linear responses, default parameters):

Amplitude / hours after the conversion peak. "Supply" is T3 entering the
tissue per unit time (uptake from blood + local conversion), split into its two
parts; the parts do not add up because they peak at different times.

| Output | RB only | Liver only | Both |
|---|---|---|---|
| Plasma fT3 (fT3B) | 3.7 % / 7.9 h | 10.1 % / 3.3 h | 11.9 % / 4.4 h |
| RB supply: from conversion (26 % of supply) | 25.7 % / 0 h | 0 | 25.7 % / 0 h |
| RB supply: from blood (74 %) | 2.8 % / 7.9 h | 7.4 % / 3.3 h | 8.8 % / 4.4 h |
| RB supply: total | 24.5 % / 0.4 h | 7.4 % / 3.3 h | 30.3 % / 1.0 h |
| RB tissue T3 | 6.7 % / 5.3 h | 2.0 % / 8.2 h | 8.3 % / 6.0 h |
| Liver supply: from conversion (2 %) | 0 | 2.0 % / 0 h | 2.0 % / 0 h |
| Liver supply: from blood (98 %) | 3.6 % / 8.0 h | 10.4 % / 3.2 h | 12.0 % / 4.3 h |
| Liver supply: total | 3.6 % / 8.0 h | 11.8 % / 2.7 h | 12.9 % / 3.8 h |
| Liver tissue T3 | 3.6 % / 8.2 h | 11.7 % / 2.9 h | 12.9 % / 4.0 h |

RB: supply swings 30 %, tissue only 8 % and 5 h later (slow turnover smooths it).
Liver: supply comes almost all from blood, and tissue = supply (fast turnover,
no smoothing). Liver T3 tracks plasma fT3 (12.9 vs 11.9 %, 4.0 vs 4.4 h). Liver conversion
dominates the plasma rhythm, and RB tissue T3 lags plasma by about 1.6 h.

**Share of RB's T3 rhythm by route.** Each route's share is its supply
oscillation projected onto the total supply oscillation, so the shares sum to
100 %. They carry over to tissue T3, because the tissue pool filters both routes
identically.

| Case | RB rhythm: local / blood |
|---|---|
| Thyroid-led (no DIO rhythm) | 0 / 100 % |
| RB DIO only | 104 / -4 % |
| Liver DIO only | 0 / 100 % |
| Both, same phase | **82 / 18 %** |

RB gets 26 % of its T3 locally but, with both DIO rhythms on, 82 % of its rhythm
locally. The same split is not given for liver: most of liver's "blood" inflow
is its own T3 going out and coming straight back, so the split says nothing
about what drives it.

## Why liver tracks plasma (2026-12-10)

Tracking does not mean blood drives liver. In the EC case it is the other way
round. Test on the EC-dominant sample: shift the liver DIO phase relative to RB's
and see what moves (peak times in h relative to TSH, + = earlier).

| Liver T3 efflux | Liver DIO shift | Liver DIO peak | Plasma fT3 peak | Liver T3 peak |
|---|---|---|---|---|
| Default (tau 14 min) | 0 h | +1.9 | -2.5 | -2.1 |
| Default | +6 h | +7.9 | **+3.5** | **+4.3** |
| Default | -6 h | -4.1 | **-6.8** | **-6.7** |
| k31 x0.01 (tau 6 h) | 0 h | +1.9 | -3.2 | -3.5 |
| k31 x0.01 | +6 h | +7.9 | -2.3 | +3.1 |
| k31 x0.01 | -6 h | -4.1 | -4.3 | -8.1 |

- With default kinetics, moving the liver DIO phase by +6 / -6 h moves
  **plasma fT3 by +6.0 / -4.3 h**, and liver T3 stays with plasma (within 0.8 h).
  The liver sets the plasma rhythm; it does not follow it.
- Liver and plasma track each other because T3 crosses between them in minutes
  (efflux and uptake both fast, tau 14 min): on a 24 h scale they behave as one
  well-mixed T3 pool. Tracking says nothing about which side drives.
- Slow the liver's efflux 100x and the two decouple: plasma barely moves (the
  liver can no longer export its rhythm) and liver T3 follows its own DIO,
  smoothed and 4-5 h late, up to 5.4 h away from plasma.
- Side note (one-off check, 2026-12-10; no saved script): raising k26 x10-x50 only raises liver's local T3 share from 2 % to
  5 %, because conversion then depletes liver T4; liver conversion is limited by
  T4 delivery.

## Implications for the manuscript

- Replace "tissue perfusion rate" with tissue turnover / kinetics, e.g.
  *"tissue T3 follows circulating fT3, damped and delayed by the tissue's own
  T3 kinetics, principally efflux and local metabolism; in our model this is
  strong in RB and negligible in liver."*
- Lags quoted earlier as "liver ~2 h, RB ~4.5 h" are the **T4** values. For
  **T3** vs plasma fT3: liver ~0.3 h, RB ~5 h.
- Phrase it as "the rate at which hormone leaves the tissue (efflux and local
  metabolism)", so the sentence stays true if the efflux/metabolism split moves.
- Proposed wording (2026-12-10): *"Liver T3 is closely aligned with circulating
  fT3 in both amplitude and phase because the liver exchanges T3 with blood
  within minutes; when hepatic DIO1/2 is rhythmic, it sets the timing of both.
  Slower-exchanging tissues such as the RB show smaller, later rhythms. When
  intrathyroidal processes are the main contributor to the circulating T3 rhythm,
  RB T3 inherits the fT3 rhythm, damped and delayed by its T3 clearance, mainly
  efflux. When extrathyroidal conversion contributes, local DIO1/2 supplies part
  of the RB rhythm, bringing it closer to circulating fT3 in amplitude and phase;
  the balance of conversion between RB and liver then becomes a major
  determinant."*
- Lags here are against plasma fT3; the figures report phase against TSH. Match
  the two before quoting numbers.
- RB is a lumped compartment, so this describes a type of tissue, not an organ.

## Open items (to revisit)

- **Parameter dependence.** Efflux dominating is a parameter fact: check how
  well constrained k28-k31 and the tissue free fractions are, and repeat across
  the Monte Carlo sample rather than the default set only.
- **Robustness.** The main result is one sample per scenario. Run the RB and
  liver ratio and lag across all valid samples in each tier before writing
  "consistently".
- **EC-led case.** Checked 2026-12-08 (conversion-led section), default parameters only.
  The 2% liver local-conversion share is a parameter fact (k26, k27, k31): check
  it across the Monte Carlo sample before stating it in the paper.
- **Linear analysis.** Consistent with the rest of the paper, but large
  modulations could deviate.
