# Changelog

## apexr 0.1.1 (development)

- The gfortran patch is no longer distributed (it quotes APEX source
  lines); `build_apex.sh` takes a patch path as optional third argument
  or `APEX_PATCH`.
- Documentation website (pkgdown) with a Get started article, a
  Modelling guide (how APEX simulates crops, water and carbon; checking
  and calibrating an APEX project; benchmark efficiencies) and articles
  on sampling and calibration, sensitivity analysis, executables, daily
  outputs and climate runs. Built and published to GitHub Pages by
  `.github/workflows/pkgdown.yaml`.
- New
  [`read_dhs()`](https://edbertolima.github.io/apexr/reference/read_dhs.md):
  reads the daily soil hydrology file (`.DHS`) per day and sublayer
  (depth, water mm and m3/m3, soil temperature), optionally only for
  given dates.
- `RunAPEX()` gains `post_run`: an optional function called in the
  worker after each successful run with `run_dir`, `save_file`,
  `run_idx`, `save_path` (e.g. to extract a few dates from a large daily
  file instead of copying it). It must be self-contained (workers are
  separate R processes).
- `RunAPEX()` gains `timeout` (seconds per run, default 90 as before),
  e.g. for slower engines.
- [`read_acn()`](https://edbertolima.github.io/apexr/reference/read_acn.md)
  vectorised, with `years` / `variables` filters (~200x faster for
  calibration use).
- New
  [`read_acn()`](https://edbertolima.github.io/apexr/reference/read_acn.md)
  (annual soil C/N layer file) and
  [`soc_by_depth()`](https://edbertolima.github.io/apexr/reference/soc_by_depth.md)
  (mass-weighted SOC % and stock for depth intervals, fractional layer
  overlap).
- New
  [`benchmark_efficiency()`](https://edbertolima.github.io/apexr/reference/benchmark_efficiency.md):
  skill score against any benchmark (NSE = mean benchmark), for
  benchmark-ensemble evaluation after Coderre et al. (2026, WRR).
- Fix
  [`write_apex_files()`](https://edbertolima.github.io/apexr/reference/write_apex_files.md):
  the target was overwritten through an “r+” connection without
  truncation, leaving trailing bytes of the old file (an extra junk line
  for CRLF inputs).
- Fix
  [`write_apex_files()`](https://edbertolima.github.io/apexr/reference/write_apex_files.md):
  values were formatted with the definition’s sprintf format even when
  it was narrower than the fixed-width field (e.g. “%8.3f” in 10-column
  SUB fields), so old trailing digits survived (0.0022 -\> 0.064 became
  0.06422) and precision was lost. New internal `fit_field()` fills the
  field exactly. Hollabrunn baseline unchanged.

## apexr 0.1.0

First packaged version, built from the 2024 SoilX scripts
(`APEX/Final_data/src`, 30 Oct 2024). Model behaviour is unchanged: a
full Hollabrunn baseline (2 treatments x 3 soil blocks, 1996-2023) gives
identical yields before and after packaging.

### Packaging

- All [`source()`](https://rdrr.io/r/base/source.html) calls and
  hard-coded `F:/` / `D:/` paths removed; code lives in the package
  namespace. Parallel workers load the package.
- The 17 `file_str_*.R` definitions (each defining `str_apexfile()`)
  became a registry;
  [`load_structure()`](https://edbertolima.github.io/apexr/reference/load_structure.md)
  replaces `source(definition_file); str_apexfile()`. Custom definition
  files are still accepted.
- `clean_memory()` removed (it deleted objects from the user’s global
  environment).
- GitHub dependency `pasta` replaced by local `%&%`, `%&&%`, `%.%`;
  unused `RODBC`/`conflicted` dropped; `terra::na.omit()` -\>
  [`stats::na.omit()`](https://rdrr.io/r/stats/na.fail.html).
- [`apex_command()`](https://edbertolima.github.io/apexr/reference/apex_command.md):
  executable from `options(apexr.exe)`, `APEX_EXE`, `PATH` or the
  Windows `.exe`; a run is successful when the process exits with 0
  (was: the last console line equals `"\r"`, which only the Windows exe
  prints).
- New helpers
  [`set_samples()`](https://edbertolima.github.io/apexr/reference/set_samples.md),
  [`read_acy()`](https://edbertolima.github.io/apexr/reference/read_acy.md),
  [`run_index()`](https://edbertolima.github.io/apexr/reference/run_index.md).
- `inst/fortran/`: gfortran patch and build script for native APEX
  builds.

### Bug fixes (relative to the original scripts)

- `update_APEXRUN()`, `update_SUBAREA()`, `update_APEXCONT()`,
  `update_PARM()` and `set_cc_projections()` used a global `run_path`
  instead of `self$run_path`.
- `read_chunks_files()` / `read_layers()` relied on whichever structure
  file had been sourced last; they now receive the definition
  explicitly.
- `create_sample_matrix()`: MORRIS, LHS, SRC, SRRC and the `sensitivity`
  Sobol variants read the globals `sampleSize` / `saParms`; they now use
  `gsa_method$arguments`. SENSOBOL ignored `arguments$matrices`.
- Rule-based OPC rewriting passed a global `project_path`; now the run
  folder.
- Old scripts never set `apexcontParms`, so APEXCONT parameters in a
  sample were silently ignored;
  [`set_samples()`](https://edbertolima.github.io/apexr/reference/set_samples.md)
  fills every group.
- `schedule_init()` was missing; it now raises an informative error.
