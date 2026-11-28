# Read the daily subarea output of APEX (\`.SAD\`)

The \`.SAD\` file (print code 11 in \`PRNT1501.DAT\`) has one row per
day and crop in the rotation, with crop state (\`HUI\`, \`LAI\`, \`RD\`
root depth, \`BIOM\`, \`STL\`, ...), the daily stress factors (\`WS\`
water, \`NS\` nitrogen, \`PS\` phosphorus, \`KS\` potassium, \`TS\`
temperature, \`AS\` aeration, \`SALT\`, and \`REG\`, the minimum of all,
which scales daily growth) and the weather. Stress factors are 1 without
stress and 0 when the crop is not growing.

## Usage

``` r
read_sad(file, growing_only = TRUE)
```

## Arguments

- file:

  Path to a \`.SAD\` file.

- growing_only:

  Keep only the rows of crops that are growing (\`HUI \> 0\`).

## Value

Tibble with \`date\`, \`SA\`, \`ID\`, \`CPNM\` and the numeric columns
of the file.

## See also

\[plot_stress()\]

## Examples

``` r
if (FALSE) { # \dontrun{
sad <- read_sad("runs/site1/outputs/SAD/SITE1_1.SAD")
plot_stress(sad)
} # }
```
