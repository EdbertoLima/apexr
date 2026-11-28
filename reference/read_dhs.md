# Read an APEX daily soil hydrology file (\`.DHS\`)

The \`.DHS\` file (print code 42) has one row per day with water-balance
terms and, per soil sublayer \`k\`, the bottom depth \`Zk\` (m), stored
water \`SWk\` (mm) and temperature \`Tk\` (C), among other per-layer
arrays. Daily files are large; use \`dates\` to keep only the days
needed.

## Usage

``` r
read_dhs(file, dates = NULL, layers = TRUE)
```

## Arguments

- file:

  Path to a \`.DHS\` file.

- dates:

  Optional \`Date\` vector: only these days are parsed.

- layers:

  Logical; if \`TRUE\` (default) return one row per day and layer with
  \`z_top\`, \`z_bottom\` (m), \`sw_mm\`, \`theta\` (m3/m3) and
  \`tsoil\` (C). If \`FALSE\`, return the wide daily table as printed
  (plus \`date\`).

## Value

A tibble.
