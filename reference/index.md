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

Annual crop yields, soil carbon and nitrogen by layer, daily soil water
and temperature.

- [`read_acy()`](https://edbertolima.github.io/apexr/reference/read_acy.md)
  : Read an APEX annual crop file (\`.ACY\`)
- [`read_acn()`](https://edbertolima.github.io/apexr/reference/read_acn.md)
  : Read an APEX annual soil carbon/nitrogen file (\`.ACN\`)
- [`soc_by_depth()`](https://edbertolima.github.io/apexr/reference/soc_by_depth.md)
  : Organic-carbon concentration (%) of depth intervals from an \`.ACN\`
  table
- [`read_dhs()`](https://edbertolima.github.io/apexr/reference/read_dhs.md)
  : Read an APEX daily soil hydrology file (\`.DHS\`)
- [`run_index()`](https://edbertolima.github.io/apexr/reference/run_index.md)
  : Run index of an output file written by \`RunAPEX(save_outputs =
  TRUE)\`
- [`getApexTables()`](https://edbertolima.github.io/apexr/reference/getApexTables.md)
  : APEX parameter definition tables

## Model evaluation

- [`benchmark_efficiency()`](https://edbertolima.github.io/apexr/reference/benchmark_efficiency.md)
  : Benchmark efficiency (skill score against a benchmark)
- [`compute_model_performance()`](https://edbertolima.github.io/apexr/reference/compute_model_performance.md)
  : Model performance statistics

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
