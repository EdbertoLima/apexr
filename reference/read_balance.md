# Read the water, N, C and P balances of an APEX \`.OUT\` file

At the end of a run APEX prints, for every subarea and for the whole
run, mass balances over the simulation period: soil water (m3), N (kg),
C (t) and P (kg). \`read_balance()\` reads them into one long table and
labels every term as input, output, storage or check value.

## Usage

``` r
read_balance(file, balance = c("water", "N", "C", "P"), area_ha = NULL)
```

## Arguments

- file:

  Path to an \`.OUT\` file.

- balance:

  Balances to return: any of \`"water"\`, \`"N"\`, \`"C"\`, \`"P"\`.

- area_ha:

  Optional subarea area in ha (from the \`.SUB\` file). Adds
  \`value_per_ha\`: water in mm, N and P in kg/ha, C in t/ha.

## Value

Tibble with \`balance\`, \`scope\` (\`"subarea"\` or \`"total"\`),
\`subarea\` (SA#), \`id\`, \`var\`, \`value\`, \`unit\`, \`role\`
(\`input\`, \`output\`, \`storage\` for the beginning and final stocks,
\`check\`, or \`other\` for further state variables such as pool sizes)
and \`description\`; plus \`value_per_ha\` if \`area_ha\` is given.

## Details

The values are totals over the whole simulation period and the whole
subarea area. Divide by the area (\`area_ha\`) for per-hectare values
(water: mm) and by the number of years for annual values.

## See also

\[plot_balance()\]

## Examples

``` r
if (FALSE) { # \dontrun{
wb <- read_balance("runs/site1/outputs/OUT/SITE1_1.OUT", balance = "water", area_ha = 1.5)
plot_balance(wb)
} # }
```
