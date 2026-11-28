# Translate parameter columns into APEX change definitions

Translate parameter columns into APEX change definitions

## Usage

``` r
format_apex_parameter(parameter)
```

## Arguments

- parameter:

  Tibble/data frame; one column per parameter (see the "Parameter names"
  section in \[apexr-package\]), one row per model run.

## Value

List with \`values\` (renamed to short parameter names) and
\`definition\` (parameter, file, change type, filters).
