# Pareto front of a multi-objective calibration

\`pareto_front()\` marks the parameter sets that no other set beats on
every objective (all objectives are minimised). \`compromise_set()\`
picks the front member closest to the ideal point after scaling each
objective to 0–1 over the front.

## Usage

``` r
pareto_front(data, objectives)

compromise_set(data, objectives)
```

## Arguments

- data:

  Data frame with one row per parameter set and one column per
  objective.

- objectives:

  Names of the objective columns (lower is better).

## Value

\`pareto_front()\`: logical vector, \`TRUE\` for front members.
\`compromise_set()\`: row index of the compromise set in \`data\`.

## See also

\[plot_pareto()\]

## Examples

``` r
d <- data.frame(a = c(1, 2, 3, 2.5), b = c(3, 2, 1, 2.5))
pareto_front(d, c("a", "b"))      # TRUE TRUE TRUE FALSE
compromise_set(d, c("a", "b"))    # 2
```
