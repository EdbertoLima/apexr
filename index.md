# apexr

Set up, run and calibrate the **APEX1501** agro-ecosystem model
(Agricultural Policy/Environmental eXtender) from R.

- Read and edit the fixed-width APEX input files (`APEXRUN`, `APEXCONT`,
  `PARM1501`, `SOILCOM`, `CROPCOM`, subarea, operation schedules, `.DLY`
  weather).
- Change parameters with a compact column syntax and build Sobol
  (sensobol / sensitivity), Morris, LHS or Monte-Carlo samples.
- Run APEX in parallel, one simulation per sample row; outputs are kept
  per run and collected in SQLite.
- Climate-change runs: swap in projected daily weather (e.g. CMIP6) per
  run.
- Works with the official Windows executable **or a native macOS/Linux
  build** (build script included).

Developed in the EJP SOIL **SoilX** project for long-term tillage
experiments.

## Installation

``` r

# install.packages("remotes")
remotes::install_github("EdbertoLima/apexr", build_vignettes = TRUE)   # private repo: needs GITHUB_PAT
# or remotes::install_local("path/to/apexr")
```

### APEX executable

`apexr` does not ship APEX. Get the official APEX1501 release from
<https://epicapex.tamu.edu> and either

- **Windows**: keep `APEX1501release.exe` in your `TxtInOut` folder, or

- **macOS / Linux**: build it natively from the official source zip:

  ``` sh
  # needs gfortran (macOS: brew install gcc)
  sh "$(Rscript -e 'cat(system.file("fortran", "build_apex.sh", package = "apexr"))')" \
     apex1501-20231127-with_sourcecode.zip ~/bin  [apex1501_gfortran.patch]
  ```

then tell apexr where it is (any one of):

``` r

options(apexr.exe = "~/bin/apex1501")   # or Sys.setenv(APEX_EXE = ...), or put apex1501 on PATH
```

gfortran rejects a few constructs that Intel Fortran accepts. A small
patch fixes them without changing model equations. Because it quotes
lines of the APEX source, it is not part of this repository: ask the
author, or fix the compiler errors yourself. With the patch, the native
build reproduced the Windows executable’s outputs to the last printed
digit (tested on two sites; at most 0.01 t/ha on yields).

> apexr does not change the model. Explore and calibrate with any
> executable, but produce final results with an official APEX executable
> from TAMU, and report model problems to the APEX team.

## Package workflow

![apexr workflow: TxtInOut inputs, apexr_editor, parameter sampling,
parallel RunAPEX with the APEX executable, analysis of the
outputs](reference/figures/workflow.svg)

1.  **Project.** `apexr_editor$new()` reads a pristine APEX project
    (`TxtInOut`) and `setup_apex_folder()` copies it to a run folder;
    your originals are never edited.
2.  **Settings.** `update_APEXRUN()`, `update_APEXCONT()`,
    `update_PRNT()` and `update_PARM()` set the site, period, weather
    options, printed outputs and fixed parameters.
