# Plausibility rules for an APEX run

Default thresholds used by \[check_plausibility()\]. They follow the
rule set of SWAT Check (White et al., 2014), which screens a model run
for an implausible water partition, nitrogen cycle, nitrogen losses and
crop stress, adapted to a field-scale APEX run. Where the SWAT Check
message text and its code disagree, the code value is used. Edit the
table to set your own limits.

## Usage

``` r
plausibility_rules()
```

## Value

A tibble with one row per indicator: \`group\`, \`indicator\`, \`unit\`,
\`lower\`, \`upper\` (\`NA\` = no limit) and \`hint\` (inputs or
parameters to look at when the indicator is out of range).

## References

White, M.J., Harmel, R.D., Arnold, J.G. and Williams, J.R. (2014). SWAT
Check: a screening tool to assist users in the identification of
potential model application problems. \*Journal of Environmental
Quality\* 43: 208-214. doi:10.2134/jeq2012.0039.

## See also

\[check_plausibility()\]
