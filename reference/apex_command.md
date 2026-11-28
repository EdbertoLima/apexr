# Locate the APEX executable

Resolution order: 1. \`exe_name\` itself, if it is an existing file
path; 2. \`getOption("apexr.exe")\`; 3. environment variable
\`APEX_EXE\`; 4. \`apex1501\` on the \`PATH\` (e.g. a native gfortran
build, see \`system.file("fortran", package = "apexr")\`); 5. on
Windows, \`\<exe_name\>.exe\` in the run folder (original behaviour).

## Usage

``` r
apex_command(exe_name = "APEX1501release")
```

## Arguments

- exe_name:

  Executable name without extension, as found in \`TxtInOut\`.

## Value

Path or command name passed to \[processx::run()\].
