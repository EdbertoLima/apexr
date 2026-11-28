# Parameter sampling and model calibration

## Aim of this article

This article shows a calibration workflow with apexr, using crop yields
and soil organic carbon (SOC) of a long-term field experiment as the
example. It covers: 1. defining parameter ranges; 2. drawing parameter
samples; 3. running several plots; 4. collecting outputs; 5. scoring the
runs; 6. selecting acceptable parameter sets; 7. validating them.

The code chunks are not run when the site is built. They need your own
APEX project and executable (see [Get
started](https://edbertolima.github.io/apexr/articles/apexr.md)).

## R packages

``` r

library(apexr)
library(dplyr)
library(tidyr)
library(purrr)
library(ggplot2)
```

## Parameter sampling

### Defining parameter boundaries

Each column of a parameter table describes one change. It has two rows:
the lower and the upper bound.

    "<label>::<PARAM> | <FILE> | change = <type> [| <filter>]"

``` r

params <- tibble(
  # PARM1501: global parameters (set the value)
  "P26::P26 | PARM1501 | change = absval" = c(0.10, 0.60),    # N fixation
  "P52::P52 | PARM1501 | change = absval" = c(5, 15),         # tillage effect on residue decay rate
  # CROPCOM: crop parameters, changed relative to the database value for one crop
  "WA_WWHT::WA | CROPCOM | change = relchg | CROP == 'WWHT'"               = c(-0.20, 0.30),
  "HI_WWHT::HI | CROPCOM | change = relchg | CROP == 'WWHT'"               = c(-0.10, 0.20),
  "WA_CORN::WA | CROPCOM | change = relchg | CROP == 'CORN','CSIL'"        = c(-0.20, 0.30),
  # SOILCOM: soil parameters for one layer
  "FC1::FC | SOILCOM | change = absval | LAYER == 'LAYER_1'" = c(0.25, 0.32)
)
```

| `change =` | Meaning                    |
|------------|----------------------------|
| `absval`   | Replace the value          |
| `abschg`   | Add to the value           |
| `relchg`   | Multiply by (1 + value)    |
| `constval` | A fixed value, not sampled |

Use `relchg` for crop parameters when several crops share one label
pattern. Use `absval` when the literature gives absolute ranges.

### Random and Latin-hypercube sampling

`create_sample_matrices()` turns the bounds into a parameter sample. A
Latin hypercube spreads a small number of runs evenly over the parameter
space. It is a good first step to see which ranges give plausible
results:

``` r

apex <- apexr_editor$new(project_path = "input/TxtInOut")
apex$setup_apex_folder(run_path = "output/cal_lhs", overwrite = TRUE)
apex$update_APEXRUN(ASTN = "SITE1", ISIT = "1", ISUB = "1")
apex$update_APEXCONT(NBYR = 28, IYR = 1996, IET = 4, NGN = 2345)
apex$update_PRNT(output_ext = c("ACY", "ACN"), save_output = TRUE, over_write_PRNT = TRUE)

apex$create_sample_matrices(params, gsa_method = list(method = "LHS", arguments = list(samplesize = 500)))
X <- apex$globalInputs$sample_matrices$sampling_object$X     # 500 rows, one per run
```

### Sobol (sensobol) sampling

If you also want sensitivity indices from the same runs, draw a Sobol
matrix with `method = "SENSOBOL"` (see [Parameter sensitivity
analysis](https://edbertolima.github.io/apexr/articles/par_sensitivity.md)).
It needs `samplesize × (2 + number of parameters)` runs for the matrices
A, B and AB:

``` r

apex$create_sample_matrices(params, gsa_method = list(
  method = "SENSOBOL",
  arguments = list(matrices = c("A", "B", "AB"), samplesize = 128, order = "first", type = "QRN")))
nrow(apex$globalInputs$sample_matrices$sampling_object$X)    # 128 * (2 + 6) = 1024
```

## A calibration example

### Runs for several plots

Field trials have several plots (blocks), and each plot has its own
measured soil profile. That profile is not uncertain: it is a fixed
value for each plot. Combine the per-plot values with the parameter
sample and load the full table with
[`set_samples()`](https://edbertolima.github.io/apexr/reference/set_samples.md).
Run `k` uses row `k`.

``` r

soil <- tibble(block = c("A", "B", "C"),
               "SOC1::WOC | SOILCOM | change = absval | LAYER == 'LAYER_1'" = c(1.32, 1.41, 1.28),
               "BD1::BD | SOILCOM | change = absval | LAYER == 'LAYER_1'"   = c(1.38, 1.35, 1.40))

design <- expand_grid(block = soil$block, sample_id = seq_len(nrow(X))) |> mutate(run_idx = row_number())
PARMS  <- expand_grid(soil |> select(-block), X) |> format_apex_parameter()
set_samples(apex, PARMS, blocks = design)

apex$RunAPEX(copy_inputs = TRUE, save_outputs = TRUE, output_ext = c("ACY", "ACN"),
             ncores = parallelly::availableCores(omit = 1))
```

`copy_inputs = TRUE` keeps the modified input files of every run, so any
run can be repeated outside R.

### First checks

Check that every run produced output. Runs can time out, for example
when the computer sleeps. Re-run only the missing ones (rebuild the same
rows of `PARMS` and `design`).

``` r

acy_files <- fs::dir_ls("output/cal_lhs/outputs/ACY", glob = "*.ACY")
setdiff(design$run_idx, run_index(acy_files))                 # run indices without output
```

Also check the `.OUT` files of a few runs for `NaN`, and look at the
warnings APEX prints. For example, “S-CURVE LIMIT NOT CONVERGE” means
crop S-curve points in CROPCOM that are not strictly decreasing.

### Collecting yields and SOC

``` r

sim_yld <- map_dfr(acy_files, \(f) read_acy(f) |> mutate(run_idx = run_index(f))) |>
  left_join(design, by = "run_idx") |>
  select(block, sample_id, YR, CPNM, YLDG)

acn_files <- fs::dir_ls("output/cal_lhs/outputs/ACN", glob = "*.ACN")
sim_soc <- map_dfr(acn_files, \(f) {
  a <- read_acn(f, years = 2023, variables = c("WOC(kg/ha)", "BD 33KPA(t/m3)"))
  soc_by_depth(a, c(0, 0.3)) |> mutate(run_idx = run_index(f))
}) |> left_join(design, by = "run_idx")
```

`read_acn(years =, variables =)` reads only what you need. This matters
with tens of thousands of files.
[`soc_by_depth()`](https://edbertolima.github.io/apexr/reference/soc_by_depth.md)
returns mass-weighted SOC (%) and stocks (t C/ha) for any depth
intervals. Layers that cross an interval boundary are split by depth.

### Scoring

Join the observations and compute one score per parameter set.
Normalised RMSE per crop, averaged over crops, keeps crops with high
yields from dominating:

``` r

obs <- read.csv("observed_yields.csv")          # block, YR, CPNM, obs_yield (t/ha dry matter)

scores <- sim_yld |> inner_join(obs, by = c("block", "YR", "CPNM")) |>
  group_by(sample_id, CPNM) |>
  summarise(nRMSE = sqrt(mean((YLDG - obs_yield)^2)) / mean(obs_yield), n_years = n_distinct(YR),
            .groups = "drop") |>
  group_by(sample_id) |> summarise(nRMSE_yield = weighted.mean(nRMSE, n_years))
```

Also report a **benchmark efficiency**: does the model beat a simple
benchmark, such as the crop’s mean yield? Use
[`benchmark_efficiency()`](https://edbertolima.github.io/apexr/reference/benchmark_efficiency.md).
It equals NSE when the benchmark is the observed mean. Report the lowest
value over several benchmarks (Coderre et al., 2026).

``` r

best <- scores |> slice_min(nRMSE_yield, n = 1)
d <- sim_yld |> filter(sample_id == best$sample_id) |> inner_join(obs, by = c("block", "YR", "CPNM")) |>
  group_by(CPNM) |> mutate(bench_crop_mean = mean(obs_yield))
benchmark_efficiency(d$obs_yield, d$YLDG, d$bench_crop_mean)
```

### Dotty plots

Plot the score against each parameter value. Clear patterns show which
parameters the data constrain and where to narrow the ranges:

``` r

X |> mutate(sample_id = row_number()) |> left_join(scores, by = "sample_id") |>
  pivot_longer(-c(sample_id, nRMSE_yield), names_to = "parameter") |>
  mutate(parameter = sub("::.*", "", parameter)) |>
  ggplot(aes(value, nRMSE_yield)) + geom_point(size = 0.6, alpha = 0.4) +
  facet_wrap(~parameter, scales = "free_x") + labs(y = "Yield nRMSE (lower is better)")
```

### Several objectives and acceptable parameter sets

Yields of different crops and SOC often pull parameters in different
directions. Instead of one weighted score, keep all **non-dominated**
sets (the Pareto front) and report the trade-off:

``` r

obj <- scores |> left_join(soc_scores, by = "sample_id")         # e.g. nRMSE_yield, rmse_SOC
M <- as.matrix(obj[, c("nRMSE_yield", "rmse_SOC")])
pareto <- vapply(seq_len(nrow(M)), \(i)
  !any(colSums(t(M) <= M[i, ]) == ncol(M) & rowSums(M < rep(M[i, ], each = nrow(M))) > 0), logical(1))
front <- obj[pareto, ]
```

Running all front members (an ensemble) gives an uncertainty range for
the quantities you report, for example nitrate leaching or SOC change.

### Updating ranges and validating

1.  Narrow the ranges where the dotty plots show a clear optimum, then
    sample again.
2.  Keep some data out of calibration: other years, other plots, or
    other variables (soil water, Nmin, independent SOC measurements).
    Check the selected sets against them.
3.  Re-run the selected sets with the **official** APEX executable, and
    record its version and checksum
    ([`tools::md5sum()`](https://rdrr.io/r/tools/md5sum.html)).

## References

Coderre, Knoben, Thébault, Vásquez, Clark and Pietroniro (2026).
Technical Note: Using benchmark ensembles to reduce the impact of
streamflow variability on model performance metrics. *Water Resources
Research*, <doi:10.1029/2026WR043517>.

Steglich, E.M., Osorio, J., Doro, L., Jeong, J., et al. (2023).
*Agricultural Policy/Environmental eXtender Model, User’s Manual,
Version 1501*. Texas A&M AgriLife, Blackland Research and Extension
Center, Temple, TX.
