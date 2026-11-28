# Organic-carbon concentration (%) of depth intervals from an \`.ACN\` table

Mass-weighted SOC (%) per year for the requested depth intervals, using
the simulated layer organic C (\`WOC(kg/ha)\`) and bulk density (\`BD
33KPA(t/m3)\`). Layers are assigned to an interval by overlap
(fractional).

## Usage

``` r
soc_by_depth(acn, breaks)
```

## Arguments

- acn:

  Output of \[read_acn()\].

- breaks:

  Interval boundaries in metres, e.g. \`c(0, 0.125, 0.325, 0.525)\`.

## Value

Tibble \`YR\`, \`top\`, \`bottom\`, \`SOC_pct\`, \`SOC_t_ha\`.
