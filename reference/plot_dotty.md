# Dotty plots: objective against parameter values

One panel per parameter, each point one run. A clear lower envelope
means the data constrain the parameter; a flat cloud means they do not.
For Sobol samples from \`create_sample_matrices()\` you can also use
\`sensobol::plot_scatter()\`.

## Usage

``` r
plot_dotty(X, y, params = names(X), best = NULL)
```

## Arguments

- X:

  Data frame of parameter values (one row per run), e.g. the sample
  \`apex\$globalInputs\$sample_matrices\$sampling_object\$X\`.

- y:

  Objective value per run (same order as \`X\`; lower is better).

- params:

  Columns of \`X\` to show (default all). Long apexr names are shortened
  to the label before \`::\`.

- best:

  Optional number of best runs to highlight.

## Value

A ggplot object.
