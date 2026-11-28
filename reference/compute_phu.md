# Heat units for APEX planting operations

APEX needs the potential heat units to maturity (\`PHU\`, \`OPV1\` of
the planting operation in the \`.OPC\` file). If \`PHU\` is larger than
the heat units actually available between sowing and harvest, the crop
is harvested immature and its harvest index stays low, which no crop
parameter can correct.

## Usage

``` r
compute_phu(weather, sow, harvest, tbs)

check_phu(plantings, weather)
```

## Arguments

- weather:

  Daily weather with columns \`YEAR\`, \`MONTH\`, \`DAY\`, \`TMAX\`,
  \`TMIN\` (as from \[read_DLY()\]), or a path to a \`.DLY\` file.

- sow, harvest:

  Sowing and harvest dates (vectors of equal length).

- tbs:

  Base temperature of the crop (°C; \`TBS\` in \`CROPCOM.DAT\`), one
  value or one per date.

- plantings:

  Data frame with one row per planting and columns \`crop\`, \`sow\`,
  \`harvest\`, \`phu\` (the value in your \`.OPC\` file) and \`tbs\`.

## Value

\`compute_phu()\`: numeric vector of heat units.

\`check_phu()\`: \`plantings\` with \`hu_available\` and \`ratio\` (=
\`hu_available / phu\`). A ratio clearly below 1 means the crop cannot
reach maturity by the harvest date.

## Details

\`compute_phu()\` sums daily heat units the way APEX accumulates them
(Theoretical Documentation Eq. 2.8.1; subroutine \`CGROW\`): \\HU =
\max(0, (T\_{max} + T\_{min})/2 - T\_{BS})\\, not capped at the optimum
temperature, from the day after sowing to the harvest date.
\`check_phu()\` compares the \`PHU\` in your schedule with the available
heat units.

## Examples

``` r
w <- data.frame(YEAR = 2020, MONTH = 4, DAY = 1:30, TMAX = 20, TMIN = 8)
compute_phu(w, sow = as.Date("2020-04-01"), harvest = as.Date("2020-04-30"), tbs = 6)   # 29 days x 8 = 232
```
