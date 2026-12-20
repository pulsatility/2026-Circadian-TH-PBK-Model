# Circadian rhythm of human basal metabolism vs. the T3 rhythm

Research note answering: *Find amplitude and phase (peak and trough) of human basal
metabolism change throughout the day; compare to T3 in tissue or circulation.*

## 1. Human basal metabolism (resting energy expenditure, REE / RMR)

Best evidence comes from forced-desynchrony / constant-routine studies that isolate
the endogenous circadian component from food, activity, and sleep.

**Zitting et al. 2018, Current Biology** (7 adults, 37-day forced desynchrony, fasted
RMR by indirect calorimetry):

- **Phase (trough):** RMR is lowest near circadian phase ~0 deg, coinciding with the
  core-body-temperature (CBT) nadir in the **late biological night / early morning
  (~05:00 internal clock)**.
- **Phase (peak):** RMR is highest ~12 h later, at circadian phase ~180 deg, in the
  **late biological afternoon / early evening (~17:00)**. Peak timing varies little
  between individuals.
- **Amplitude:** fitted cosine amplitude **55.2 kcal/day**; **peak-to-trough difference
  ~129 kcal/day** (the paper also reports a ~110 kcal/day fitted swing). On a typical
  RMR of ~1400-1700 kcal/day this is roughly an **8-10% peak-to-trough** variation.
- RMR tracks the **CBT rhythm** (trough and peak essentially co-phasic with CBT), which
  is the standard central-clock output marker. Respiratory quotient also cycles
  (lowest ~240 deg, highest ~60 deg / biological morning), i.e., a separate fuel-use
  rhythm.

The energy-expenditure rhythm is therefore well approximated by the CBT rhythm:
**trough in the late night/early morning, peak in the late afternoon/early evening,
~8-10% swing.**

## 2. T3 rhythm (circulation)

From the manuscript's own cited literature:

- **fT3 acrophase:** during the night, ~**04:00** (Gizzi/Russell-type data: TSH peak
  ~02:40, fT3 ~90 min later at ~04:04). fT3 lags TSH by **~0.5-2.5 h**.
- **fT3 percentage amplitude (amplitude/mesor):** **~5.6 +/- 0.7%** (Russell 2008);
  at least 6.8% (Weeke 1978). Nighttime rise of ~15% is also reported in some series.
- fT4 amplitude is smaller (~4.5%, Russell; >=3.4%, Weeke) with variable/opposite phase.

## 3. Comparison and the physiological argument

| Quantity | Trough | Peak | Amplitude |
|---|---|---|---|
| Circulating fT3 | daytime | **~04:00 (night)** | ~5.6% (amp/mesor) |
| Basal metabolism (RMR) | **~05:00 (late night)** | **~17:00 (afternoon/evening)** | ~8-10% peak-to-trough (~55 kcal/d amp) |
| Core body temperature | ~05:00 | ~17:00 | central-clock marker; RMR co-phasic |

**Key point / tension to address in the manuscript:** circulating fT3 *peaks at night*
(~04:00), but basal metabolism and CBT *peak ~12 h later in the late afternoon*. So the
circulating-T3 acrophase is roughly antiphase to the metabolism/temperature acrophase.
The premise "increased T3 production must be reflected in increased metabolism" does not
hold as a same-phase, instantaneous coupling at the level of *circulating* T3.

Two reconciling mechanisms worth stating:

1. **Tissue T3 != circulating T3.** Most active T3 is produced locally by DIO1/DIO2.
   Tissue (intracellular) T3 can peak at a different phase than plasma fT3, and tissue
   distribution/binding (THBP buffering) imposes a lag. The metabolic readout follows
   *tissue* T3 occupancy of nuclear receptors, not the instantaneous plasma free pool.
   This is exactly the intratissue-vs-plasma phase question the model is built to probe.
2. **Slow genomic action + downstream lag.** T3 acts largely through transcriptional
   programs (hours-to-day lag from hormone to metabolic enzyme output), so a nocturnal
   plasma/tissue T3 peak can plausibly drive a metabolic peak many hours later, i.e.,
   toward the afternoon CBT/RMR peak. The phase offset is consistent with a low-pass /
   delayed transducer between T3 signal and energy expenditure.

This makes a clean discussion paragraph: the PBK model predicts intratissue T3 phase,
which (unlike plasma fT3) can be brought into register with the known
metabolism/temperature acrophase once tissue distribution, binding lag, and genomic
delay are accounted for.

## Key references (for Zotero)

- Zitting K-M, Vujovic N, Yuan RK, et al. Human Resting Energy Expenditure Varies with
  Circadian Phase. *Curr Biol*. 2018;28(22):3685-3690.e3. doi:10.1016/j.cub.2018.10.005.
  PMID 30416064. (peak/trough/amplitude of RMR)
- Refinetti R, Menaker M. The circadian rhythm of body temperature. *Physiol Behav*.
  1992. (CBT trough early morning, peak evening) -- or use Ikegami 2019 review already cited.
- Ikegami K, Refetoff S, Van Cauter E, Yoshimura T. Interconnection between circadian
  clocks and thyroid function. *Nat Rev Endocrinol*. 2019;15:590-600. (already cited;
  links TH to circadian metabolism/temperature)
- Russell W, Harrison RF, Smith N, et al. Free triiodothyronine has a distinct circadian
  rhythm that is delayed but parallels thyrotropin levels. *J Clin Endocrinol Metab*.
  2008;93(6):2300-6. (already cited; fT3 acrophase ~04:00, amplitude ~5.6%)
- Weeke J, Gundersen HJ. Circadian and 30 minutes variations in serum TSH and thyroid
  hormones in normal subjects. *Acta Endocrinol*. 1978. (already cited; fT3 >=6.8%)
