# Load a parameter sample into an APEX project object

Fills every field of \`apex\$globalInputs\$sample_matrices\` that the
run engine reads. Parameter groups that are not part of the sample are
set to empty tibbles, so they never break a run (and APEXCONT parameters
are no longer silently ignored).

## Usage

``` r
set_samples(apex, PARMS, blocks = NULL, cc = NULL)
```

## Arguments

- apex:

  An \[apexr_editor\] object.

- PARMS:

  Output of \[format_apex_parameter()\]; one row per model run.

- blocks:

  Optional data frame with a \`block\` column, one row per run.

- cc:

  Optional character vector of climate-projection files (inside the zip
  given to \`apex\$set_cc_projections()\`), one per run.

## Value

\`apex\`, invisibly.
