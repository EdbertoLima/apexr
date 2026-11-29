# Plausibility check of an APEX run (SWAT Check rules)

Screens a finished run for an implausible water partition, nitrogen
cycle, nitrogen losses and crop stress, using the rules of
\[plausibility_rules()\]. Indicators are long-term annual means over the
whole run. Intended for field-scale runs; with several subareas, the N
balance is summed over subareas and the daily water terms come from the
first subarea of the \`.SAD\` file.

## Usage

``` r
check_plausibility(
  out_file,
  sad = NULL,
  acy = NULL,
  area_ha = NULL,
  n_years = NULL,
  rules = plausibility_rules()
)
```

## Arguments

- out_file:

  Path to the \`.OUT\` file (with the N balance tables; PRNT must print
  them).

- sad:

  \`.SAD\` file path or a data frame from \[read_sad()\] (\`growing_only
  = FALSE\`). Optional.

- acy:

  \`.ACY\` file path or a data frame from \[read_acy()\]. Optional.

- area_ha:

  Area in ha. Default: \`SUM WSA\` read from \`out_file\`.

- n_years:

  Number of simulated years. Default: from \`sad\` (calendar years),
  else from \`acy\`.

- rules:

  Thresholds, as returned by \[plausibility_rules()\].

## Value

A tibble: \`group\`, \`indicator\`, \`value\`, \`unit\`, \`lower\`,
\`upper\`, \`status\` (\`"ok"\`, \`"low"\`, \`"high"\`, \`"not
checked"\`) and \`hint\`. The attribute \`"context"\` holds the annual
water and fertiliser totals the ratios are based on.

## Details

The water indicators need the daily crop file (\`.SAD\`: \`PRCP\`,
\`ET\`, \`Q\`, \`SSF\`, \`PRK\`, \`CN\`), the stress indicators the
annual crop file (\`.ACY\`); indicators whose input is missing are
returned with \`status = "not checked"\`. The expected water yield and
surface runoff follow the rules of thumb in SWAT Check: water yield =
0.26 x precipitation, and surface runoff = (0.0129 CN - 0.2857) x water
yield. Water yield here is runoff + lateral flow + percolation.

## References

White, M.J., Harmel, R.D., Arnold, J.G. and Williams, J.R. (2014). SWAT
Check: a screening tool to assist users in the identification of
potential model application problems. \*Journal of Environmental
Quality\* 43: 208-214. doi:10.2134/jeq2012.0039.

## See also

\[plausibility_rules()\], \[read_balance()\], \[plot_balance()\]

## Examples

``` r
if (FALSE) { # \dontrun{
chk <- check_plausibility("outputs/OUT/HOLLITS_1.OUT", sad = "outputs/SAD/HOLLITS_1.SAD",
                          acy = "outputs/ACY/HOLLITS_1.ACY")
dplyr::filter(chk, status %in% c("low", "high"))
} # }
```
