# Evaluating APEX with benchmark efficiencies

## In short

The Nash–Sutcliffe efficiency (NSE) compares the model with one
benchmark: the observed mean. For data with a strong seasonal cycle,
such as soil temperature, soil water or PET, the mean is an easy
benchmark. A model can reach an NSE above 0.5 and still be worse than a
simple seasonal or regression model. Coderre et al. (2026) generalise
the NSE to any benchmark (the benchmark efficiency, BME). They recommend
reporting the **lowest BME over an ensemble of simple benchmarks**. This
article shows how to do that with apexr for field-scale APEX outputs.

## The benchmark efficiency

For observations $`o_t`$, simulations $`s_t`$ and benchmark predictions
$`b_t`$:

``` math
BME = 1 - \frac{\sum_t (o_t - s_t)^2}{\sum_t (o_t - b_t)^2}
```

- BME = 1: perfect simulation.
- BME = 0: the model is exactly as good as the benchmark.
- BME \< 0: the benchmark is better.

With $`b_t = \bar{o}`$, BME is the NSE.

``` r

library(apexr)
benchmark_efficiency(obs, sim, bench = mean(obs))     # = NSE
benchmark_efficiency(obs, sim, bench = b_seasonal)     # against any benchmark series
```

Coderre et al. (2026) evaluated streamflow models across North America.
Two findings from their abstract: - BME patterns for single benchmarks
depend on the flow regime. - Taking the lowest BME over the ensemble
reduces that dependence, because each catchment is then judged against
the benchmark that best captures its own variability.

The largest differences between NSE and BME were in strongly seasonal
catchments. There, simulations called “satisfactory” by NSE did not beat
simple benchmarks.

## Benchmarks for field-scale outputs

Coderre et al. built their ensemble for streamflow. For a field
experiment, choose benchmarks that a practitioner could build without a
process model, from the same data:

| Output | Benchmarks (examples) |
|----|----|
| Crop yield | Crop mean; crop × treatment mean; previous comparable year; linear trend |
| Daily soil water | Observed mean; antecedent precipitation index (API) regression; day-of-year climatology |
| Daily soil temperature | Observed mean; air temperature; regression on lagged (moving-average) air temperature |
| Daily PET / ET | Day-of-year climatology; regression on radiation and temperature |
| SOC by depth | Initial value (no change); mean of the other plots |

Rules: - **Fit each benchmark without the year or plot it predicts**
(leave-one-out): leave out a year for yields, or a plot for sensor
series. - **Score the model and all benchmarks on the same days and
plots.** - **Compare like with like.** If the model was calibrated on
the data you score, the model has seen them and the benchmarks have not.
Say so, and prefer data that were not used in calibration. - **Report
the lowest BME**, which benchmark gave it, and the NSE for comparison. -
**Give uncertainty**: a block bootstrap over years or plots (see the
example below).

## Example: daily soil water and temperature

The example is a tillage experiment in eastern Austria: - ploughing vs
no-till, sensors at 10 and 30 cm in two or three plots per treatment; -
June–September 2019, 242–366 plot-days per series.

The model is the APEX parameter set calibrated on yields and SOC. The
sensor data were not used in calibration, so the comparison is
out-of-sample. Benchmarks are fitted leave-one-plot-out.

The code below assumes a data frame `d` with one row per plot and day,
and columns `plot`, `date`, `obs` (sensor value), `sim` (APEX) and
`Tair` (daily mean air temperature). Each plot must have a complete
daily series, because the moving average needs consecutive days.

``` r

ema <- function(x, k) { y <- x; for (i in seq_along(x)[-1]) y[i] <- k * y[i - 1] + (1 - k) * x[i]; y }
add_ema <- function(d, k) { d$x <- ave(d$Tair, d$plot, FUN = function(v) ema(v, k)); d }   # per plot

d$b_mean <- d$b_lag <- NA
for (p in unique(d$plot)) {
  train <- d[d$plot != p & !is.na(d$obs), ]
  test  <- d$plot == p
  # mean benchmark
  d$b_mean[test] <- mean(train$obs)
  # lagged-air-temperature benchmark: memory k and regression fitted on the other plots
  k <- optimize(function(k) sum(resid(lm(obs ~ x, add_ema(train, k)))^2), c(0, 0.95))$minimum
  m <- lm(obs ~ x, add_ema(train, k))
  d$b_lag[test] <- predict(m, add_ema(d[test, ], k))
}

bme <- c(mean    = benchmark_efficiency(d$obs, d$sim, d$b_mean),   # = NSE with a leave-one-plot-out mean
         air     = benchmark_efficiency(d$obs, d$sim, d$Tair),
         air_lag = benchmark_efficiency(d$obs, d$sim, d$b_lag))
bme; names(which.min(bme))
```

