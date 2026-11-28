# Reading and plotting APEX outputs

## In short

apexr reads the APEX output files you need most into tidy tables, and
plots them with a few functions. All plots are ggplot objects, so you
can change titles, scales or themes as usual.

| Question | Output file (print code) | Read with | Plot with |
|----|----|----|----|
| How much was harvested? | `.ACY` annual crop yield (24) | [`read_acy()`](https://edbertolima.github.io/apexr/reference/read_acy.md) | [`plot_yields()`](https://edbertolima.github.io/apexr/reference/plot_yields.md) |
| Does the water, N, C or P balance close, and where does the water go? | `.OUT` | [`read_balance()`](https://edbertolima.github.io/apexr/reference/read_balance.md) | [`plot_balance()`](https://edbertolima.github.io/apexr/reference/plot_balance.md) |
| When was the crop stressed, and by what? | `.SAD` daily subarea (11) | [`read_sad()`](https://edbertolima.github.io/apexr/reference/read_sad.md) | [`plot_stress()`](https://edbertolima.github.io/apexr/reference/plot_stress.md) |
| Soil water and temperature by depth | `.DHS` daily soil hydrology (42) | [`read_dhs()`](https://edbertolima.github.io/apexr/reference/read_dhs.md) | ggplot |
| Soil carbon by depth | `.ACN` annual soil C/N (21) | [`read_acn()`](https://edbertolima.github.io/apexr/reference/read_acn.md), [`soc_by_depth()`](https://edbertolima.github.io/apexr/reference/soc_by_depth.md) | ggplot |
| Was the PHU in my schedule achievable? | weather file + schedule | [`compute_phu()`](https://edbertolima.github.io/apexr/reference/compute_phu.md), [`check_phu()`](https://edbertolima.github.io/apexr/reference/compute_phu.md) |  |
| Which parameter sets are best on several objectives? | your scores | [`pareto_front()`](https://edbertolima.github.io/apexr/reference/pareto_front.md), [`compromise_set()`](https://edbertolima.github.io/apexr/reference/pareto_front.md) | [`plot_pareto()`](https://edbertolima.github.io/apexr/reference/plot_pareto.md), [`plot_dotty()`](https://edbertolima.github.io/apexr/reference/plot_dotty.md) |

Ask APEX to print a file with `update_PRNT()`. Daily files are only
copied when `print_daily = TRUE`, or read with a `post_run` hook (see
[APEX executables, daily outputs and climate
runs](https://edbertolima.github.io/apexr/articles/executables_daily_climate.md)).

## The example runs

The examples come from three long-term tillage trials of the EJP SOIL
SoilX project. All three were run with the same APEX setup, 1996–2021,
comparing plough and no-till: - Hollabrunn, Austria (loess Chernozem); -
CENTS Flakkebjerg, Denmark (Glossic Phaeozem); - FAST Reckenholz,
Switzerland (calcaric Cambisol).

Except for the yield and calibration examples, the runs use the default
parameters of that setup. **They are uncalibrated and show how the
functions work, not results about the sites.**

``` r

library(apexr)
library(dplyr)

runs <- c("Hollabrunn_plough", "Hollabrunn_no-till", "CENT_plough", "CENT_no-till", "FAST_plough", "FAST_no-till")
for (r in runs) {
  apex <- apexr_editor$new(project_path = "SoilX/TxtInOut")
  apex$setup_apex_folder(run_path = file.path("examples", r), overwrite = TRUE)
  apex$update_APEXRUN(ASTN = ..., ISIT = ..., ISUB = ...)        # site and subarea of the trial and treatment
  apex$update_PRNT(output_ext = c("ACY", "OUT", "SAD"), save_output = TRUE, over_write_PRNT = TRUE)
  apex$RunAPEX(output_ext = c("ACY", "OUT", "SAD"), print_daily = TRUE, save_outputs = TRUE)
}
```

## Mass balances

At the end of a run, APEX prints balances for soil water (m³), N (kg), C
(t) and P (kg), for each subarea and in total. The values are summed
over the whole simulation and the whole subarea.
[`read_balance()`](https://edbertolima.github.io/apexr/reference/read_balance.md)
labels each term as `input`, `output`, `storage` (beginning and final
stocks) or `check` (`DF` difference, `PER` relative error). Give the
subarea area to get mm or kg/ha.

``` r

wb <- read_balance("examples/CENT_plough/outputs/OUT/CENTIT_1.OUT", balance = "water", area_ha = 1.0)
wb |> filter(scope == "subarea", role != "other") |> select(var, value, value_per_ha, role, description)
```

To compare runs, read them into one table with a label column and pass
that column as `group`:

``` r

files <- Sys.glob("examples/*/outputs/OUT/*.OUT")
wb <- bind_rows(lapply(files, function(f) read_balance(f, "water") |>
  mutate(run = basename(dirname(dirname(dirname(f)))))))
plot_balance(wb, group = "run")
```

![Six panels with input and output bars of the soil water balance for
three sites and two treatments; outputs are split into
evapotranspiration, water yield and
percolation.](figures/balance_water_sites.png)

Six panels with input and output bars of the soil water balance for
three sites and two treatments; outputs are split into
evapotranspiration, water yield and percolation.

*Figure 1. Soil water balance of the six example runs, as shares of
precipitation. First check the balance error: `DF` and `PER` are close
to 0 in all runs. Then compare the outputs. Hollabrunn (about 515 mm
precipitation) loses most water as evapotranspiration. At the two wetter
sites, water yield and percolation take more than half. Uncalibrated
runs.*

The N and C balances work the same way. By default
[`plot_balance()`](https://edbertolima.github.io/apexr/reference/plot_balance.md)
shows fluxes only, because the beginning and final soil stocks are much
larger than the yearly fluxes. Add them with `storage = TRUE`.

![Input and output bars of the nitrogen balance for plough and no-till
at Hollabrunn: inputs fertiliser, fixation and rainfall; outputs crop
removal, leaching, denitrification and
volatilisation.](figures/balance_n_hollabrunn.png)

Input and output bars of the nitrogen balance for plough and no-till at
Hollabrunn: inputs fertiliser, fixation and rainfall; outputs crop
removal, leaching, denitrification and volatilisation.

*Figure 2. N fluxes at Hollabrunn, 1996–2021 (uncalibrated). Use this
view to see whether leaching or denitrification dominate the losses
before you compare treatments.*

## Daily crop stress

[`read_sad()`](https://edbertolima.github.io/apexr/reference/read_sad.md)
reads the daily subarea file: one row per day and growing crop, with the
heat-unit index (`HUI`), leaf area (`LAI`), biomass and the stress
factors. Each factor is 1 without stress. `REG`, the smallest factor of
the day, scales that day’s growth.
[`plot_stress()`](https://edbertolima.github.io/apexr/reference/plot_stress.md)
shades each crop’s growing period:

``` r

sad <- bind_rows(
  read_sad("examples/CENT_plough/outputs/SAD/CENTIT_1.SAD") |> mutate(treatment = "plough"),
  read_sad("examples/CENT_no-till/outputs/SAD/CENTNT_1.SAD") |> mutate(treatment = "no-till"))
plot_stress(sad, vars = c("WS", "NS", "TS", "REG"), from = "2010-01-01", to = "2014-12-31", group = "treatment")
```

![Four stacked panels of daily stress factors for winter wheat and
barley at CENTS 2010 to 2014, plough and no-till: temperature limits
growth in spring and autumn, water and nitrogen stress appear late in
some seasons.](figures/stress_cent.png)

Four stacked panels of daily stress factors for winter wheat and barley
at CENTS 2010 to 2014, plough and no-till: temperature limits growth in
spring and autumn, water and nitrogen stress appear late in some
seasons.

*Figure 3. Daily stress at CENTS Flakkebjerg, 2010–2014 (uncalibrated).
Temperature (`TS`) limits growth in spring and autumn. Water (`WS`) and
nitrogen (`NS`) stress appear at the end of some wheat seasons, and are
stronger under plough in 2014. This is how to check why a year’s yield
is off: if `REG` stays near 1 while the yield is wrong, look at
phenology and potential growth, not at water or nitrogen.*

## Yields

[`plot_yields()`](https://edbertolima.github.io/apexr/reference/plot_yields.md)
takes any table with `obs` and `sim` per crop-year. Build it by joining
[`read_acy()`](https://edbertolima.github.io/apexr/reference/read_acy.md)
output (`YLDG`, t/ha) to your observations:

``` r

sim <- bind_rows(lapply(Sys.glob("runs/*/outputs/ACY/*.ACY"), function(f)
  read_acy(f) |> mutate(run = run_index(f))))
yl <- sim |> inner_join(obs, by = c("YR", "CPNM")) |> rename(sim = YLDG, obs = obs_yield)
plot_yields(yl, group = "treatment")                 # simulated vs observed, 1:1 line
plot_yields(yl, group = "treatment", type = "time")   # both over time
```

![Two scatter panels of simulated against observed yields for no-till
and plough at Hollabrunn, coloured by crop; most crops are close to the
1:1 line, sugar beet is far below it.](figures/yields_scatter.png)

Two scatter panels of simulated against observed yields for no-till and
plough at Hollabrunn, coloured by crop; most crops are close to the 1:1
line, sugar beet is far below it.

*Figure 4. Calibrated Hollabrunn baseline, 2006–2023, mean of three
blocks. Sugar beet (SGBT) is far below the line: a model limitation
documented in [Checking and calibrating an APEX
project](https://edbertolima.github.io/apexr/articles/check_and_calibrate.md).*

![Observed and simulated yields over time for the two treatments,
coloured by crop.](figures/yields_time.png)

Observed and simulated yields over time for the two treatments, coloured
by crop.

*Figure 5. The same data over time (`type = "time"`). Filled points:
observed; open points: simulated.*

## Heat units (PHU)

The heat units to maturity (`PHU`) on each planting operation must be
achievable between sowing and harvest.
[`check_phu()`](https://edbertolima.github.io/apexr/reference/compute_phu.md)
computes the available heat units from your weather file, the same way
APEX accumulates them:

``` r

plantings <- data.frame(
  crop    = c("BARL", "CORN", "BARL"),
  sow     = as.Date(c("2006-04-07", "2009-04-17", "2021-03-29")),
  harvest = as.Date(c("2006-07-24", "2009-10-09", "2021-07-20")),
  phu     = c(2412, 1640, 2412),        # values in the .OPC file
  tbs     = c(0, 8, 0))                 # base temperature from CROPCOM.DAT
check_phu(plantings, "TxtInOut/AT8520.DLY")
```

    #>   crop        sow    harvest  phu tbs hu_available ratio
    #> 1 BARL 2006-04-07 2006-07-24 2412   0         1744  0.72
    #> 2 CORN 2009-04-17 2009-10-09 1640   8         1722  1.05
    #> 3 BARL 2021-03-29 2021-07-20 2412   0         1732  0.72

A ratio well below 1 means the crop cannot mature by the harvest date.
Here, barley carried the winter-wheat PHU. Set `phu` to `hu_available`
(or to the observed maturity date) before calibrating crop parameters.

## Calibration results: Pareto front and dotty plots

With several objectives,
[`pareto_front()`](https://edbertolima.github.io/apexr/reference/pareto_front.md)
marks the parameter sets that no other set beats on all of them.
[`compromise_set()`](https://edbertolima.github.io/apexr/reference/pareto_front.md)
picks the one closest to the ideal point.
[`plot_pareto()`](https://edbertolima.github.io/apexr/reference/plot_pareto.md)
shows two objectives at a time:

``` r

scores <- read.csv("cal/scores.csv")               # one row per parameter set: row_crops, cereals, SOC
k <- compromise_set(scores, c("row_crops", "cereals", "SOC"))
plot_pareto(scores, "row_crops", "cereals", objectives = c("row_crops", "cereals", "SOC"), highlight = k)
```

![Scatter of row-crop error against cereal error for 4,992 parameter
sets, front members in blue and the compromise set in
orange.](figures/pareto_function.png)

Scatter of row-crop error against cereal error for 4,992 parameter sets,
front members in blue and the compromise set in orange.

*Figure 6. Round-4 calibration at Hollabrunn: 4,992 parameter sets,
front on three objectives.*

[`plot_dotty()`](https://edbertolima.github.io/apexr/reference/plot_dotty.md)
plots an objective against each parameter. It works with any sample,
including LHS and Morris. For Sobol samples,
[`sensobol::plot_scatter()`](https://rdrr.io/pkg/sensobol/man/plot_scatter.html)
does the same ([Parameter sensitivity
analysis](https://edbertolima.github.io/apexr/articles/par_sensitivity.md)).

``` r

X <- apex$globalInputs$sample_matrices$sampling_object$X
plot_dotty(X, scores$composite, params = names(X)[1:6], best = 50)
```

![Six dotty plots of the composite score against parameter values; the
50 best runs are orange.](figures/dotty_function.png)

Six dotty plots of the composite score against parameter values; the 50
best runs are orange.

*Figure 7. A lower envelope that rises with the parameter, as for `P26`,
means the data constrain it. The 50 best runs spread over the whole
range of `WA_CORN`, so the score does not constrain that parameter.*

## Your own plots

The readers return tidy tables, so ggplot2 works directly. Use
[`apexr_theme()`](https://edbertolima.github.io/apexr/reference/apexr_theme.md)
for the same look:

``` r

library(ggplot2)
dhs <- read_dhs("runs/site1/outputs/DHS/SITE1_1.DHS")
ggplot(dplyr::filter(dhs, z_bottom <= 0.3), aes(date, theta, colour = factor(layer))) +
  geom_line() + labs(y = "Soil water (m³/m³)", colour = "Sublayer") + apexr_theme()
```
