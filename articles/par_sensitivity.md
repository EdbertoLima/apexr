# Parameter sensitivity analysis

## Aim of this article

Sensitivity analysis shows which parameters drive an APEX output. It
helps to choose the parameters for calibration, and to explain why an
output is uncertain. This article covers: - Morris screening (cheap;
ranks many parameters); - Sobol indices with **sensobol**
(variance-based; first-order and total effects).

apexr builds the samples and runs APEX. The indices themselves come from
the [sensitivity](https://CRAN.R-project.org/package=sensitivity) and
[sensobol](https://CRAN.R-project.org/package=sensobol) packages. The
code chunks are not run when the site is built.

## R packages

``` r

library(apexr)
library(dplyr)
library(purrr)
library(sensitivity)   # Morris
library(sensobol)      # Sobol indices
```

## A common setup

The example output is the mean winter-wheat yield of each run. Any
number you can compute per run works the same way: SOC change, nitrate
leaching, mean soil water.

``` r

params <- tibble(
  "P26::P26 | PARM1501 | change = absval"                    = c(0.10, 0.60),
  "P52::P52 | PARM1501 | change = absval"                    = c(5, 15),
  "P42::P42 | PARM1501 | change = absval"                    = c(0.5, 2.0),
  "WA_WWHT::WA | CROPCOM | change = relchg | CROP == 'WWHT'" = c(-0.2, 0.3),
  "HI_WWHT::HI | CROPCOM | change = relchg | CROP == 'WWHT'" = c(-0.1, 0.2),
  "DLAI_WWHT::DLAI | CROPCOM | change = abschg | CROP == 'WWHT'" = c(-0.1, 0.1)
)

new_project <- function(run_path) {
  apex <- apexr_editor$new(project_path = "input/TxtInOut")
  apex$setup_apex_folder(run_path = run_path, overwrite = TRUE)
  apex$update_APEXRUN(ASTN = "SITE1", ISIT = "1", ISUB = "1")
  apex$update_APEXCONT(NBYR = 28, IYR = 1996, IET = 4, NGN = 2345)
  apex$update_PRNT(output_ext = "ACY", save_output = TRUE, over_write_PRNT = TRUE)
  apex
}

# one number per run, in the order of the sample rows
mean_wheat_yield <- function(run_path, n_runs) {
  f <- fs::dir_ls(file.path(run_path, "outputs", "ACY"), glob = "*.ACY")
  y <- map_dbl(f, \(x) { a <- read_acy(x); mean(a$YLDG[a$CPNM == "WWHT" & a$YR >= 2006]) })
  out <- rep(NA_real_, n_runs); out[run_index(f)] <- y
  out
}
```

[`run_index()`](https://edbertolima.github.io/apexr/reference/run_index.md)
returns the run number from the output file name. That number is the row
of the sample, so the result vector stays in sample order even if some
runs failed.

## Parameter screening with the Morris method

Morris moves one parameter at a time along `r` random trajectories. It
needs *r* × (*k* + 1) runs for *k* parameters.

``` r

apex <- new_project("output/sa_morris")
apex$create_sample_matrices(params, gsa_method = list(method = "MORRIS", arguments = list(r = 20, levels = 8)))
mo <- apex$globalInputs$sample_matrices$sampling_object      # a sensitivity::morris object
apex$RunAPEX(save_outputs = TRUE, output_ext = "ACY")

y <- mean_wheat_yield("output/sa_morris", nrow(mo$X))
tell(mo, y)
print(mo)        # mu* (importance) and sigma (non-linearity / interactions) per parameter
plot(mo)
```

Parameters with a small `mu*` can usually be fixed at their default
before calibration.

## Sobol indices with sensobol

Sobol indices split the output variance between the parameters: -
**First-order index (Si):** the share of variance one parameter causes
on its own. - **Total-order index (Ti):** that share plus every
interaction the parameter is involved in.

Using the A, B and AB matrices, the run count is `N × (2 + k)`.

``` r

N <- 256
apex <- new_project("output/sa_sobol")
apex$create_sample_matrices(params, gsa_method = list(
  method = "SENSOBOL",
  arguments = list(matrices = c("A", "B", "AB"), samplesize = N, order = "first", type = "QRN")))
X <- apex$globalInputs$sample_matrices$sampling_object$X
apex$RunAPEX(save_outputs = TRUE, output_ext = "ACY", ncores = parallelly::availableCores(omit = 1))

y <- mean_wheat_yield("output/sa_sobol", nrow(X))
ind <- sobol_indices(Y = y, N = N, params = names(X), matrices = c("A", "B", "AB"),
                     first = "saltelli", total = "jansen", boot = TRUE, R = 500)
ind
plot(ind)                                                    # indices with bootstrap intervals
plot_scatter(data = as.matrix(X), N = N, Y = y, params = names(X))   # dotty plots (matrix A)
```

![Bar chart of first- and total-order Sobol indices for 12
parameters.](figures/sobol_indices.png)

Bar chart of first- and total-order Sobol indices for 12 parameters.

*Figure 1. plot() of a sobol_indices() result (example project,
composite calibration score, 12 of 37 parameters).*

![Six scatter panels of the calibration score against parameter
values.](figures/dotty_plots.png)

Six scatter panels of the calibration score against parameter values.

*Figure 2. plot_scatter(): score against parameter value for the six
most influential parameters. A clear lower envelope means the data
constrain the parameter.*

[`sobol_indices()`](https://rdrr.io/pkg/sensobol/man/sobol_indices.html)
needs complete output. If some runs failed, re-run them first (see
[Parameter sampling and model
calibration](https://edbertolima.github.io/apexr/articles/par_sampl_calib.md));
do not drop them. Check convergence by comparing results for `N` and
`2N`, or by the width of the bootstrap confidence intervals.

### The same runs, several outputs

The sample does not depend on the output. You can compute indices for
yield, SOC change and leaching from one set of runs: build one `y`
vector per output and call
[`sobol_indices()`](https://rdrr.io/pkg/sensobol/man/sobol_indices.html)
for each.

### Sobol indices with the sensitivity package

Other estimators (`SOBOL`, `SOBOL2002`, `SOBOL2007`, `SOBOLEFF`,
`SOBOLJANSEN`, `SOBOLMARTINEZ`, `FAST99`) create a sensitivity object.
Use the same pattern: run, compute `y`, then `tell(object, y)`.

## Practical notes

- Start with Morris on all candidate parameters, then run Sobol on the
  5–15 that matter.
- Use plausible ranges from the APEX manual or the literature. Very wide
  ranges inflate the effect of a parameter and can produce model
  failures (NaN).
- Long runs: keep the computer awake (macOS:
  `caffeinate -i Rscript script.R`), and raise `timeout =` in
  `RunAPEX()` for slow executables.

## References

Morris, M.D. (1991). Factorial sampling plans for preliminary
computational experiments. *Technometrics* 33: 161–174.

Puy, A., Lo Piano, S., Saltelli, A. and Levin, S.A. (2022). sensobol: an
R package to compute variance-based sensitivity indices. *Journal of
Statistical Software* 102(5): 1–37.

Saltelli, A., Annoni, P., Azzini, I., Campolongo, F., Ratto, M. and
Tarantola, S. (2010). Variance based sensitivity analysis of model
output. *Computer Physics Communications* 181: 259–270.
