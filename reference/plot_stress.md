# Plot daily crop stress factors with the growing seasons

One panel per stress factor; each crop's growing period is shaded. Use
it to see when and why a crop was limited: a low yield with no stress
points to phenology or potential growth instead of water or nitrogen.
APEX writes 0 on days without growth (for example winter dormancy);
these days are not drawn.

## Usage

``` r
plot_stress(
  sad,
  vars = c("WS", "NS", "TS", "REG"),
  from = NULL,
  to = NULL,
  group = NULL
)
```

## Arguments

- sad:

  Output of \[read_sad()\].

- vars:

  Stress factors to show (columns of \`sad\`).

- from, to:

  Optional date limits.

- group:

  Optional column to compare (e.g. treatment or site) by line colour.

## Value

A ggplot object.

## See also

\[read_sad()\]
