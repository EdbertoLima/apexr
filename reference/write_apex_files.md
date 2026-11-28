# Write changed parameter values into an APEX input file

Write changed parameter values into an APEX input file

## Usage

``` r
write_apex_files(uncertain_param, definition_file, apex_file,
  backup_apex_file, set_default = FALSE)
```

## Arguments

- uncertain_param:

  List with \`values\` and \`definition\` (one row).

- definition_file:

  Structure definition (see \[load_structure()\]).

- apex_file:

  File to write.

- backup_apex_file:

  Pristine copy the changes are applied to (or \`NULL\`).

- set_default:

  Reset to defaults first.