3.  **Parameters.** Columns such as
    `"WA_WWHT::WA | CROPCOM | change = relchg | CROP == 'WWHT'"`
    describe what to change; `create_sample_matrices()` builds Sobol,
    Morris, LHS or other samples, and
    [`set_samples()`](https://edbertolima.github.io/apexr/reference/set_samples.md)
    loads your own table (e.g. measured soil profiles per plot x
    parameter sets).
4.  **Runs.** `RunAPEX()` runs one APEX simulation per parameter row in
    parallel, with the official executable or a native build
    ([`apex_command()`](https://edbertolima.github.io/apexr/reference/apex_command.md)),
    and keeps outputs per run.
5.  **Analysis.**
    [`read_acy()`](https://edbertolima.github.io/apexr/reference/read_acy.md),
    [`read_acn()`](https://edbertolima.github.io/apexr/reference/read_acn.md) +
    [`soc_by_depth()`](https://edbertolima.github.io/apexr/reference/soc_by_depth.md)
    and
    [`read_dhs()`](https://edbertolima.github.io/apexr/reference/read_dhs.md)
    read the outputs;
    [`run_index()`](https://edbertolima.github.io/apexr/reference/run_index.md)
    joins them to the parameter rows;
    [`benchmark_efficiency()`](https://edbertolima.github.io/apexr/reference/benchmark_efficiency.md)
    scores them.

## Getting started

- [Get started](https://edbertolima.github.io/apexr/articles/apexr.md)
  ([`vignette("apexr")`](https://edbertolima.github.io/apexr/articles/apexr.md)):
  set-up, a single run, reading outputs, parameter syntax, many runs,
  scoring, pitfalls.
- [How APEX simulates crops, water and
  carbon](https://edbertolima.github.io/apexr/articles/apex_processes.md):
  the processes behind the parameters you calibrate, with the equations
  of the theoretical documentation.
- [Checking and calibrating an APEX
  project](https://edbertolima.github.io/apexr/articles/check_and_calibrate.md):
  a step-by-step guide with checklists, from input checks to final runs
  with the official executable.
- [Evaluating APEX with benchmark
  efficiencies](https://edbertolima.github.io/apexr/articles/benchmark_evaluation.md):
  judging model skill against simple benchmarks instead of the mean
  (Coderre et al., 2026).
- [Parameter sampling and model
  calibration](https://edbertolima.github.io/apexr/articles/par_sampl_calib.md):
  ranges, LHS and Sobol samples, several plots, scoring, acceptable
  parameter sets, validation.
- [Parameter sensitivity
  analysis](https://edbertolima.github.io/apexr/articles/par_sensitivity.md):
  Morris screening and Sobol indices with sensobol / sensitivity.
- [APEX executables, daily outputs and climate
  runs](https://edbertolima.github.io/apexr/articles/executables_daily_climate.md):
  which executable to use, `post_run` hooks for large daily files,
  climate projections.
- [Function
  reference](https://edbertolima.github.io/apexr/reference/index.md).

## Publications

Agro-hydrological modelling studies from the EJP SOIL **SoilX** project,
for which apexr was developed:

- Meurer, K.H.E., Turek, M.E., Pullens, J.W.M., Moura Lima, E., Schreel,
  J.D.M., Holzkämper, A. and Mehdi-Schulz, B. (2026). Site-specific
  climate impacts outweigh no-till benefits for modelled winter wheat
  yields across a European gradient. *European Journal of Soil Science*
  77(3): e70363. <https://doi.org/10.1111/ejss.70363>
- Turek, M.E., Pullens, J.W.M., Meurer, K.H.E., Moura Lima, E.,
  Mehdi-Schulz, B. and Holzkämper, A. (2025). Pedotransfer functions
  versus model structure: what drives variance in agro-hydrological
  model results? *European Journal of Soil Science* 76(2): e70088.
  <https://doi.org/10.1111/ejss.70088>

## Quick start

``` r

library(apexr)

apex <- apexr_editor$new(project_path = "TxtInOut")       # reads APEXRUN.DAT's site/subarea
apex$setup_apex_folder(run_path = "runs/wheat", overwrite = TRUE)
apex$update_APEXRUN(ASTN = "WHEAT", ISIT = "4816", ISUB = "48161")
apex$update_APEXCONT(NBYR = 28, IYR = 1996, IET = 4, NGN = 2345)
apex$update_PRNT(output_ext = c("ACY", "OUT"), save_output = TRUE)

# parameters: two rows (min, max) per column
params <- tibble::tibble(
  "P26::P26 | PARM1501 | change = abschg"                    = c(0.35, 0.45),
  "WA_WWHT::WA | CROPCOM | change = relchg | CROP == 'WWHT'" = c(0.40, 0.50),
  "HI_WWHT::HI | CROPCOM | change = relchg | CROP == 'WWHT'" = c(0.10, 0.20)
)
apex$create_sample_matrices(params, gsa_method = list(
  method = "SENSOBOL",
  arguments = list(matrices = c("A", "B", "AB"), samplesize = 64, order = 1, type = "QRN")))

apex$RunAPEX(save_outputs = TRUE, output_ext = c("ACY", "OUT"))

acy  <- fs::dir_ls("runs/wheat/outputs/ACY")
yld  <- purrr::map_dfr(acy, \(f) transform(read_acy(f), run = run_index(f)))
```

### Parameter syntax

`"<label>::<PARAM> | <FILE> | change = <type> [| <filter>]"`

| part | values |
|----|----|
| `FILE` | `PARM1501`, `APEXCONT`, `SOILCOM`, `CROPCOM` |
| `type` | `absval` (set), `abschg` (add), `relchg` (× (1 + value)), `constval` |
| filter | `CROP == 'WWHT'`, `CROP == 'CORN','CSIL'`, `LAYER == 'LAYER_1'` |

To combine a sample with your own fixed values per run (e.g. measured
soil profiles of several plots), build the full table, pass it through
[`format_apex_parameter()`](https://edbertolima.github.io/apexr/reference/format_apex_parameter.md)
and load it with `set_samples(apex, PARMS, blocks = ...)`.

## Package layout

| file | content |
|----|----|
| `R/editor.R` | `apexr_editor` R6 class |
| `R/run.R` | run engine (parallel runs, climate projections, output collection) |
| `R/read_files.R`, `R/write_files.R`, `R/read_helpers.R` | fixed-width file I/O |
| `R/structures.R`, `R/load_structure.R` | APEX1501 file format definitions |
| `R/parameters.R`, `R/sampling.R`, `R/helpers.R` | parameter handling and sampling |
| `R/opsc_rules.R` | rule-based operation scheduling (experimental) |
| `R/legacy_*.R`, `R/apex_tables.R` | older readers and parameter tables |
| `inst/fortran/` | build script for a native gfortran build |

## Known limitations

- Rule-based rewriting of operation schedules
  (`set_cc_projections(update_OPC = TRUE)`) stops on initial-crop
  operations: `schedule_init()` was never implemented.
- Climate-projection files are expected as tab-separated
  `YEAR JDAY TMIN TMAX PRCP SRAD`; years outside 1981-2090 are dropped.
- Function and argument names follow the original code base (mixed
  styles).

## License

MPL-2.0. APEX itself is developed by Texas A&M AgriLife Research and
USDA-ARS and is not part of this package.
