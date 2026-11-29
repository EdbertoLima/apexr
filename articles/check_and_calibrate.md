# Checking and calibrating an APEX project: a step-by-step guide

## In short

Most poor APEX results come from inputs, not from parameters. Work in
this order: 1. Check the inputs. 2. Run the uncalibrated model and check
that it behaves plausibly. 3. Measure its skill against simple
benchmarks. 4. Calibrate the few parameters that matter, against several
kinds of data at once. 5. Validate on data you did not use. 6. Produce
the final results with the official executable.

Each step below has a checklist, the apexr code for it, and an example
from a long-term tillage experiment.

**The example.** Hollabrunn, Austria: a loess Chernozem with about 515
mm annual rainfall (2006–2023 mean). Ploughing and no-till have been
compared there since 1996, in three blocks. Data: - crop yields
2006–2023, eight crops; - SOC by depth in 2012 and 2023; - daily soil
water and temperature sensor data, 2019; - gravimetric soil water, 2023.

The numbers given for the example are from that project. They illustrate
the size of the effects, not general values.

## Principles

- **Never edit the original inputs.** Keep a pristine `TxtInOut`. Let
  apexr copy it into run folders.
- **Keep a log of sources and decisions.** For each input file: where it
  came from and when, its checksum, and every change, with the reason
  and the person who decided. Calibration choices look arbitrary later
  without it.
