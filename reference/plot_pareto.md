# Plot two objectives of a calibration with the Pareto front

Plot two objectives of a calibration with the Pareto front

## Usage

``` r
plot_pareto(data, x, y, objectives = c(x, y), highlight = NULL)
```

## Arguments

- data:

  Data frame with one row per parameter set.

- x, y:

  Objective columns for the axes (lower is better).

- objectives:

  All objectives used to define the front (default \`c(x, y)\`).

- highlight:

  Optional row index to mark, e.g. from \[compromise_set()\].

## Value

A ggplot object.
