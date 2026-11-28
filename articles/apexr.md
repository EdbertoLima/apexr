# Getting started with apexr

`apexr` runs the APEX1501 model (Agricultural Policy/Environmental
eXtender, Texas A&M AgriLife Research / USDA-ARS) from R: it edits the
fixed-width input files, runs one simulation per parameter set in
parallel, and reads the outputs. It does **not** contain or change the
model. All model behaviour comes from the APEX executable you point it
to.

This guide follows a typical workflow: 1. set up; 2. a single run; 3.
reading outputs; 4. parameter changes; 5. many runs (sensitivity
analysis or calibration); 6. scoring; 7. large daily outputs; 8.
pitfalls.

## 1. Installation

``` r

# install.packages("remotes")
remotes::install_github("EdbertoLima/apexr")      # private repository: needs a GitHub token (GITHUB_PAT)
# or from a local copy
remotes::install_local("path/to/apexr")
```

## 2. The APEX executable

Download APEX1501 from <https://epicapex.tamu.edu/software/>. Tell apexr
where it is in one of these ways:

``` r

options(apexr.exe = "C:/APEX/APEX1501.exe")   # an explicit path (any OS)
Sys.setenv(APEX_EXE = "/usr/local/bin/apex")  # or an environment variable
# or put an executable called "apex1501" on the PATH,
# or (Windows) keep the .exe in your TxtInOut folder
apexr::apex_command()                          # shows which executable will be used
```

Options:

| Executable | When to use |
|----|----|
| Official Windows `.exe` (TAMU) | Reference results; everything you publish |
| Official Linux executable (TAMU) | Same, on Linux |
| Native gfortran build (`inst/fortran/build_apex.sh`) | Fast development runs on macOS/Linux. Needs the official source (by e-mail from TAMU). Check it against the official executable first |
| Any wrapper script | For example, run the Windows `.exe` in a virtual machine. apexr calls the program in the run folder, without arguments, and expects the outputs there |

> Recommendation: calibrate and explore with whatever is fastest, but
> produce final results with an official executable, and record its
> version and checksum (see section 9).

## 3. Project layout

Keep a pristine copy of your APEX inputs (`TxtInOut`) and let apexr
create run folders from it:

    myproject/
      input/TxtInOut/        # APEXRUN.DAT, APEXCONT.DAT, *.SIT, *.SUB, *.SOL, *.OPC, *.DLY, CROPCOM.DAT, ...
      output/                # run folders created by apexr (never edit TxtInOut through a run)

## 4. A single run

``` r

library(apexr)

apex <- apexr_editor$new(project_path = "input/TxtInOut")
apex$setup_apex_folder(run_path = "output/baseline", overwrite = TRUE)   # copies TxtInOut into the run folder

apex$update_APEXRUN(ASTN = "SITE1", ISIT = "1", ISUB = "1")             # run name, site and subarea IDs
apex$update_APEXCONT(NBYR = 20, IYR = 2000, IET = 4, NGN = 2345)         # years, start year, PET method, weather
apex$update_PRNT(output_ext = c("ACY", "ACN", "ASA", "OUT"), save_output = TRUE, over_write_PRNT = TRUE)
apex$update_PARM(parm.tbl = tibble::tibble(P23 = 0.0026, P34 = 0.52))    # fixed PARM values

apex$RunAPEX(save_outputs = TRUE, output_ext = c("ACY", "ACN", "ASA"))
```

Outputs are copied to
`output/baseline/outputs/<EXT>/<ASTN>_<run>.<EXT>`.

## 5. Reading outputs

``` r

f <- fs::dir_ls("output/baseline/outputs/ACY")
yld <- read_acy(f[1])                                # annual crop yields (YLDG, BIOM, stresses, ...)

acn <- read_acn(fs::dir_ls("output/baseline/outputs/ACN")[1],
                years = c(2010, 2019), variables = c("WOC(kg/ha)", "BD 33KPA(t/m3)"))
soc <- soc_by_depth(acn, c(0, 0.3, 0.6))            # SOC % and t C/ha for 0-30 and 30-60 cm

# daily soil water and temperature per sublayer (.DHS, print code 42; needs print_daily = TRUE
# or a post_run hook, section 8)
dhs <- read_dhs("output/baseline/outputs/DHS/SITE1_1.DHS", dates = as.Date(c("2015-04-05", "2015-10-25")))
```

`run_index(f)` returns the run number from an output file name, to join
outputs to the parameter table.

## 6. Changing parameters

A parameter is described by a column name:

    "<label>::<PARAM> | <FILE> | change = <type> [| <filter>]"

| Part | Values |
|----|----|
| `FILE` | `PARM1501`, `APEXCONT`, `SOILCOM`, `CROPCOM` |
| `type` | `absval` (set the value), `abschg` (add to it), `relchg` (multiply by 1 + value), `constval` |
| `filter` | `CROP == 'WWHT'`, `CROP == 'CORN','CSIL'`, `LAYER == 'LAYER_1'` |

``` r

params <- tibble::tibble(                                   # two rows: minimum and maximum
  "P26::P26 | PARM1501 | change = absval"                    = c(0.1, 0.6),
  "WA_WWHT::WA | CROPCOM | change = relchg | CROP == 'WWHT'" = c(0.3, 0.6),
  "FC1::FC | SOILCOM | change = absval | LAYER == 'LAYER_1'" = c(0.25, 0.32)
)
```

