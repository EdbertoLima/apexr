# Load an APEX file-structure definition

APEX input files are fixed-width; each format is described by a table
(parameter, line, column range, default, ...). The package ships the
definitions for the APEX1501 files (\`file_str_APEXCONT.R\`,
\`file_str_SOIL.R\`, ...).

## Usage

``` r
load_structure(definition_file)
```

## Arguments

- definition_file:

  Either the name of a bundled definition (e.g. \`"file_str_SOIL.R"\`;
  see \[apex_structures()\]) or a path to a custom R file defining a
  function \`str_apexfile()\` that returns such a table.

## Value

A tibble describing the file format.
