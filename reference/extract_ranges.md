# Ranges of the sampled parameters of one input file

Ranges of the sampled parameters of one input file

## Usage

``` r
extract_ranges(parm_list, type_parm)
```

## Arguments

- parm_list:

  Output of \[format_apex_parameter()\].

- type_parm:

  \`"PARM1501"\`, \`"APEXCONT"\`, \`"SOILCOM"\` or \`"CROPCOM"\`.

## Value

Tibble with two rows (min, max); zero columns if none.
