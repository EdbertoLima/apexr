# Preparing APEX inputs

## In short

An APEX project for a field trial needs four kinds of input. The model’s
results depend more on them than on any parameter:

| Input | Files | apexr helpers |
|----|----|----|
| Site and field geometry | `.SIT`, `.SUB` | `apexr_editor$update_APEXRUN()`, [`read_APEXFiles()`](https://edbertolima.github.io/apexr/reference/read_APEXFiles.md) |
| Management | `.OPC` operation schedule | [`format_opc_line()`](https://edbertolima.github.io/apexr/reference/format_opc_line.md), [`check_phu()`](https://edbertolima.github.io/apexr/reference/compute_phu.md) |
| Weather | `.DLY` daily weather, `.WP1` monthly statistics | [`read_DLY()`](https://edbertolima.github.io/apexr/reference/read_DLY.md), [`write_DLY()`](https://edbertolima.github.io/apexr/reference/read_DLY.md) |
| Soil | `.SOL` profile, or per-plot values | [`soil_matrix()`](https://edbertolima.github.io/apexr/reference/soil_matrix.md), [`soil_profile()`](https://edbertolima.github.io/apexr/reference/soil_matrix.md), [`set_samples()`](https://edbertolima.github.io/apexr/reference/set_samples.md) |

This article shows how to build and check each one. The examples come
from three long-term tillage trials of the EJP SOIL SoilX project:
Hollabrunn (Austria), CENTS Flakkebjerg (Denmark) and FAST Reckenholz
(Switzerland). For the checks that follow, see [Checking and calibrating
an APEX
project](https://edbertolima.github.io/apexr/articles/check_and_calibrate.md).

## Management: the operation schedule

An `.OPC` file lists every operation with its rotation year (1 = first
simulated year), month and day, the operation code from `TILLCOM.DAT`,
and the machine, crop and fertiliser IDs, followed by seven operation
values. Their meaning depends on the operation:

| Operation (examples) | `OPV1` | `OPV5` | Note |
|----|----|----|----|
| Planting or sowing (drill, planter) | heat units to maturity, PHU | plant population (plants/m²) | one per crop and season |
| Fertilising | rate (kg/ha of the product) |  | fertiliser ID from `FERTCOM.DAT` |
| Harvest |  |  | then a kill operation ends the crop |
| Tillage (plough, harrow, disc) |  |  | depth and mixing come from `TILLCOM.DAT` |

Write each line with
[`format_opc_line()`](https://edbertolima.github.io/apexr/reference/format_opc_line.md).
It produces the fixed column layout APEX expects:

``` r

ops <- data.frame(year = 29, month = c(10, 10, 3), day = c(21, 22, 5),
                  op = c(218, 132, 261), crop = 10, fert = c(0, 0, 53),
                  opv1 = c(0, 2350, 48.6), opv5 = c(0, 350, 0),
                  comment = c("plough", "winter wheat sown", "fertiliser 180 kg/ha NAC (48.6 kg N)"))
lines <- mapply(function(y, m, d, op, crop, fert, v1, v5, cm)
  format_opc_line(y, m, d, op = op, machine = 54, crop = crop, fert = fert, opv = c(v1, 0, 0, 0, v5), comment = cm),
  ops$year, ops$month, ops$day, ops$op, ops$crop, ops$fert, ops$opv1, ops$opv5, ops$comment)
writeLines(c(readLines("TxtInOut/AT0ITC.OPC"), lines), "TxtInOut_new/AT0ITC.OPC")
```

Rules from practice: - **Convert units.** Fertiliser N must be in kg/ha
of the product’s N, for example 27 % N for calcium ammonium nitrate.
Plant population is in plants/m². - **Cover the whole simulation.** If
`NBYR` covers more years than the schedule, APEX repeats it from year 1.
Add a harmless operation in the last year if needed. - **Keep the file’s
line endings.** Many APEX inputs use Windows line endings. Write files
with `writeLines(..., sep = "\r\n")` if the original has them. - **For
future scenarios**, use average management per site and crop: mean
sowing, fertilising and harvest dates and rates of the observed years.
This was done in the SoilX model comparison.

### Heat units to maturity

The PHU on each planting line must be achievable between sowing and
harvest. Compute it from the weather file with
[`check_phu()`](https://edbertolima.github.io/apexr/reference/compute_phu.md).
It accumulates heat units exactly as APEX does (see [Reading and
plotting APEX
outputs](https://edbertolima.github.io/apexr/articles/outputs_and_plots.html#heat-units-phu)):

``` r

check_phu(data.frame(crop = "WWHT", sow = as.Date("2024-10-22"), harvest = as.Date("2025-07-15"),
                     phu = 2401, tbs = 0), "TxtInOut/AT8520.DLY")
```

## Weather

The `.DLY` file has one line per day: year, month, day, solar radiation
(MJ/m²), maximum and minimum temperature (°C), precipitation (mm),
relative humidity (fraction) and wind speed (m/s).
[`read_DLY()`](https://edbertolima.github.io/apexr/reference/read_DLY.md)
reads it, and
[`write_DLY()`](https://edbertolima.github.io/apexr/reference/read_DLY.md)
writes a data frame with these columns in the right format.

``` r

w <- read_DLY("TxtInOut", "AT8520.DLY")
new <- data.frame(DATE = seq(as.Date("2024-01-01"), as.Date("2024-12-31"), "day"),
                  SRAD = ..., TMAX = ..., TMIN = ..., PRCP = ..., RHUM = ..., WIND = ...)
write_DLY(new, file_name = "AT8520_2024.DLY", dateformat = "%Y-%m-%d")
```

Rules from practice: - **Station records end.** The station of a trial
may close, or move. Check its period before using it. - **Combining
sources.** When you extend a record with gridded data (for Austria:
GeoSphere SPARTACUS, INCA, WINFORE), bias-correct the new source per
month over a common period. Then check annual and monthly totals against
the old record. - **Check against an independent station.** Use one the
model weather did not come from (Figure 1). - **Generated weather.**
After the last day of the `.DLY` file, APEX generates weather from the
`.WP1` statistics. The `.OUT` file says when (“GENERATED WEATHER
STARTS”).

![Scatter of monthly precipitation in the model weather file against the
on-site station at Hollabrunn, 2010 to 2022, close to the 1:1
line.](figures/weather_check.png)

Scatter of monthly precipitation in the model weather file against the
on-site station at Hollabrunn, 2010 to 2022, close to the 1:1 line.

*Figure 1. Monthly precipitation of the Hollabrunn weather file against
the trial’s own station, 2010–2022. The two agree closely (r = 0.95),
with a small mean difference.*

## Soil

APEX describes the soil in layers. For each layer you give at least: -
the depth to the layer bottom (`Z`, m); - bulk density (`BD`, t/m³); -
the water content at wilting point (`UW`) and field capacity (`FC`),
m³/m³; - sand and silt (`SAN`, `SIL`, %); - organic carbon (`WOC`, %); -
pH; - saturated conductivity (`SATC`, mm/h).

### One profile per plot

Plots of a trial often differ in their measured soil. Keep the
differences: give each plot its own values, as fixed `SOILCOM` changes
per run.
[`soil_matrix()`](https://edbertolima.github.io/apexr/reference/soil_matrix.md)
builds that table from a long list of measurements:

``` r

meas <- read.csv("soil_measurements.csv")      # block, layer, variable, value
soil <- soil_matrix(meas, id = "block")        # one row per block, one column per variable and layer

# combine with a parameter sample: run k uses row k
design <- tidyr::expand_grid(block = soil$block, sample_id = seq_len(nrow(X))) |> dplyr::mutate(run_idx = dplyr::row_number())
set_samples(apex, tidyr::expand_grid(dplyr::select(soil, -block), X) |> format_apex_parameter(), blocks = design)
```

[`soil_profile()`](https://edbertolima.github.io/apexr/reference/soil_matrix.md)
turns the matrix back into a long table, for checks and plots (Figure
2).

![Four panels of soil profiles to 1.2 m depth for three trials: bulk
density, field capacity, organic carbon and wilting
point.](figures/soil_profiles_sites.png)

Four panels of soil profiles to 1.2 m depth for three trials: bulk
density, field capacity, organic carbon and wilting point.

*Figure 2. Measured soil profiles of the three SoilX trials, mean over
plots. FAST holds much more water below 0.3 m than the other two sites.
That difference affects drainage and crop water supply more than any
crop parameter.*

### Estimating hydraulic properties

If field capacity and wilting point were not measured, they are
estimated with pedotransfer functions (PTFs) from texture, bulk density
and organic carbon. The choice matters, but less in APEX than in models
based on the Richards equation. In a comparison of 18 PTFs and four
agro-hydrological models, the mean of a PTF ensemble performed better
than any single PTF (Turek et al., 2025). Use several PTFs and their
mean, and record which ones you used.

### Calibrate crops before soil

Change one group of inputs at a time. The SoilX model comparison worked
in this order: 1. Calibrate the crop parameters on yields, with the soil
inputs fixed. 2. Repeat the setup with the measured soil properties, and
check how the simulated variables change.

This keeps soil errors from being absorbed into crop parameters.

## Checklist

Management compared operation by operation with the field records; units
converted

PHU per crop and season from
[`check_phu()`](https://edbertolima.github.io/apexr/reference/compute_phu.md);
ratios close to 1

Schedule covers all simulated years

Weather sources, periods and bias correction documented; checked against
an independent station

Soil profile per plot, physically consistent (porosity \> FC \> WP); PTF
choice recorded

Every source and decision written in a log (see [Checking and
calibrating](https://edbertolima.github.io/apexr/articles/check_and_calibrate.html#principles))

## Reference

Turek, M.E., Pullens, J.W.M., Meurer, K.H.E., Moura Lima, E.,
Mehdi-Schulz, B. and Holzkämper, A. (2025). Pedotransfer functions
versus model structure: what drives variance in agro-hydrological model
results? *European Journal of Soil Science* 76(2): e70088.
<doi:10.1111/ejss.70088>.
