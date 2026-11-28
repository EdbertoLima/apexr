# Read an APEX input file

Read an APEX input file

## Usage

``` r
read_APEXFiles(project_path = NULL, apex_file = NULL, definition_file = NULL)
```

## Arguments

- project_path:

  Folder containing the file.

- apex_file:

  File name.

- definition_file:

  Structure definition (see \[load_structure()\]); \`NULL\` for
  free-format list files such as \`SOILCOM.DAT\`.

## Value

Tibble of parameters/values.
