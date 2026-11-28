# Benchmark efficiency (skill score against a benchmark)

Generalisation of the Nash-Sutcliffe efficiency in which the observed
mean is replaced by any benchmark prediction (Schaefli & Gupta 2007;
Coderre et al. 2026, Water Resources Research,
doi:10.1029/2026WR043517): \`BME = 1 - sum((obs - sim)^2) / sum((obs -
bench)^2)\`. With \`bench = mean(obs)\` this is the NSE. Evaluate a
model against an ensemble of benchmarks and report the lowest BME; BME
\<= 0 means the model does not beat that simple benchmark.

## Usage

``` r
benchmark_efficiency(obs, sim, bench, na.rm = TRUE)
```

## Arguments

- obs, sim:

  Observed and simulated values.

- bench:

  Benchmark predictions (same length) or a single value.

- na.rm:

  Drop pairs with missing values.

## Value

Numeric scalar.

## Examples

``` r
obs <- c(4, 6, 8, 10); sim <- c(4.5, 5.5, 8.5, 9.5)
benchmark_efficiency(obs, sim, mean(obs))   # = NSE
benchmark_efficiency(obs, sim, c(5, 5, 9, 9))
```