- **Work with the official model.** Fix problems through inputs and
  calibration. If the model behaves differently from its documentation,
  report it to the developers. Do not patch the code for results (see
  [APEX
  executables](https://edbertolima.github.io/apexr/articles/executables_daily_climate.md)).
- **Report failures.** Crops, years and variables the model cannot
  reproduce are results. Do not drop them from the scores silently.

## Step 1. Check the inputs

### Control and site files

Read every option in `APEXCONT.DAT`, the `.SIT` and the `.SUB` file
against the User’s Manual (Steglich et al., 2023), and justify each
choice. The options that change results most:

| Option | What to check |
|----|----|
| `IET` (PET method) | The method’s data needs are met. Hargreaves (`IET` 0 or 4) can be calibrated through `P23`/`P34` (manual) |
| `IPRK`, `ISW` | Percolation method; whether field capacity and wilting point are inputs or estimated |
| `NVCN`, `ISCN` | Curve-number method; stochastic or fixed curve number (fixed makes treatments easier to compare) |
| `ICO2` | Constant CO2 is acceptable for a few years, but not for 1990–2090 climate runs |
| `IDNT`, `IOX` | Denitrification and oxygen methods. Read the release notes for known bugs in some methods |
| `RTN0`/`RTN1`, `FHP` | Years of cultivation and the passive humus fraction (`.SOL`). They set the initial SOC pools (manual) |
| `SALB`, `HSG`, CaCO3 | Typical errors: soil albedo 0.02 (soils are 0.10–0.25); 0 % CaCO3 in a calcareous soil |
| Slope, slope length, area (`.SUB`) | Compare with a DEM of the field |

**Example.** Soil albedo was 0.02 and CaCO3 was 0 % in a calcareous
loess. The PET coefficient in `PARM1501` was the default, although a
calibrated value existed. Each item was checked and logged.

### Soil profile

- Every plot with its own measured profile gets its own values
  ([`set_samples()`](https://edbertolima.github.io/apexr/reference/set_samples.md)
  with one row per plot). Do not share one profile across plots whose
  data differ. A soil profile does not change over time.
- Bulk density, field capacity, wilting point, saturated conductivity
  and organic C are physically consistent. For example, porosity is
  greater than field capacity, and field capacity is greater than
  wilting point.
- If field capacity and wilting point come from pedotransfer functions,
  use the mean of several PTFs rather than one (Turek et al., 2025), and
  record which ones.
- The profile is deep enough for the roots and for leaching estimates.
  Check that adding a deeper layer does not change the results you care
  about.

### Management (`.OPC`)

- **Compare every date, crop, rate and implement with the field
  records.** Gaps filled by hand differ between treatments and create
  artificial treatment effects.
- **`PHU` (heat units to maturity, `OPV1` of the planting line) for
  every crop-year.** Compute it from your weather file, as APEX
  accumulates it: daily mean temperature minus the base temperature, not
  capped, from the day after sowing to the harvest date. Values copied
  from another crop are a common error.
- **Plant population (`OPV5`), harvest and kill operations, cover
  crops.**
- **The schedule covers every simulated year.** If `NBYR` exceeds the
  schedule, APEX repeats it from year 1. Add a harmless operation in the
  last year if needed.

**Example.** Spring barley had the winter-wheat PHU: 2412, while only
1549–2176 heat units were available between sowing and harvest. It
reached only 64–90 % of maturity by the harvest date and was
underestimated by 56 %.

![Scatter of the PHU in the original management file against heat units
available from sowing to harvest; the barley points fall far below the
one-to-one line.](figures/phu_check.png)

Scatter of the PHU in the original management file against heat units
available from sowing to harvest; the barley points fall far below the
one-to-one line.

*Figure 1. PHU check for the example project (plough treatment,
2006–2023 plantings). Points below the line cannot reach maturity by the
harvest date; the barley points carried the winter-wheat value.* No crop
parameter could correct this. Setting PHU per crop-year from the weather
reduced the barley error (nRMSE) from 0.58 to 0.15 for the best set. It
also improved all parameter samples, not just the best one.

### Weather (`.DLY`)

- Check the station’s operating period. A station that closed mid-period
  means a gap or a change of source.
- When you combine sources (station, gridded data), bias-correct the
  newer source over an overlap period, and check annual and monthly
  totals.
- Find out where APEX starts generating weather (“GENERATED WEATHER
  STARTS” in `.OUT`).
- Compare PET with an independent reference ET0 product.

### Crop parameters (`CROPCOM.DAT`)

- The nutrient-concentration curves must decrease strictly:
  `BN1 > BN2 > BN3`, `BP1 > BP2 > BP3`, `BK1 > BK2 > BK3`.
- Check the yield units of the observations. Dry matter, fresh weight
  and standard moisture can differ by a factor of 1.15–4.

**Example.** Sugar beet had `BP2 = BP3`. With the Intel-compiled
executables, the resulting `NaN` spread into soil P, and all crops after
2011 failed silently. Separately, sugar-beet “dry weight” looked
implausibly high (21 t/ha). A trial report confirmed that it was root
dry matter (24 % of fresh weight). The remaining gap was therefore a
model limitation, not a data error.

## Step 2. Run the uncalibrated model and check plausibility

``` r

library(apexr)
apex <- apexr_editor$new(project_path = "input/TxtInOut")
apex$setup_apex_folder(run_path = "output/baseline", overwrite = TRUE)
apex$update_APEXRUN(ASTN = "SITE1", ISIT = "1", ISUB = "1")
apex$update_APEXCONT(NBYR = 28, IYR = 1996, IET = 4, NGN = 2345)
apex$update_PRNT(output_ext = c("ACY", "ACN", "ASA", "OUT", "DHS"), save_output = TRUE, over_write_PRNT = TRUE)
apex$RunAPEX(save_outputs = TRUE, print_daily = TRUE, output_ext = c("ACY", "ACN", "ASA", "OUT", "DHS"))
```

| Check | How | What is plausible |
|----|----|----|
| Model errors | Search `.OUT` for `NaN`, `CONVERGE`, `WARNING` | None, or each warning explained |
| Water balance closure | P − ET − Q − lateral flow − percolation − ΔS from `.ASA` | Mean residual of a few mm per year |
| PET | Daily PET vs reference ET0 | Bias \< 10 % |
| ET/P, percolation/P | Annual means | Regional water-balance studies |
| Yields | [`read_acy()`](https://edbertolima.github.io/apexr/reference/read_acy.md) vs observations, per crop | Correct order of magnitude; stresses explain bad years |
| Stress days | `WS`, `NS`, `TS` in `.ACY` | Water stress in dry years, N stress where N was low |
| Maturity | `HUSC` on the harvest line of `.OUT` (heat-unit index reached) | 1.0–1.2 (manual); below 1: PHU too large or harvest too early |
| SOC | [`read_acn()`](https://edbertolima.github.io/apexr/reference/read_acn.md) + [`soc_by_depth()`](https://edbertolima.github.io/apexr/reference/soc_by_depth.md) vs measurements by depth | Right level and trend |
| N losses | Leaching, mineralisation in `.ASA`; [`check_plausibility()`](https://edbertolima.github.io/apexr/reference/check_plausibility.md) | Literature ranges for the soil and climate |

![Stacked bars of evapotranspiration, percolation and runoff for plough
and no-till, default and calibrated, each summing close to the 515 mm
precipitation line.](figures/water_balance.png)

Stacked bars of evapotranspiration, percolation and runoff for plough
and no-till, default and calibrated, each summing close to the 515 mm
precipitation line.

*Figure 2. Annual water balance of the example project, 2006–2023 means
over three blocks. The components add up to precipitation within 1.5
mm/yr.*

``` r

out <- readLines("output/baseline/outputs/OUT/SITE1_1.OUT")
grep("NaN|CONVERGE|WARNING", out, value = TRUE)      # model errors and warnings
grep("HUSC", grep("YLD=", out, value = TRUE), value = TRUE)   # maturity at each harvest
grep("GENERATED WEATHER STARTS", out, value = TRUE)  # end of the observed weather
```

**Two failure patterns to know:** - **Identical results in every run.**
If all parameter sets (or all plots) give exactly the same yield in a
year, nothing you varied matters in that year. Typical causes: the crop
never grew (sowing, PHU, kill operation) or it is limited by something
outside the sample, such as phenology or weather. - **A yield far off
without stress.** If no stress is active and the yield is still wrong,
look at phenology (`PHU`, `TBS`, `TOP`) and potential growth (`WA`,
`DMLA`), not at water or nitrogen.

**Example.** In two wheat years after warm, dry springs, every run gave
the same yield with no water or N stress. The yields were 3.6 vs 7.6–8.3
t/ha observed, and 4.2 vs 5.6 t/ha observed. This points to a phenology
limitation that calibrating wheat yield parameters cannot fix. It is
reported as a limitation.

### Screen the run with plausibility rules

[`check_plausibility()`](https://edbertolima.github.io/apexr/reference/check_plausibility.md)
applies a fixed set of rules to a finished run, so that nothing in the
list above is forgotten. The rules come from SWAT Check (White et al.,
2014), a screening tool for SWAT, adapted to a field-scale APEX run.
They cover the water partition, the nitrogen cycle, nitrogen losses and
stress days. Each indicator is a long-term annual mean and is compared
with a range;
[`plausibility_rules()`](https://edbertolima.github.io/apexr/reference/plausibility_rules.md)
returns the ranges so you can edit them.

``` r

chk <- check_plausibility("output/baseline/outputs/OUT/SITE1_1.OUT",
                          sad = "output/baseline/outputs/SAD/SITE1_1.SAD",   # daily water terms and CN
                          acy = "output/baseline/outputs/ACY/SITE1_1.ACY")   # stress days
dplyr::filter(chk, status %in% c("low", "high"))
attr(chk, "context")          # the annual totals the ratios are based on
```

The `.OUT` file must contain the N balance tables. The water indicators
need the `.SAD` file (print it with `print_daily = TRUE`), and the
stress indicators the `.ACY` file. The rules were written for
watersheds. A flag is a reason to look, not a verdict. Some ranges are
wide, and some do not fit every site: for example, nitrate leaching is
often below 21 % of the fertiliser N in a dry climate.

**Example.** The calibrated plough run gave these flags (1996–2026
means):

| Indicator                         | Value         | Range     | Status |
|-----------------------------------|---------------|-----------|--------|
| Nitrate in surface runoff         | 36 kg N/ha/yr | 0.15–4.7  | high   |
| Runoff N solubility ratio         | 0.90          | 0.10–0.85 | high   |
| Total N losses / fertiliser N     | 0.57          | 0.10–0.40 | high   |
| Nitrate leaching / fertiliser N   | 0.19          | 0.21–0.38 | low    |
| Surface runoff / expected from CN | 0.19          | 0.5–1.5   | low    |

With only 19 mm of runoff per year, 36 kg of nitrate N in it means about
190 mg N/L, which is not plausible. The cause was an input: `P14`, the
ratio of the nitrate concentration in runoff to that in percolating
water (range 0.1–1), was at its maximum of 1.0 and had never been
checked. The two “low” flags were accepted for a flat loess field in a
dry climate.

## Step 3. Measure skill against simple benchmarks

Before calibrating, measure how good the model is. Use simple
benchmarks, not only NSE or RMSE. See [Evaluating APEX with benchmark
efficiencies](https://edbertolima.github.io/apexr/articles/benchmark_evaluation.md).
The lowest benchmark efficiency (BME) over an ensemble of simple models
tells you whether the model adds anything.

**Example.** Uncalibrated, over all crop-years and blocks 2006–2023, the
yield NSE was 0.07. The BME against the crop-mean benchmark was −5.3
(bootstrap 5–95 %: −8.3 to −2.9). For daily PET (2006–2023, against the
gridded reference ET0 product WINFORE), the NSE of 0.89 looked good. Yet
a linear regression on radiation and temperature, fitted
leave-one-year-out, beat the model (BME −0.21). After calibrating
`P23`/`P34`, the BME rose to 0.59.

## Step 4. Calibrate

### Choose the parameters

1.  Start from processes, not from a long list. See [How APEX simulates
    crops, water and
    carbon](https://edbertolima.github.io/apexr/articles/apex_processes.md).
2.  Screen candidates with Morris or Sobol ([Parameter sensitivity
    analysis](https://edbertolima.github.io/apexr/articles/par_sensitivity.md)).
    Keep the parameters that matter for your outputs.
3.  Take ranges from the manual or the literature. If the best value
    sits at a range edge after a round, widen that range and run again.

**Example.** First calibration round, Sobol total-order indices: -
Yields of the calibrated crops (maize and winter wheat) were dominated
by `P26` (Ti about 0.9). For winter crops, `P26` is the fraction of
maturity at which spring growth starts. The 12 crop parameters together
had Ti \< 0.1. - SOC was dominated by `P70` (0.7–1.1) and `P52`
(0.1–0.3).

`P26` stood at 0.05 in the original `PARM1501`, against a manual default
of 0.5. It was therefore given a range of 0.1–0.6 in later rounds. The
best set has 0.45; across the 57 Pareto sets the median is 0.40 (range
0.10–0.54).

apexr samples are ordinary sensobol matrices, so the package’s own plots
can be used directly: `sensobol::plot()` for the indices and
[`sensobol::plot_scatter()`](https://rdrr.io/pkg/sensobol/man/plot_scatter.html)
for dotty plots ([Parameter sensitivity
analysis](https://edbertolima.github.io/apexr/articles/par_sensitivity.md)).

![Bar chart of first-order and total-order Sobol indices with confidence
intervals for the 12 most influential parameters of the composite
calibration score.](figures/sobol_indices.png)

Bar chart of first-order and total-order Sobol indices with confidence
intervals for the 12 most influential parameters of the composite
calibration score.

*Figure 3. Sobol indices of the composite calibration score, round 4 of
the example (sensobol::plot).*

### Calibrate in order

1.  **PET** (`P23`, `P34`) against reference ET0.
2.  **Yields, SOC and, if available, soil water together.** Calibrating
    them one after the other hides trade-offs.
3.  **Score each objective in a normalised form:**
    - yields: nRMSE per crop, weighted by the number of observed years;
    - SOC: RMSE by depth, divided by the observed mean;
    - soil water: RMSE, divided by the observed mean.

The code below assumes: - `params`: the parameter ranges (see [Parameter
sampling and model
calibration](https://edbertolima.github.io/apexr/articles/par_sampl_calib.md)); -
`soil`: a table with one row per block and that block’s measured soil
values; - `make_hook()`: the extraction function defined in [APEX
executables](https://edbertolima.github.io/apexr/articles/executables_daily_climate.md).

``` r

apex$create_sample_matrices(params, gsa_method = list(method = "SENSOBOL",
  arguments = list(matrices = c("A", "B", "AB"), samplesize = 128, order = "first", type = "QRN")))
X <- as.data.frame(apex$globalInputs$sample_matrices$sampling_object$X)
design <- tidyr::expand_grid(block = soil$block, sample_id = seq_len(nrow(X))) |>
  dplyr::mutate(run_idx = dplyr::row_number())
set_samples(apex, tidyr::expand_grid(dplyr::select(soil, -block), X) |> format_apex_parameter(), blocks = design)

sensor_dates <- seq(as.Date("2019-06-01"), as.Date("2019-09-30"), by = "day")
apex$update_PRNT(output_ext = c("ACY", "ACN", "DHS"), save_output = TRUE, over_write_PRNT = TRUE)
apex$RunAPEX(copy_inputs = TRUE, save_outputs = TRUE, output_ext = c("ACY", "ACN", "DHS"), print_daily = FALSE,
             post_run = make_hook(sensor_dates, depths = c(0.10, 0.30)),   # daily soil water per run
             ncores = parallelly::availableCores(omit = 1))
```

### Report the trade-off

No single parameter set usually fits all crops, SOC and soil water. Keep
the **Pareto front**: the sets that no other set beats on every
objective. Report its spread for the quantities you publish, for example
nitrate leaching, SOC change or treatment differences. Do not report a
single “best” set.

**Example.** 37 parameters were sampled with `samplesize = 128`, giving
128 × (2 + 37) = 4,992 parameter sets, each run for 3 blocks × 2
treatments. The Pareto front (objectives: row crops, cereals, SOC) had
57 members. Across those 57 sets, the no-till minus plough difference in
nitrate leaching below 1.2 m (2006–2023 mean) was −23.8 to −15.7 kg
N/ha/yr (5–95 % range), and no-till leached less in every set.

![Scatter of row-crop error against cereal error for 4,992 parameter
sets in grey, with the 57 Pareto sets in blue and the compromise set
highlighted.](figures/pareto_front.png)

Scatter of row-crop error against cereal error for 4,992 parameter sets
in grey, with the 57 Pareto sets in blue and the compromise set
highlighted.

*Figure 4. Trade-off between row crops and cereals in the example
calibration. The third objective, SOC, is not shown.*

![Dot-and-range chart of no-till minus plough differences over the 57
Pareto sets: leaching, mineralisation and evapotranspiration negative,
percolation positive.](figures/ensemble_effects.png)

Dot-and-range chart of no-till minus plough differences over the 57
Pareto sets: leaching, mineralisation and evapotranspiration negative,
percolation positive.

*Figure 5. Treatment effects reported as ranges over the Pareto ensemble
(median and 5–95 %). Each row has its own unit.*

### Practical points

- Run tens of thousands of simulations with a fast executable, then
  re-run the selected sets with the official one.
- Keep the computer awake during long runs. Then find the runs without
  output, and the runs whose output contains `NaN`. A run can write all
  its files and still contain `NaN`. Re-run only the failed runs, and
  check that a re-run reproduces an original output exactly.

``` r

out_dir <- "output/cal/outputs"
acy  <- fs::dir_ls(file.path(out_dir, "ACY"), glob = "*.ACY")
done <- run_index(acy[fs::file_size(acy) > 0])
missing <- setdiff(design$run_idx, done)                       # runs to re-run

outs <- fs::dir_ls(file.path(out_dir, "OUT"), glob = "*.OUT")   # needs "OUT" in output_ext
bad  <- run_index(outs[vapply(outs, function(f) any(grepl("NaN", readLines(f, warn = FALSE))), logical(1))])
```

- Daily outputs: extract the values you need with a `post_run` hook
  instead of keeping the files.

## Step 5. Validate

Use data the calibration did not see: - **Other years:** management and
yields after the calibration period. - **Other variables:** soil water,
Nmin, SOC from an independent survey, sensor data. - **Other plots or
methods:** leave-one-plot-out tests; a nearby weather station with soil
temperature.

State for every score whether the data were used in calibration
(in-sample) or not (out-of-sample).

Report validation scores with the same metrics and benchmarks as the
calibration.

**Example.** The parameter sets were calibrated on yields and SOC only.
All soil water data were therefore out-of-sample. - Soil water at 0–25
cm in four sampling campaigns, 2022–2026 (3 blocks per treatment): RMSE
0.03–0.06 m³/m³. - Yields for the two years after the calibration period
(maize, then winter wheat): within 2–8 % for three of four
treatment-years, but −25 % for one. - Daily soil temperature (2019
sensors, and a weather station 2008–2026): the model could not reproduce
it. The cause is a model limitation (see [How APEX simulates crops,
water and
carbon](https://edbertolima.github.io/apexr/articles/apex_processes.html#soil-temperature)).

## Step 6. Final runs and reporting

1.  Re-run the selected parameter sets with the **official executable**
    and compare them with the calibration runs. Record the executable’s
    checksum (`tools::md5sum(apexr::apex_command())`).
2.  For climate projections, run every climate model and scenario, and
    report the spread between them. In a three-site study with four
    models, the differences between climate models outweighed the effect
    of no-till on simulated winter-wheat yields (Meurer et al., 2026).
3.  If a newer APEX release is available, run the same parameter sample
    with both versions. Check whether the best sets and your conclusions
    change.
4.  Publish the following, so that others can reproduce the work:
    - the inputs, the parameter ranges and the selected sets;
    - the objective functions;
    - NSE and the lowest BME with its benchmark, for calibration and
      validation, marked in- or out-of-sample;
    - the spread over the Pareto sets for every reported quantity;
    - the APEX version and the executable’s checksum;
    - the decision log;
    - the limitations.

## Checklist

Original inputs untouched; sources, checksums and decisions logged

Control options justified against the manual; known release-note bugs
checked

Soil profile per plot; physically consistent; depth sufficient

Management compared with the records; PHU per crop-year from the
weather; schedule covers all years

Weather sources, bias correction and generated-weather period documented

CROPCOM S-curves strictly decreasing; observation units confirmed

Baseline: no `NaN`; water balance closes; PET vs ET0; stresses and
maturity plausible;
[`check_plausibility()`](https://edbertolima.github.io/apexr/reference/check_plausibility.md)
flags explained

Benchmark efficiencies before calibration

Parameters screened; ranges from the manual or literature; no best value
at a range edge

Multi-objective calibration; Pareto front reported

Validation on independent data, with benchmarks

Final runs with the official executable; checksum recorded; limitations
reported to the developers

## References

Coderre, P., Knoben, W., Thébault, C., Vásquez, N., Clark, M. and
Pietroniro, A. (2026). Technical Note: Using benchmark ensembles to
reduce the impact of streamflow variability on model performance
metrics. *Water Resources Research*, <doi:10.1029/2026WR043517>.

Meurer, K.H.E., Turek, M.E., Pullens, J.W.M., Moura Lima, E., Schreel,
J.D.M., Holzkämper, A. and Mehdi-Schulz, B. (2026). Site-specific
climate impacts outweigh no-till benefits for modelled winter wheat
yields across a European gradient. *European Journal of Soil Science*
77(3): e70363. <doi:10.1111/ejss.70363>.

Steglich, E.M., Osorio, J., Doro, L., Jeong, J., et al. (2023).
*Agricultural Policy/Environmental eXtender Model, User’s Manual,
Version 1501*. Texas A&M AgriLife, Blackland Research and Extension
Center, Temple, TX.

Turek, M.E., Pullens, J.W.M., Meurer, K.H.E., Moura Lima, E.,
Mehdi-Schulz, B. and Holzkämper, A. (2025). Pedotransfer functions
versus model structure: what drives variance in agro-hydrological model
results? *European Journal of Soil Science* 76(2): e70088.
<doi:10.1111/ejss.70088>.

White, M.J., Harmel, R.D., Arnold, J.G. and Williams, J.R. (2014). SWAT
Check: a screening tool to assist users in the identification of
potential model application problems. *Journal of Environmental Quality*
43: 208–214. <doi:10.2134/jeq2012.0039>.

Williams, J.R., Izaurralde, R.C., Williams, C. and Steglich, E.M.
(2023). *Agricultural Policy/Environmental eXtender Model, Theoretical
Documentation, Version 1501*. Blackland Research and Extension Center,
Temple, TX.
