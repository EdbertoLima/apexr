# Read an APEX annual crop file (\`.ACY\`)

Read an APEX annual crop file (\`.ACY\`)

## Usage

``` r
read_acy(file)
```

## Arguments

- file:

  Path to an \`.ACY\` output file.

## Value

A tibble with one row per subarea, year and crop (\`SA#\`, \`ID\`,
\`YR\`, \`YR#\`, \`CPNM\`, \`YLDG\`, \`YLDF\`, \`BIOM\`, stresses, ...).