**Fixed values per run.** For example, the measured soil profile of each
plot. Build one row per run (e.g. plots × parameter sets), format it and
load it:

``` r

design <- tidyr::expand_grid(block = c("A", "B", "C"), sample_id = seq_len(nrow(X))) |>
  dplyr::mutate(run_idx = dplyr::row_number())
PARMS <- tidyr::expand_grid(soil_params_per_block, X) |> format_apex_parameter()
set_samples(apex, PARMS, blocks = design)                  # run k uses row k of PARMS
```

## 7. Many runs: sensitivity analysis and calibration

``` r

apex$create_sample_matrices(params, gsa_method = list(
  method = "SENSOBOL",                                      # also MORRIS, LHS, SOBOL, ...
  arguments = list(matrices = c("A", "B", "AB"), samplesize = 128, order = 1, type = "QRN")))
X <- apex$globalInputs$sample_matrices$sampling_object$X   # the parameter sets (one row per run)

apex$RunAPEX(copy_inputs = TRUE,                           # also keep each run's modified input files
             save_outputs = TRUE, output_ext = c("ACY", "ACN"),
             ncores = parallelly::availableCores(omit = 1))
```

The number of runs is `samplesize × (2 + number of parameters)` for
SENSOBOL A/B/AB matrices, times the number of plots. At about 1 s per
run and core, 30,000 runs take 1–3 h on a laptop.

**Practical points:** - Keep the computer awake for long runs (macOS:
`caffeinate -i Rscript ...`). A sleeping computer makes runs time out
(“Process timed out”). Re-run only the missing ones; find them by
checking which `<ASTN>_<k>.ACY` files are missing. - `timeout =`
(seconds per run, default 90) can be raised for slow executables. -
`copy_inputs = TRUE` stores the modified PARM, CROPCOM and SOL files of
every run under `modified_inputs/`, so any run can be reproduced outside
R.

## 8. Scoring and large daily outputs

**Benchmark efficiency** (Coderre et al., 2026, *Water Resources
Research*). Compares the model with a simple benchmark instead of only
with the mean. NSE is the special case where the benchmark is the
observed mean. A value above 0 means the model beats the benchmark.

``` r

benchmark_efficiency(obs, sim, bench = mean(obs))                    # = NSE
benchmark_efficiency(obs, sim, bench = climatology_of_obs)           # e.g. a seasonal benchmark
```

Report the lowest value over several simple benchmarks.

**Daily files in large samples.** Daily outputs (`.DHS`, `.SAD`, …) are
several MB per run. Instead of copying them, extract what you need right
after each run with a `post_run` hook. It runs in the worker processes,
so write it self-contained (use `pkg::fun` and pass data through a
function factory):

``` r

make_hook <- function(dates) {
  force(dates)
  function(run_dir, save_file, run_idx, save_path) {
    d <- apexr::read_dhs(file.path(run_dir, paste0(save_file, ".DHS")), dates = dates)
    dir.create(file.path(save_path, "outputs", "SW"), showWarnings = FALSE)
    utils::write.csv(d, file.path(save_path, "outputs", "SW", paste0(save_file, "_", run_idx, ".csv")),
                     row.names = FALSE)
  }
}
apex$update_PRNT(output_ext = c("ACY", "DHS"), save_output = TRUE, over_write_PRNT = TRUE)
apex$RunAPEX(save_outputs = TRUE, output_ext = c("ACY", "DHS"), print_daily = FALSE,  # DHS printed, not copied
             post_run = make_hook(as.Date(c("2019-06-01", "2019-06-02"))))
```

## 9. Pitfalls checked in practice

- **Crop parameters with equal S-curve points.** For example, BP2 = BP3
  in CROPCOM. APEX prints “S-CURVE LIMIT NOT CONVERGE” and NaN in
  `.OUT`. With some compilers the NaN spreads (e.g. into soil P) and all
  later crops fail silently. Check `.OUT` for `NaN`, and keep BP1 \> BP2
  \> BP3 (same for BN, BK).
- **Operation schedule shorter than the simulation.** If `NBYR` is
  longer than the years in the `.OPC`, APEX repeats the schedule from
  year 1. Add a harmless operation in the last year if you do not want
  that.
- **Weather file shorter than the simulation.** APEX switches to
  generated weather from the `.WP1` statistics (“GENERATED WEATHER
  STARTS” in `.OUT`).
- **Print settings.** `update_PRNT()` switches the requested outputs on,
  but does not switch other files off. Check `PRNT1501.DAT` if runs
  write large files you do not need.
- **Version labels.** The version printed in outputs may not be updated
  by the developers. Record the executable’s checksum
  ([`tools::md5sum()`](https://rdrr.io/r/tools/md5sum.html)) with your
  results.
- **Model limitations and bugs.** Report them to the APEX team
  (<epicapex@brc.tamus.edu>,
  <https://groups.google.com/g/agriliferesearchmodeling>) rather than
  patching the model for results.

## 10. Climate projections

``` r

apex$set_cc_projections(ccfile = "projections.zip")   # tab-separated YEAR JDAY TMIN TMAX PRCP SRAD per file
apex$RunAPEX(cc_projections = apex$cc_projections, save_outputs = TRUE, output_ext = "ACY")
```

## Reference

Coderre, Knoben, Thébault, Vásquez, Clark and Pietroniro (2026).
Technical Note: Using benchmark ensembles to reduce the impact of
streamflow variability on model performance metrics. *Water Resources
Research*, <doi:10.1029/2026WR043517>.
