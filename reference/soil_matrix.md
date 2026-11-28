# Build a soil parameter matrix from measured layer values (and back)

Measured soil profiles differ between plots, and each plot should keep
its own values. apexr sets them per run as fixed \`SOILCOM\` changes:
one column per variable and layer, named \`"\<VAR\>\_LAYER\<k\>::\<VAR\>
\| SOILCOM \| change = absval \| LAYER == 'LAYER\_\<k\>'"\`, one row per
plot. Bind this matrix to a parameter sample and load it with
\[set_samples()\].

## Usage

``` r
soil_matrix(data, id = "block")

soil_profile(matrix, id = "block")
```

## Arguments

- data:

  Long table with an ID column (\`id\`), \`layer\` (1 = top),
  \`variable\` (APEX \`.SOL\` names such as \`Z\` depth to the layer
  bottom in m, \`BD\`, \`UW\` wilting point, \`FC\` field capacity,
  \`SAN\`, \`SIL\`, \`WOC\`, \`PH\`, \`SATC\`) and \`value\`.

- id:

  Name of the column that identifies a plot (one row per plot in the
  result).

- matrix:

  A soil matrix as built by \`soil_matrix()\` (other columns are kept as
  identifiers).

## Value

\`soil_matrix()\`: wide tibble, \`id\` column plus one column per
variable and layer.

\`soil_profile()\`: long tibble with the identifier columns,
\`variable\`, \`layer\` and \`value\`.

## Details

\`soil_matrix()\` turns a long table (one row per plot, layer and
variable) into that matrix; \`soil_profile()\` turns a matrix back into
a long table, for checks and plots.

## See also

\[set_samples()\], \[format_apex_parameter()\]

## Examples

``` r
long <- data.frame(block = rep(c("A", "B"), each = 4), layer = rep(1:2, 4),
                   variable = rep(c("FC", "FC", "WOC", "WOC"), 2),
                   value = c(0.30, 0.28, 1.4, 0.9, 0.31, 0.29, 1.5, 1.0))
m <- soil_matrix(long, id = "block")
names(m)
soil_profile(m, id = "block")
```
