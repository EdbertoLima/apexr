# Format one operation line of an APEX \`.OPC\` schedule

\`.OPC\` files are fixed-width. Each operation line holds the year of
the rotation (1 = first simulated year), month and day, the operation
code (from \`TILLCOM.DAT\`), the machine, crop and fertiliser IDs, and
seven operation values \`OPV1\`–\`OPV7\`. Their meaning depends on the
operation: for planting, \`OPV1\` is the heat units to maturity (PHU)
and \`OPV5\` the plant population; for fertilising, \`OPV1\` is the rate
in kg/ha.

## Usage

``` r
format_opc_line(
  year,
  month,
  day,
  op,
  machine = 0,
  crop = 0,
  fert = 0,
  opv = numeric(7),
  comment = ""
)
```

## Arguments

- year:

  Rotation year (1, 2, ...).

- month, day:

  Date of the operation.

- op:

  Operation (tillage) code.

- machine, crop, fert:

  Machine, crop and fertiliser IDs (0 if not used).

- opv:

  Numeric vector of up to seven operation values.

- comment:

  Text after the numbers (APEX ignores it).

## Value

A character string in the column layout of APEX1501 \`.OPC\` files.

## Examples

``` r
# winter wheat sown on 22 October of rotation year 3 with PHU 2200 and 350 plants/m2
format_opc_line(3, 10, 22, op = 132, machine = 54, crop = 10, opv = c(2200, 0, 0, 0, 350),
                comment = "Planting")
```
