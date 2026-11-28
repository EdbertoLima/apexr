# Model performance statistics

Model performance statistics

## Usage

``` r
compute_model_performance(simData, obsData, variable_name = NA,
  join_by = "DATE", aggregate_by = "daily")
```

## Arguments

- simData, obsData:

  Simulated and observed data.

- variable_name:

  Variable to compare.

- join_by:

  Join column (default \`"DATE"\`).

- aggregate_by:

  \`"daily"\`, \`"monthly"\` or \`"yearly"\`.

## Value

Tibble of goodness-of-fit statistics (via hydroGOF).
