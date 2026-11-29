# apexr 0.1.1 (development)

* New `check_plausibility()` and `plausibility_rules()`: screens a finished run for an implausible water
  partition, nitrogen cycle, nitrogen losses and crop stress, with the rule set of SWAT Check (White et al.,
  2014) adapted to field-scale APEX runs (`.OUT` N balance, `.SAD` daily water terms, `.ACY` stress days).
* New readers and plots: `read_balance()` + `plot_balance()` (water, N, C, P balances of `.OUT`), `read_sad()` +
  `plot_stress()` (daily crop stress), `plot_yields()`, `pareto_front()`, `compromise_set()`, `plot_pareto()`,
  `plot_dotty()`, `apexr_theme()`; heat units with `compute_phu()` and `check_phu()`. ggplot2 is now imported.
* `read_DLY()` now names humidity and wind `RHUM` and `WIND` (were `RH`, `WSPD`), as `write_DLY()` expects.
* New input helpers: `soil_matrix()` / `soil_profile()` (per-plot soil values as SOILCOM changes) and
  `format_opc_line()` (one fixed-width `.OPC` operation line).
* `set_cc_projections(co2 = )`: scenario CO2 (annual, one column per scenario matched to the projection file
  name) written to the daily weather file for `ICO2 = 2`.
* `update_APEXCONT()` accepts any other APEXCONT variable by name (e.g. `ICO2 = 2`).
* Fix: `set_cc_projections()` failed without a management rule file.
* Fix: `RunAPEX()` failed for a single run without a parameter sample (`ncol(NULL)` in `if()`).
* The gfortran patch is no longer distributed (it quotes APEX source lines); `build_apex.sh` takes a patch
  path as optional third argument or `APEX_PATCH`.
* Documentation website (pkgdown) with a Get started article, a Modelling guide (how APEX simulates crops,
  water and carbon; checking and calibrating an APEX project; benchmark efficiencies) and articles on
  sampling and calibration, sensitivity analysis, executables, daily outputs and climate runs. Built and
  published to GitHub Pages by `.github/workflows/pkgdown.yaml`.
* New `read_dhs()`: reads the daily soil hydrology file (`.DHS`) per day and sublayer (depth, water mm and m3/m3,
  soil temperature), optionally only for given dates.
* `RunAPEX()` gains `post_run`: an optional function called in the worker after each successful run with
  `run_dir`, `save_file`, `run_idx`, `save_path` (e.g. to extract a few dates from a large daily file instead of
  copying it). It must be self-contained (workers are separate R processes).
* `RunAPEX()` gains `timeout` (seconds per run, default 90 as before), e.g. for slower engines.
* `read_acn()` vectorised, with `years` / `variables` filters (~200x faster for calibration use).
* New `read_acn()` (annual soil C/N layer file) and `soc_by_depth()` (mass-weighted SOC % and
  stock for depth intervals, fractional layer overlap).
* New `benchmark_efficiency()`: skill score against any benchmark (NSE = mean benchmark),
  for benchmark-ensemble evaluation after Coderre et al. (2026, WRR).
* Fix `write_apex_files()`: the target was overwritten through an "r+" connection without
  truncation, leaving trailing bytes of the old file (an extra junk line for CRLF inputs).
* Fix `write_apex_files()`: values were formatted with the definition's sprintf format even
  when it was narrower than the fixed-width field (e.g. "%8.3f" in 10-column SUB fields), so
  old trailing digits survived (0.0022 -> 0.064 became 0.06422) and precision was lost.
  New internal `fit_field()` fills the field exactly. Hollabrunn baseline unchanged.

# apexr 0.1.0

First packaged version, built from the 2024 SoilX scripts
(`APEX/Final_data/src`, 30 Oct 2024). Model behaviour is unchanged: a full
Hollabrunn baseline (2 treatments x 3 soil blocks, 1996-2023) gives identical
yields before and after packaging.

## Packaging

* All `source()` calls and hard-coded `F:/` / `D:/` paths removed; code lives
  in the package namespace. Parallel workers load the package.
* The 17 `file_str_*.R` definitions (each defining `str_apexfile()`) became a
  registry; `load_structure()` replaces `source(definition_file); str_apexfile()`.
  Custom definition files are still accepted.
* `clean_memory()` removed (it deleted objects from the user's global environment).
* GitHub dependency `pasta` replaced by local `%&%`, `%&&%`, `%.%`;
  unused `RODBC`/`conflicted` dropped; `terra::na.omit()` -> `stats::na.omit()`.
* `apex_command()`: executable from `options(apexr.exe)`, `APEX_EXE`, `PATH`
  or the Windows `.exe`; a run is successful when the process exits with 0
  (was: the last console line equals `"\r"`, which only the Windows exe prints).
* New helpers `set_samples()`, `read_acy()`, `run_index()`.
* `inst/fortran/`: gfortran patch and build script for native APEX builds.

## Bug fixes (relative to the original scripts)

* `update_APEXRUN()`, `update_SUBAREA()`, `update_APEXCONT()`, `update_PARM()`
  and `set_cc_projections()` used a global `run_path` instead of `self$run_path`.
* `read_chunks_files()` / `read_layers()` relied on whichever structure file had
  been sourced last; they now receive the definition explicitly.
* `create_sample_matrix()`: MORRIS, LHS, SRC, SRRC and the `sensitivity` Sobol
  variants read the globals `sampleSize` / `saParms`; they now use
  `gsa_method$arguments`. SENSOBOL ignored `arguments$matrices`.
* Rule-based OPC rewriting passed a global `project_path`; now the run folder.
* Old scripts never set `apexcontParms`, so APEXCONT parameters in a sample were
  silently ignored; `set_samples()` fills every group.
* `schedule_init()` was missing; it now raises an informative error.
