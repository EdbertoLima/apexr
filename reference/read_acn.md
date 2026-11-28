# Read an APEX annual soil carbon/nitrogen file (\`.ACN\`)

The \`.ACN\` file prints, for each year (31 Dec), one table per subarea
with soil-layer rows such as \`DEPTH(m)\`, \`BD 33KPA(t/m3)\`,
\`WOC(kg/ha)\` (organic C), \`WON(kg/ha)\`, \`WHSC\`/\`WHPC\`
(slow/passive humus C), \`WBMC\` (microbial C).

## Usage

``` r
read_acn(file, years = NULL, variables = NULL)
```

## Arguments

- file:

  Path to an \`.ACN\` file.

- years:

  Optional integer vector: only parse these years (much faster).

- variables:

  Optional row names to keep, e.g. \`c("WOC(kg/ha)", "BD
  33KPA(t/m3)")\`.

## Value

Long tibble: \`YR\`, \`SA\`, \`layer\` (1..n), \`depth\` (bottom, m),
\`variable\`, \`value\`. Profile totals (\`TOT\` column) are dropped.

## See also

\[soc_by_depth()\]