| Variable | Depth | NSE (mean benchmark) | Lowest BME | Hardest benchmark |
|----|----|----|----|----|
| Soil water | 10 cm | 0.44–0.52 | 0.44–0.52 | Mean / API |
| Soil water | 30 cm | 0.49–0.61 | 0.45–0.61 | API / mean |
| Soil temperature | 10 cm | 0.48–0.52 | −0.83 to −0.69 | Lagged air temperature |
| Soil temperature | 30 cm | 0.21–0.23 | −2.28 to −1.58 | Lagged air temperature |

![Dot plot per sensor series showing NSE and the lowest BME; for soil
water both are positive, for soil temperature NSE is positive but the
lowest BME is negative.](figures/nse_vs_bme.png)

Dot plot per sensor series showing NSE and the lowest BME; for soil
water both are positive, for soil temperature NSE is positive but the
lowest BME is negative.

*Figure 1. NSE and lowest BME for each 2019 sensor series. A long grey
link means the mean is a much weaker benchmark than the best simple
model.*

![Daily soil temperature at 30 cm in summer 2019 for one plot: the
benchmark follows the measurements closely, APEX is colder and reacts
too strongly to daily weather.](figures/benchmark_example.png)

Daily soil temperature at 30 cm in summer 2019 for one plot: the
benchmark follows the measurements closely, APEX is colder and reacts
too strongly to daily weather.

*Figure 2. One plot of the example: measured soil temperature, APEX and
the lagged-air-temperature benchmark (fitted on the other plots).*

*Ranges are over the two treatments. NSE and BME use the same 242–366
plot-days per series.*

Reading the table: - **Soil water:** the model beats every simple
benchmark (lowest BME 0.44–0.61), on data it was not calibrated on. -
**Soil temperature at 10 cm:** a reader judging by NSE (about 0.5) would
accept the simulation. Yet a regression on lagged air temperature is
clearly better (BME −0.7 to −0.8). - **Soil temperature at 30 cm:** the
model is worse than all simple benchmarks. This pointed to a structural
problem in the soil-temperature routine, which was then confirmed (see
[How APEX simulates crops, water and
carbon](https://edbertolima.github.io/apexr/articles/apex_processes.html#soil-temperature)).

The same approach on yields (2006–2023, all crop-years and blocks)
showed something NSE hid: - Before calibration, the yield NSE was 0.07,
but the model was far worse than the crop-mean benchmark (BME −5.3;
bootstrap 5–95 %: −8.3 to −2.9). - In the first calibration round (maize
and wheat), no parameter set beat the crop × treatment mean (best BME
−0.03). Later rounds did not change this. The model reproduced the mean
yield level, but not the year-to-year variation.

## Uncertainty

BME values from a few years or plots are uncertain. Resample whole years
(for multi-year series) or whole plots (for one season of sensor data),
with replacement. Recompute model and benchmark errors on each resample,
and report the 5–95 % range. With only 2–3 plots per treatment, the
range is wide; say so.

``` r

boot_bme <- function(d, unit = "year", R = 1000) {
  units <- unique(d[[unit]])
  replicate(R, {
    s <- do.call(rbind, lapply(sample(units, replace = TRUE), function(u) d[d[[unit]] == u, ]))
    benchmark_efficiency(s$obs, s$sim, s$bench)
  })
}
d$bench <- d$b_lag
quantile(boot_bme(d, unit = "plot"), c(0.05, 0.95))
```

## Recommendations

1.  Choose the benchmarks before looking at the model results, and keep
    them simple.
2.  Fit each benchmark leave-one-out, and score model and benchmarks on
    the same days and plots.
3.  Report NSE, every BME, and the lowest BME with its benchmark and a
    bootstrap range.
4.  Use the lowest BME, not NSE, to decide whether a calibration is good
    enough, and to compare sites, variables or model versions.
5.  A negative lowest BME is a result. It shows where the model needs
    better inputs or process descriptions, or where a simpler model is
    the better tool.

## Reference

Coderre, P., Knoben, W., Thébault, C., Vásquez, N., Clark, M. and
Pietroniro, A. (2026). Technical Note: Using benchmark ensembles to
reduce the impact of streamflow variability on model performance
metrics. *Water Resources Research*, <doi:10.1029/2026WR043517>.
