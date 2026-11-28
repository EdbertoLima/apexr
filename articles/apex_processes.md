# How APEX simulates crops, water and carbon

## Aim of this article

You can only calibrate a model well if you know which equation a
parameter enters. This article summarises the APEX1501 processes that
matter most for field experiments: - crop growth and yield; - the soil
water balance; - soil carbon and nitrogen; - soil temperature.

For each process it gives the governing equation, the inputs and
parameters that control it, and the outputs that show whether it behaves
plausibly. Equation numbers refer to the APEX1501 Theoretical
Documentation (Williams et al., 2023). Parameter names follow the User’s
Manual (Steglich et al., 2023). Read the full documents before changing
parameters you do not know.

## Crop growth and yield

### Phenology: heat units

Development is driven by daily heat units above the crop’s base
temperature `TBS` (Eq. 2.8.1):

``` math
HU = \max\left(0,\ \tfrac{T_{max} + T_{min}}{2} - T_{BS}\right)
```

The heat unit index `HUI` runs from 0 at planting to 1 at maturity:

``` math
HUI = \frac{\sum HU}{PHU}
```

The potential heat units `PHU` are given on the planting operation in
the `.OPC` file (`OPV1`). `HUI` controls leaf area growth and decline,
root partitioning, the harvest index and the date of maturity.

APEX prints the heat-unit index reached at harvest as `HUSC` on the
harvest line of the `.OUT` file (for example
`YLD= 8.66t/ha ... HUSC= 1.16`). The User’s Manual expects 1.0–1.2.
Below 1.0, PHU is too large or the harvest date too early. Above 1.2,
PHU is too small or the harvest date too late.

**Winter crops.** For autumn-sown crops, PARM `P26` (“fraction of
maturity at spring growth initiation”, manual range 0–1, default 0.5)
resets `HUI` when the crop passes through the coldest month. It strongly
affects the yields of winter cereals.

**Consequence for calibration.** `PHU` is an input, not a parameter to
calibrate. If `PHU` is larger than the heat units actually available
between sowing and harvest, the crop is harvested immature. The harvest
index then stays low (Eq. 2.8.29c), and no crop parameter can
compensate. Compute `PHU` for every crop-year from your weather file.
Accumulate as the APEX source code (subroutine `CGROW`) does: daily mean
temperature minus `TBS`, not capped at the optimum temperature, from the
day after sowing to the harvest date.

### Potential growth: radiation use efficiency

Daily potential biomass growth follows Monteith (1977) (Eq. 2.8.2):

``` math
\Delta DM = 0.001 \cdot PAR \cdot (RUE - WAVP \cdot \max(VPD - 1, -0.5)), \qquad PAR = 0.5\, R_s \left(1 - e^{-0.65\, LAI}\right)
```

Units: ΔDM in t/ha/d, $`R_s`$ and PAR in MJ/m²/d, RUE in
(kg/ha)/(MJ/m²), VPD in kPa.

| Symbol | Meaning | Input |
|----|----|----|
| `RUE` | Radiation use efficiency | `WA` in `CROPCOM`, adjusted for CO2 |
| `WAVP` | Sensitivity of `RUE` to vapour pressure deficit | `CROPCOM` |
| `LAI` | Leaf area index | Grows towards `DMLA` along an S-curve of heat units (`DLAP1`, `DLAP2`), scaled by √REG, the stress factor below; declines after `DLAI` with exponent `RLAD` (Eqs. 2.8.3–2.8.4) |

![Temperature stress factor against daily mean air temperature for
winter wheat and maize; 1 at the optimum, 0 at the base temperature and
at twice the optimum minus the base
temperature.](figures/temperature_stress.png)

Temperature stress factor against daily mean air temperature for winter
wheat and maize; 1 at the optimum, 0 at the base temperature and at
twice the optimum minus the base temperature.

*Figure 1. Temperature stress (Eq. 2.8.22) for two crops of the example
project. Growth stops at the base temperature and again at 2·TOP − TBS.*

### Stresses

Actual growth is potential growth times the most limiting stress factor
`REG` (Eq. 2.8.20). The stresses are: - **Water stress** `WS`: actual /
potential transpiration (Eq. 2.8.21). - **Temperature stress** `TS`: a
sine function of daily mean temperature, 1 at `TOP`. It falls to 0 at
`TBS` and at 2·`TOP` − `TBS` (Eq. 2.8.22). - **N and P stress:** plant
concentration versus the optimum concentration curves `BN1–BN3` and
`BP1–BP3` (S-curves of `HUI`). - **Aeration stress** and **root growth**
limits from soil strength, temperature and aluminium.

