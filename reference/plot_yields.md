# Plot simulated against observed crop yields

Plot simulated against observed crop yields

## Usage

``` r
plot_yields(
  data,
  crop = "CPNM",
  group = NULL,
  type = c("scatter", "time"),
  year = "YR"
)
```

## Arguments

- data:

  A data frame with one row per crop-year (and group), columns \`obs\`
  and \`sim\` plus the crop column. Join \[read_acy()\] output
  (\`YLDG\`) to your observations to build it.

- crop:

  Name of the crop column.

- group:

  Optional column for panels (e.g. treatment or site).

- type:

  \`"scatter"\` (simulated vs observed with the 1:1 line) or \`"time"\`
  (both against \`year\`).

- year:

  Name of the year column, for \`type = "time"\`.

## Value

A ggplot object.
