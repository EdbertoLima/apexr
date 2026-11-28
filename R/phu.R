# Heat units -----------------------------------------------------------------------------------------------------

#' Heat units for APEX planting operations
#'
#' APEX needs the potential heat units to maturity (`PHU`, `OPV1` of the planting operation in the `.OPC`
#' file). If `PHU` is larger than the heat units actually available between sowing and harvest, the crop is
#' harvested immature and its harvest index stays low, which no crop parameter can correct.
#'
#' `compute_phu()` sums daily heat units the way APEX accumulates them (Theoretical Documentation Eq. 2.8.1;
#' subroutine `CGROW`): \eqn{HU = \max(0, (T_{max} + T_{min})/2 - T_{BS})}, not capped at the optimum
#' temperature, from the day after sowing to the harvest date. `check_phu()` compares the `PHU` in your
#' schedule with the available heat units.
#'
#' @param weather Daily weather with columns `YEAR`, `MONTH`, `DAY`, `TMAX`, `TMIN` (as from [read_DLY()]),
#'   or a path to a `.DLY` file.
#' @param sow,harvest Sowing and harvest dates (vectors of equal length).
#' @param tbs Base temperature of the crop (°C; `TBS` in `CROPCOM.DAT`), one value or one per date.
#' @return `compute_phu()`: numeric vector of heat units.
#' @examples
#' w <- data.frame(YEAR = 2020, MONTH = 4, DAY = 1:30, TMAX = 20, TMIN = 8)
#' compute_phu(w, sow = as.Date("2020-04-01"), harvest = as.Date("2020-04-30"), tbs = 6)   # 29 days x 8 = 232
#' @export
compute_phu <- function(weather, sow, harvest, tbs) {
  w <- .as_weather(weather)
  sow <- as.Date(sow); harvest <- as.Date(harvest)
  tbs <- rep_len(tbs, length(sow))
  vapply(seq_along(sow), function(i) {
    k <- w$date > sow[i] & w$date <= harvest[i]
    sum(pmax(0, w$Tm[k] - tbs[i]))
  }, numeric(1))
}

#' @rdname compute_phu
#' @param plantings Data frame with one row per planting and columns `crop`, `sow`, `harvest`, `phu` (the
#'   value in your `.OPC` file) and `tbs`.
#' @return `check_phu()`: `plantings` with `hu_available` and `ratio` (= `hu_available / phu`). A ratio
#'   clearly below 1 means the crop cannot reach maturity by the harvest date.
#' @export
check_phu <- function(plantings, weather) {
  p <- tibble::as_tibble(plantings)
  p$hu_available <- round(compute_phu(weather, p$sow, p$harvest, p$tbs))
  p$ratio <- round(p$hu_available / p$phu, 2)
  p
}

.as_weather <- function(weather) {
  if (is.character(weather)) {
    w <- utils::read.table(weather)[, 1:6]
    names(w) <- c("YEAR", "MONTH", "DAY", "SRAD", "TMAX", "TMIN")
  } else w <- as.data.frame(weather)
  w$date <- as.Date(sprintf("%04d-%02d-%02d", as.integer(w$YEAR), as.integer(w$MONTH), as.integer(w$DAY)))
  w$Tm <- (as.numeric(w$TMAX) + as.numeric(w$TMIN)) / 2
  w[order(w$date), ]
}