`.ACY` reports the number of stress days per crop (`WS`, `NS`, `PS`,
`TS`, `AS` columns;
[`read_acy()`](https://edbertolima.github.io/apexr/reference/read_acy.md)).
Check them for every calibrated year. A yield that is far off while no
stress is active points to phenology or potential growth, not to water
or nitrogen.

### Yield: harvest index

Yield is the harvest index times above-ground biomass (Eq. 2.8.29):

``` math
YLD = HIA \cdot HE \cdot PSTF \cdot STL, \qquad HIA = F_{SWH}\,(AJHI - WSYF) + WSYF
```

| Term | Meaning |
|----|----|
| `STL` | Standing live above-ground biomass at harvest (t/ha) |
| `AJHI` | Potential harvest index. Rises with `HUI` (Eq. 2.8.29c): `AJHI`/`HI` ≈ 0.1 at `HUI` = 0.5 and 0.95 at `HUI` = 0.95 |
| `WSYF` | Lower limit of the harvest index under drought |
| `F_SWH` | Water-use factor (Eq. 2.8.29b) from the plant water use in the second half of the season (`SWH`, mm). `F` = 0.05 at 10 mm and 0.90 at 100 mm |
| `HE` | Harvest efficiency |
| `PSTF` | Pest factor |

![Two panels: the potential harvest index fraction rises steeply only
after a heat-unit index of about 0.7; the water-use factor rises from
near 0 at 10 mm to 0.9 at 100 mm.](figures/hi_curves.png)

Two panels: the potential harvest index fraction rises steeply only
after a heat-unit index of about 0.7; the water-use factor rises from
near 0 at 10 mm to 0.9 at 100 mm.

*Figure 2. Harvest index development (Eq. 2.8.29c) and the water-use
factor (Eq. 2.8.29b). A crop harvested before maturity, or short of
water in the second half of the season, cannot reach its potential
harvest index.*

**Consequence for calibration.** `WA` (biomass) and `HI` (partitioning)
set the yield level of a crop. They interact with phenology (`PHU`,
`P26` for winter crops) and with water use. So correct `PHU` first, and
calibrate the crop parameters together with the water balance and the
other objectives, not on their own. Watch the nutrient-concentration
curves of each crop: `BN1 > BN2 > BN3`, `BP1 > BP2 > BP3` and
`BK1 > BK2 > BK3` must decrease strictly. Otherwise APEX prints “S-CURVE
LIMIT NOT CONVERGE”, and with some compilers the resulting `NaN` spreads
silently into later years. (Other S-curves, such as `DLAP1`/`DLAP2`,
increase.)

## Soil water balance

### Runoff and infiltration

With the curve-number option (`INFL` = 0), runoff is computed with the
SCS curve number (Eqs. 2.2.3–2.2.4; Q, R and s in mm):

``` math
Q = \frac{(R - 0.2\,s)^2}{R + 0.8\,s}, \qquad s = 254\left(\frac{100}{CN} - 1\right)
```

The retention parameter `s` varies daily. `NVCN` selects how (manual:
0–4). With `NVCN` = 4 (soil moisture index), `s` is driven by PET and
adjusted with PARM `P42` (Eq. 2.2.16), and `P44` sets its upper limit.
The curve number itself comes from the hydrologic soil group (`HSG`) and
land use. Check simulated runoff against regional or measured values
before calibrating `P42`.

![Runoff against daily rainfall for curve numbers 65, 75 and 85; runoff
starts later and stays lower for smaller curve
numbers.](figures/curve_number.png)

Runoff against daily rainfall for curve numbers 65, 75 and 85; runoff
starts later and stays lower for smaller curve numbers.

*Figure 3. Daily runoff from the SCS curve-number equation (Eqs.
2.2.3–2.2.4) for three fixed curve numbers.*

### Percolation

With the storage-routing method, a layer drains only above field
capacity, with a travel time set by the drainable porosity and saturated
conductivity (Eqs. 2.2.45–2.2.47):

``` math
O = (ST - FC)\left(1 - e^{-24/TT}\right), \qquad TT = \frac{PO - FC}{SC}
```

Here `ST`, `FC` and `PO` are water contents in mm, `SC` is saturated
conductivity in mm/h and `TT` the travel time in h. The drainage `O`
(mm/d) is then split into vertical percolation and lateral flow (Eq.
2.2.48).

APEX1501 also offers other percolation methods, including a
Richards-equation solution (`IPRK` in `APEXCONT`). Field capacity and
wilting point (`SOL` file, or estimated by pedotransfer functions) set
the plant-available water, and are among the most influential soil
inputs for yields and leaching. When they come from pedotransfer
functions (PTFs), the choice of PTF matters. In a comparison of 18 PTFs
and four agro-hydrological models at a lysimeter site (Turek et al.,
2025): - the choice of model explained more of the variance in outputs
than the choice of PTF; - APEX, which routes water through a cascade of
soil reservoirs, was less sensitive to the PTF than the models based on
the Richards equation; - the mean of a PTF ensemble performed better
than any single PTF.

### Evapotranspiration

Potential evapotranspiration follows the method selected by `IET` in
`APEXCONT`. The manual lists: - 0 and 4: Hargreaves; - 1:
Penman-Monteith; - 2: Penman; - 3: Priestley-Taylor; - 5:
Baier-Robertson.

The Hargreaves equation (Eq. 2.2.82) is, with $`E_0`$ in mm/d and
temperatures in °C:

``` math
E_0 = c\,\frac{RAMX}{HV}\,(T + 17.8)\,(T_{max} - T_{min})^{e}
```

`RAMX` is the maximum possible solar radiation (MJ/m²/d) and `HV` the
latent heat of vaporisation. The theoretical documentation gives c =
0.0032 and e = 0.6. In APEX1501, c and e are the PARM parameters `P23`
(manual range 0.0023–0.0032) and `P34` (0.5–0.6). Calibrate them first,
against a reference ET0 product for your site, before any crop
parameter. Every crop and water output depends on them.

### What to check

- **Annual balance:** precipitation = ET + runoff + lateral flow +
  percolation + change in storage (from `.ASA`/`.OUT`). Large residuals
  mean an error in the setup.
- **ET/P and percolation/P:** compare with regional water-balance
  studies.
- **Daily soil water** (`.DHS`,
  [`read_dhs()`](https://edbertolima.github.io/apexr/reference/read_dhs.md))
  against sensor or gravimetric data. Look at fallow periods separately:
  without a crop, only soil evaporation removes water.

## Soil carbon and nitrogen

APEX uses the EPIC/Century soil organic matter model (Izaurralde et al.,
2006): - Residues are split into metabolic and structural litter,
according to their N and lignin content. - Soil organic C and N move
through microbial (active), slow and passive pools, with turnover times
from days to centuries (Section 2.5). - Decomposition rates are scaled
by one combined factor (Eq. 2.5.34), capped at 10:
$`CS = \sqrt{TFN \cdot SWF} \cdot P70 \cdot OX \cdot TBP`$, combining
temperature (`TFN`), soil water (`SWF`), oxygen (`OX`) and tillage
(`TBP`). PARM `P70` multiplies it. The manual calls `P70` the “microbial
decay rate coefficient” (range 0.5–1.5). - The theoretical documentation
describes the tillage term `TBP` through the change in bulk density
after tillage (Eq. 2.5.34b). The manual adds PARM `P52`, the
“exponential coefficient in the equation expressing the tillage effect
on residue decay rate” (range 5–15, default 10).

**Consequence for calibration.** SOC changes slowly and has a large
initial stock, so its fit depends strongly on the initial pool split.
The manual gives two controls: - `FHP`, the fraction of humus in the
passive pool, in the `.SOL` file (range 0.3–0.7); - `RTN0`/`RTN1`, the
years of cultivation before the simulation, which set the split between
slow and passive humus when `FHP` is not given.

Set these deliberately from the site history; they are inputs, not
calibration parameters. Then calibrate `P70` and `P52` against measured
SOC by depth
([`read_acn()`](https://edbertolima.github.io/apexr/reference/read_acn.md) +
[`soc_by_depth()`](https://edbertolima.github.io/apexr/reference/soc_by_depth.md)),
together with the other objectives. Check nitrate leaching and N
mineralisation (`.ASA`/`.OUT`) at the same time: a set that fits SOC
through implausible mineralisation is not a good set.

## Soil temperature

The documentation (Section 2.7) describes daily soil temperature at the
centre of each layer: - a seasonal cosine wave, damped with depth
(Williams et al., 1984); - a damping depth that depends on bulk density
and soil water; - a surface temperature driven by radiation, albedo and
cover, with a lag to the previous day.

Soil temperature affects germination, root growth, decomposition and
nitrification.

Before you use APEX soil temperature as an output, compare it with
measurements. The subroutine `SOLT` in the APEX1501 source code released
in November 2023 has two branches. A fixed setting in the code
(`ITMP = 0`) selects the active branch, and no input changes it. In the
active branch, each layer’s temperature is: - the long-term seasonal
curve (from the monthly temperatures in the `.WP1` file); - plus the
same day’s deviation of air temperature from that curve; - both damped
with depth, with a damping depth set by bulk density and soil water.

Solar radiation, albedo, crop and residue cover, and the lag to the
previous day are not used. The branch that uses them cannot be selected.
No PARM parameter enters this calculation. Updating the long-term
monthly temperatures changed the bias by less than 0.1 °C at our test
site. Calibration therefore cannot correct the problem. We have not seen
the source code of later releases. The theoretical documentation also
cites a newer soil-temperature method for EPIC (Doro et al., 2021).

At a site in eastern Austria (loess Chernozem), we compared daily
simulated temperatures at 10, 20 and 50 cm with a weather station 5 km
away (2008–2026, about 1,560–1,740 days per season and depth). The
root-mean-square error (RMSE) was 1.9–3.4 °C, depending on season and
depth, and summer was too cold by about 1.6 °C. If soil temperature
matters for your question, report this limitation or use an empirical
model, and tell the APEX team.

![Weekly mean soil temperature at 10 cm over the year: APEX runs about
1.5 to 2 degrees below the station in summer and is close in
winter.](figures/soil_temperature_season.png)

Weekly mean soil temperature at 10 cm over the year: APEX runs about 1.5
to 2 degrees below the station in summer and is close in winter.

*Figure 4. Measured (GeoSphere station Schöngrabern) and simulated soil
temperature at 10 cm, weekly means 2008–2026.*

## Summary: process → parameter → check

| Process | Main inputs / parameters | Output to check | apexr reader |
|----|----|----|----|
| Phenology | PHU (OPC), TBS, TOP; P26 for winter crops | `HUSC` at harvest in `.OUT` (1.0–1.2), `TS` days | [`read_acy()`](https://edbertolima.github.io/apexr/reference/read_acy.md) |
| Potential growth | WA, DMLA, DLAP, RLAD, WAVP | Biomass `BIOM` | [`read_acy()`](https://edbertolima.github.io/apexr/reference/read_acy.md) |
| Yield | HI, WSYF | `YLDG`, stress days | [`read_acy()`](https://edbertolima.github.io/apexr/reference/read_acy.md) |
| Water balance | IET + P23/P34, FC/WP, SC, CN/HSG, NVCN + P42 | ET, percolation (PRK), runoff (Q); daily θ | [`read_dhs()`](https://edbertolima.github.io/apexr/reference/read_dhs.md) |
| Soil C | FHP/RTN (inputs), P70, P52, residue C/N | SOC by depth | [`read_acn()`](https://edbertolima.github.io/apexr/reference/read_acn.md), [`soc_by_depth()`](https://edbertolima.github.io/apexr/reference/soc_by_depth.md) |
| N cycle | Denitrification P35 (rate factor) / P36 (daily upper limit), fertiliser dates and rates | NO3 leaching, N mineralisation (NMN), soil mineral N | `.ASA`, `.OUT` |
| Soil temperature | none calibratable | Daily T vs measurements | [`read_dhs()`](https://edbertolima.github.io/apexr/reference/read_dhs.md) |

## References

Doro, L., Wang, X., Ammann, C., De Antoni Migliorati, M., Grünwald, T.,
Klumpp, K., Loubet, B., Pattey, E., Wohlfahrt, G., Williams, J.R. and
Norfleet, M.L. (2021). Improving the simulation of soil temperature
within the EPIC model. *Environmental Modelling & Software* 144: 105140.

Izaurralde, R.C., Williams, J.R., McGill, W.B., Rosenberg, N.J. and
Quiroga Jakas, M.C. (2006). Simulating soil C dynamics with EPIC: model
description and testing against long-term data. *Ecological Modelling*
192: 362–384.

Monteith, J.L. (1977). Climate and the efficiency of crop production in
Britain. *Philosophical Transactions of the Royal Society of London B*
281: 277–294.

Steglich, E.M., Osorio, J., Doro, L., Jeong, J., et al. (2023).
*Agricultural Policy/Environmental eXtender Model, User’s Manual,
Version 1501*. Texas A&M AgriLife, Blackland Research and Extension
Center, Temple, TX.

Turek, M.E., Pullens, J.W.M., Meurer, K.H.E., Moura Lima, E.,
Mehdi-Schulz, B. and Holzkämper, A. (2025). Pedotransfer functions
versus model structure: what drives variance in agro-hydrological model
results? *European Journal of Soil Science* 76(2): e70088.
<doi:10.1111/ejss.70088>.

Williams, J.R., Jones, C.A. and Dyke, P.T. (1984). A modeling approach
to determining the relationship between erosion and soil productivity.
*Transactions of the ASAE* 27: 129–144.

Williams, J.R., Izaurralde, R.C., Williams, C. and Steglich, E.M.
(2023). *Agricultural Policy/Environmental eXtender Model, Theoretical
Documentation, Version 1501*. Blackland Research and Extension Center,
Temple, TX.
