# APEX executables, daily outputs and climate runs

## Which APEX executable?

apexr does not contain or change APEX. Every result comes from the
executable you point it to.

| Executable | Use it for |
|----|----|
| Official Windows `.exe` from TAMU (<https://epicapex.tamu.edu/software/>) | Reference results; everything you publish |
| Official Linux executable (TAMU) | The same, on Linux |
| Native gfortran build on macOS/Linux (`inst/fortran/build_apex.sh`, needs the source from TAMU) | Fast development and calibration runs. Compare it with the official executable on your project first |
| A wrapper script | For example, running the Windows `.exe` in a virtual machine from a Mac |

``` r

options(apexr.exe = "C:/APEX/APEX1501.exe")    # or Sys.setenv(APEX_EXE = ...), or "apex1501" on the PATH,
apexr::apex_command()                           # or (Windows) the .exe in the TxtInOut folder
```

apexr runs the program in each run folder, without arguments, and
expects the outputs to appear there. A wrapper therefore only has to: 1.
make the run folder visible to the engine; 2. start it; 3. copy the
outputs back.

Raise `timeout =` in `RunAPEX()` (seconds per run, default 90) if the
wrapper is slow.

### Record the version

The version printed in APEX outputs is not always updated by the
developers. Store a checksum of the executable with your results:

``` r

tools::md5sum(apexr::apex_command())
```

### Model problems

If APEX behaves differently from its documentation, work within the
official model. Use inputs and calibration where they can help, and
report the problem to the APEX team: <epicapex@brc.tamus.edu>, or the
forum <https://groups.google.com/g/agriliferesearchmodeling>. Patched
executables are fine for diagnosis, but not for results.

## Daily outputs

Daily files such as `.DHS` (soil water and temperature per sublayer) or
`.SAD` are several MB per run. With thousands of runs, do not copy them.
Extract what you need right after each run with a `post_run` hook. It
runs in the worker process, before the run folder is reused.

``` r

make_hook <- function(dates, depths) {
  force(dates); force(depths)
  function(run_dir, save_file, run_idx, save_path) {
    d <- apexr::read_dhs(file.path(run_dir, paste0(save_file, ".DHS")), dates = dates)
    # water content of the sublayer containing each depth
    out <- do.call(rbind, lapply(depths, function(z) {
      s <- d[z > d$z_top & z <= d$z_bottom, c("date", "theta", "tsoil")]
      transform(s, depth = z)
    }))
    out$run_idx <- run_idx
    dir.create(file.path(save_path, "outputs", "SW"), showWarnings = FALSE, recursive = TRUE)
    utils::write.csv(out, file.path(save_path, "outputs", "SW", paste0(save_file, "_", run_idx, ".csv")),
                     row.names = FALSE)
  }
}

apex$update_PRNT(output_ext = c("ACY", "DHS"), save_output = TRUE, over_write_PRNT = TRUE)
apex$RunAPEX(save_outputs = TRUE, output_ext = c("ACY", "DHS"), print_daily = FALSE,   # printed, not copied
             post_run = make_hook(as.Date(c("2019-06-01", "2019-07-01")), depths = c(0.10, 0.30)))
```

Rules for hooks: - Write them self-contained. Workers are separate R
processes, so use `pkg::fun()` and pass data in through a function
factory as above. - The hook gets `run_dir` (the run folder),
`save_file` (the run name, `ASTN`), `run_idx` (the sample row) and
`save_path` (the project’s run path). - apexr does not catch errors in
the hook. An error stops the batch, so wrap risky code in
[`tryCatch()`](https://rdrr.io/r/base/conditions.html). Afterwards,
check that every run produced its file.

For a single run, read the whole daily file:

``` r

dhs <- read_dhs("output/baseline/outputs/DHS/SITE1_1.DHS")
head(dhs)   # date, layer, z_top, z_bottom, sw_mm, theta, tsoil
```

## Long simulations

- **Operation schedule shorter than the simulation.** If `NBYR` covers
  more years than the `.OPC` file, APEX repeats the schedule from
  year 1. Add a harmless operation (e.g. a zero-rate mulch) in the last
  year.
- **Weather file shorter than the simulation.** APEX generates weather
  from the `.WP1` statistics (“GENERATED WEATHER STARTS” in `.OUT`).

## Climate projections

Projected weather replaces the observed `.DLY` per run. Each file in the
archive is tab-separated `YEAR JDAY TMIN TMAX PRCP SRAD`:

``` r

apex$set_cc_projections(ccfile = "projections.zip")
apex$RunAPEX(cc_projections = apex$cc_projections, save_outputs = TRUE, output_ext = "ACY")
```

Years outside 1981–2090 are dropped.

Climate-model uncertainty is often the largest in such runs. In a study
of three long-term tillage trials (Denmark, Switzerland, Austria) with
four agro-hydrological models and climate projections for 2020–2090
(SSP2-4.5 and SSP5-8.5), the differences between climate models
outweighed the effect of no-till on winter-wheat yields (Meurer et al.,
2026). Run every climate model and realisation, and report the spread
between them before comparing treatments. Rule-based rewriting of
operation schedules for future climates (`update_OPC = TRUE`) is
experimental and does not yet handle initial-crop operations.

## Reference

Meurer, K.H.E., Turek, M.E., Pullens, J.W.M., Moura Lima, E., Schreel,
J.D.M., Holzkämper, A. and Mehdi-Schulz, B. (2026). Site-specific
climate impacts outweigh no-till benefits for modelled winter wheat
yields across a European gradient. *European Journal of Soil Science*
77(3): e70363. <doi:10.1111/ejss.70363>.
