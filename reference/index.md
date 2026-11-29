# Package index

## Setting up and running APEX

The R6 project editor and helpers to locate the executable and assign
parameter rows to runs.

- [`apexr_editor`](https://edbertolima.github.io/apexr/reference/apexr_editor.md)
  : APEX project editor (R6 class)
- [`apex_command()`](https://edbertolima.github.io/apexr/reference/apex_command.md)
  : Locate the APEX executable
- [`set_samples()`](https://edbertolima.github.io/apexr/reference/set_samples.md)
  : Load a parameter sample into an APEX project object

## Parameters

Column syntax for parameter changes and value ranges.

- [`format_apex_parameter()`](https://edbertolima.github.io/apexr/reference/format_apex_parameter.md)
  : Translate parameter columns into APEX change definitions
- [`extract_ranges()`](https://edbertolima.github.io/apexr/reference/extract_ranges.md)
  : Ranges of the sampled parameters of one input file

## Reading outputs

Annual crop yields, soil carbon and nitrogen by layer, mass balances,
daily crop state, stress, soil water and temperature.

- [`read_acy()`](https://edbertolima.github.io/apexr/reference/read_acy.md)
  : Read an APEX annual crop file (\`.ACY\`)
- [`read_acn()`](https://edbertolima.github.io/apexr/reference/read_acn.md)
  : Read an APEX annual soil carbon/nitrogen file (\`.ACN\`)
- [`soc_by_depth()`](https://edbertolima.github.io/apexr/reference/soc_by_depth.md)
  : Organic-carbon concentration (%) of depth intervals from an \`.ACN\`
  table
- [`read_balance()`](https://edbertolima.github.io/apexr/reference/read_balance.md)
  : Read the water, N, C and P balances of an APEX \`.OUT\` file
- [`read_sad()`](https://edbertolima.github.io/apexr/reference/read_sad.md)
  : Read the daily subarea output of APEX (\`.SAD\`)
- [`read_dhs()`](https://edbertolima.github.io/apexr/reference/read_dhs.md)
  : Read an APEX daily soil hydrology file (\`.DHS\`)
- [`run_index()`](https://edbertolima.github.io/apexr/reference/run_index.md)
  : Run index of an output file written by \`RunAPEX(save_outputs =
  TRUE)\`
- [`getApexTables()`](https://edbertolima.github.io/apexr/reference/getApexTables.md)
  : APEX parameter definition tables

## Plotting

ggplot2 figures of balances, stress, yields and calibration results.

- [`plot_balance()`](https://edbertolima.github.io/apexr/reference/plot_balance.md)
  : Plot an APEX mass balance as input and output bars
- [`plot_stress()`](https://edbertolima.github.io/apexr/reference/plot_stress.md)
  : Plot daily crop stress factors with the growing seasons
- [`plot_yields()`](https://edbertolima.github.io/apexr/reference/plot_yields.md)
  : Plot simulated against observed crop yields
- [`plot_pareto()`](https://edbertolima.github.io/apexr/reference/plot_pareto.md)
  : Plot two objectives of a calibration with the Pareto front
- [`plot_dotty()`](https://edbertolima.github.io/apexr/reference/plot_dotty.md)
  : Dotty plots: objective against parameter values
- [`apexr_theme()`](https://edbertolima.github.io/apexr/reference/apexr_theme.md)
  : ggplot2 theme used by the apexr plotting functions

## Inputs and calibration helpers

Soil matrices per plot, operation-schedule lines, heat units for
planting operations, Pareto front of multi-objective calibrations.

- [`soil_matrix()`](https://edbertolima.github.io/apexr/reference/soil_matrix.md)
  [`soil_profile()`](https://edbertolima.github.io/apexr/reference/soil_matrix.md)
  : Build a soil parameter matrix from measured layer values (and back)
- [`format_opc_line()`](https://edbertolima.github.io/apexr/reference/format_opc_line.md)
  : Format one operation line of an APEX \`.OPC\` schedule
- [`compute_phu()`](https://edbertolima.github.io/apexr/reference/compute_phu.md)
  [`check_phu()`](https://edbertolima.github.io/apexr/reference/compute_phu.md)
  : Heat units for APEX planting operations
- [`pareto_front()`](https://edbertolima.github.io/apexr/reference/pareto_front.md)
  [`compromise_set()`](https://edbertolima.github.io/apexr/reference/pareto_front.md)
  : Pareto front of a multi-objective calibration

## Model evaluation

- [`benchmark_efficiency()`](https://edbertolima.github.io/apexr/reference/benchmark_efficiency.md)
  : Benchmark efficiency (skill score against a benchmark)
- [`compute_model_performance()`](https://edbertolima.github.io/apexr/reference/compute_model_performance.md)
  : Model performance statistics
- [`check_plausibility()`](https://edbertolima.github.io/apexr/reference/check_plausibility.md)
  : Plausibility check of an APEX run (SWAT Check rules)
- [`plausibility_rules()`](https://edbertolima.github.io/apexr/reference/plausibility_rules.md)
  : Plausibility rules for an APEX run

## APEX input files

Read and write the fixed-width input files and daily weather.

- [`read_APEXFiles()`](https://edbertolima.github.io/apexr/reference/read_APEXFiles.md)
  : Read an APEX input file
- [`write_apex_files()`](https://edbertolima.github.io/apexr/reference/write_apex_files.md)
  : Write changed parameter values into an APEX input file
- [`read_DLY()`](https://edbertolima.github.io/apexr/reference/read_DLY.md)
  [`write_DLY()`](https://edbertolima.github.io/apexr/reference/read_DLY.md)
  : Read / write APEX daily weather files (\`.DLY\`)
- [`load_structure()`](https://edbertolima.github.io/apexr/reference/load_structure.md)
  : Load an APEX file-structure definition
- [`apex_structures()`](https://edbertolima.github.io/apexr/reference/apex_structures.md)
  : Names of the bundled APEX file-structure definitions

## Utilities

- [`clean.outputfiles()`](https://edbertolima.github.io/apexr/reference/clean.outputfiles.md)
  [`join.apexdb()`](https://edbertolima.github.io/apexr/reference/clean.outputfiles.md)
  : Run-folder utilities
- [`` `%&%` ``](https://edbertolima.github.io/apexr/reference/paste-operators.md)
  [`` `%&&%` ``](https://edbertolima.github.io/apexr/reference/paste-operators.md)
  [`` `%.%` ``](https://edbertolima.github.io/apexr/reference/paste-operators.md)
  : String paste operators
- [`apexr`](https://edbertolima.github.io/apexr/reference/apexr-package.md)
  [`apexr-package`](https://edbertolima.github.io/apexr/reference/apexr-package.md)
  : apexr: run and calibrate APEX from R
