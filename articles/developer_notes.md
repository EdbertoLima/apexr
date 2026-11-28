# Developer notes

These notes are for people who want to change apexr or understand how it
is built.

## Package layout

| file | content |
|----|----|
| `R/editor.R` | `apexr_editor` R6 class |
| `R/run.R` | run engine (parallel runs, climate projections, output collection) |
| `R/read_files.R`, `R/write_files.R`, `R/read_helpers.R` | fixed-width file I/O |
| `R/structures.R`, `R/load_structure.R` | APEX1501 file format definitions |
| `R/parameters.R`, `R/sampling.R`, `R/helpers.R` | parameter handling and sampling |
| `R/opsc_rules.R` | rule-based operation scheduling (experimental) |
| `R/balance.R`, `R/plots.R`, `R/phu.R` | output balances, plotting functions, heat units |
| `R/legacy_*.R`, `R/apex_tables.R` | older readers and parameter tables |
| `inst/fortran/` | build script for a native gfortran build |

## Known limitations

- Rule-based rewriting of operation schedules
  (`set_cc_projections(update_OPC = TRUE)`) stops on initial-crop
  operations: `schedule_init()` was never implemented.

- Climate-projection files are expected as tab-separated
  `YEAR JDAY TMIN TMAX PRCP SRAD`; years outside 1981-2090 are dropped.

- Function and argument names follow the original code base (mixed
  styles). \## Documentation

- Help pages are generated with roxygen2 from the comments in `R/`
  (`roxygen2::roxygenise(roclets = "rd")`); `NAMESPACE` is maintained by
  hand.

- The website is built with pkgdown from `README.md`, `vignettes/` and
  `_pkgdown.yml`, and published by the GitHub Actions workflow
  `.github/workflows/pkgdown.yaml` on every push to `main`.

- Figures in `vignettes/figures/` are static PNGs produced from APEX
  runs outside the package, because the articles do not run APEX when
  the site is built.

## Tests

``` r

testthat::test_local()          # or devtools::test()
```

Test fixtures are small synthetic files or outputs of the public TAMU
Riesel example; please do not add project data to `tests/`.

## Contributing

Report bugs and ideas at <https://github.com/EdbertoLima/apexr/issues>.
Report problems of the APEX model itself to the APEX developers
(<epicapex@brc.tamus.edu>,
<https://groups.google.com/g/agriliferesearchmodeling>).
