# Plot an APEX mass balance as input and output bars

Draws, for each subarea (or other group), one bar with the inputs and
one with the outputs of a balance from \[read_balance()\], as shares of
the total input. By default only fluxes are shown; the beginning and
final stocks (soil water, total soil N or C), which are often much
larger than the fluxes, are added with \`storage = TRUE\`. Terms below
\`min_share\`, and any beyond the eight largest, are combined into
"other terms". The balance error printed by APEX (\`DF\`, \`PER\`) is
shown above the output bar.

## Usage

``` r
plot_balance(
  bal,
  balance = NULL,
  group = "id",
  min_share = 0.01,
  storage = FALSE
)
```

## Arguments

- bal:

  Output of \[read_balance()\] (one balance, or use \`balance\` to
  choose).

- balance:

  Which balance to plot when \`bal\` holds several.

- group:

  Column that identifies the bars to compare (default \`id\`, the
  subarea ID). Any extra column you add, such as a site or treatment
  name, can be used.

- min_share:

  Terms below this share of the total input are combined into "other
  terms".

- storage:

  Include the beginning stocks as inputs and the final stocks as
  outputs.

## Value

A ggplot object.

## See also

\[read_balance()\]

## Examples

``` r
if (FALSE) { # \dontrun{
bal <- read_balance("SITE1_1.OUT", balance = "water")
plot_balance(bal)
} # }
```
