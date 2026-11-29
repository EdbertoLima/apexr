#' Plausibility rules for an APEX run
#'
#' Default thresholds used by [check_plausibility()]. They follow the rule set of SWAT Check
#' (White et al., 2014), which screens a model run for an implausible water partition, nitrogen
#' cycle, nitrogen losses and crop stress, adapted to a field-scale APEX run. Where the SWAT Check
#' message text and its code disagree, the code value is used. Edit the table to set your own limits.
#'
#' @return A tibble with one row per indicator: `group`, `indicator`, `unit`, `lower`, `upper`
#'   (`NA` = no limit) and `hint` (inputs or parameters to look at when the indicator is out of range).
#' @references White, M.J., Harmel, R.D., Arnold, J.G. and Williams, J.R. (2014). SWAT Check: a
#'   screening tool to assist users in the identification of potential model application problems.
#'   *Journal of Environmental Quality* 43: 208-214. doi:10.2134/jeq2012.0039.
#' @seealso [check_plausibility()]
#' @export
plausibility_rules <- function() {
  tibble::tribble(
    ~group,     ~indicator,                                   ~unit,      ~lower, ~upper, ~hint,
    "Water",    "ET / precipitation",                          "-",        NA,     1,      "ET above rainfall needs irrigation; check PET method and weather",
    "Water",    "Water yield / expected (0.26 x precipitation)", "-",      0.5,    1.5,    "PET method, soil water capacity (FC, WP), rooting depth",
    "Water",    "Surface runoff / expected from CN",           "-",        0.5,    1.5,    "curve number (CN2, PARM CN options), slope; a basin rule, often low for flat fields",
    "Water",    "Lateral flow / percolation",                  "-",        NA,     1,      "saturated conductivity, slope length, layer depths",
    "Nitrogen", "Denitrification / fertiliser N",              "-",        0.01,   0.40,   "denitrification parameters, waterlogging, soil carbon",
    "Nitrogen", "Volatilisation / fertiliser N",               "-",        0.001,  0.38,   "fertiliser type and incorporation depth",
    "Nitrogen", "Organic N change over the run",               "-",        -0.5,   0.5,    "initial soil organic N/C, decomposition (PARM 70, 52), residue inputs",
    "Nitrogen", "N removed with yield / fertiliser N",         "-",        0.5,    NA,     "crop N parameters, fertiliser rates and units",
    "N losses", "Total N losses / fertiliser N",               "-",        0.10,   0.40,   "runoff, leaching and erosion terms below",
    "N losses", "Nitrate in surface runoff",                   "kg/ha/yr", 0.15,   4.7,    "PARM 14 (nitrate concentration in runoff relative to percolate), runoff amount",
    "N losses", "Organic N with sediment",                     "kg/ha/yr", 0.3,    33,     "erosion (USLE factors, slope, cover)",
    "N losses", "Runoff N solubility ratio",                   "-",        0.10,   0.85,   "PARM 14 vs erosion: share of dissolved N in runoff N",
    "N losses", "Nitrate leaching",                            "kg/ha/yr", NA,     50,     "percolation, N surplus",
    "N losses", "Nitrate leaching / fertiliser N",             "-",        0.21,   0.38,   "percolation, N surplus; often lower in dry climates",
    "Plant",    "Water-stress days per year",                  "d/yr",     NA,     80,     "soil water capacity, rooting depth, PET",
    "Plant",    "N-stress days per year",                      "d/yr",     1,      60,     "fertiliser N, mineralisation",
    "Plant",    "P-stress days per year",                      "d/yr",     1,      60,     "P inputs; 0 is expected if P is not limiting"
  )
}

#' Plausibility check of an APEX run (SWAT Check rules)
#'
#' Screens a finished run for an implausible water partition, nitrogen cycle, nitrogen losses and
#' crop stress, using the rules of [plausibility_rules()]. Indicators are long-term annual means over
#' the whole run. Intended for field-scale runs; with several subareas, the N balance is summed over
#' subareas and the daily water terms come from the first subarea of the `.SAD` file.
#'
#' The water indicators need the daily crop file (`.SAD`: `PRCP`, `ET`, `Q`, `SSF`, `PRK`, `CN`), the
#' stress indicators the annual crop file (`.ACY`); indicators whose input is missing are returned with
#' `status = "not checked"`. The expected water yield and surface runoff follow the rules of thumb in
#' SWAT Check: water yield = 0.26 x precipitation, and surface runoff = (0.0129 CN - 0.2857) x water yield.
#' Water yield here is runoff + lateral flow + percolation.
#'
#' @param out_file Path to the `.OUT` file (with the N balance tables; PRNT must print them).
#' @param sad `.SAD` file path or a data frame from [read_sad()] (`growing_only = FALSE`). Optional.
#' @param acy `.ACY` file path or a data frame from [read_acy()]. Optional.
#' @param area_ha Area in ha. Default: `SUM WSA` read from `out_file`.
#' @param n_years Number of simulated years. Default: from `sad` (calendar years), else from `acy`.
#' @param rules Thresholds, as returned by [plausibility_rules()].
#' @return A tibble: `group`, `indicator`, `value`, `unit`, `lower`, `upper`, `status`
#'   (`"ok"`, `"low"`, `"high"`, `"not checked"`) and `hint`. The attribute `"context"` holds the
#'   annual water and fertiliser totals the ratios are based on.
#' @references White, M.J., Harmel, R.D., Arnold, J.G. and Williams, J.R. (2014). SWAT Check: a
#'   screening tool to assist users in the identification of potential model application problems.
#'   *Journal of Environmental Quality* 43: 208-214. doi:10.2134/jeq2012.0039.
#' @seealso [plausibility_rules()], [read_balance()], [plot_balance()]
#' @examples
#' \dontrun{
#' chk <- check_plausibility("outputs/OUT/HOLLITS_1.OUT", sad = "outputs/SAD/HOLLITS_1.SAD",
#'                           acy = "outputs/ACY/HOLLITS_1.ACY")
#' dplyr::filter(chk, status %in% c("low", "high"))
#' }
#' @export
check_plausibility <- function(out_file, sad = NULL, acy = NULL, area_ha = NULL, n_years = NULL,
                               rules = plausibility_rules()) {
  if (is.null(area_ha)) {
    l <- grep("SUM WSA =", readLines(out_file, warn = FALSE), value = TRUE)[1]
    area_ha <- suppressWarnings(as.numeric(sub(".*SUM WSA =\\s+([0-9.Ee+-]+).*", "\\1", l)))
    if (is.na(area_ha)) stop("no 'SUM WSA' in ", out_file, "; give `area_ha`", call. = FALSE)
  }
  if (is.character(sad)) sad <- read_sad(sad, growing_only = FALSE)
  if (is.character(acy)) acy <- read_acy(acy)
  if (!is.null(sad)) {
    sad <- sad[sad$SA == sad$SA[1], , drop = FALSE]
    sad <- sad[!duplicated(sad$date), , drop = FALSE]                  # one row per day (several crops)
  }
  if (is.null(n_years)) {
    n_years <- if (!is.null(sad)) length(unique(format(sad$date, "%Y"))) else if (!is.null(acy)) length(unique(acy$YR)) else
      stop("give `n_years`, `sad` or `acy`", call. = FALSE)
  }

  nb <- read_balance(out_file, balance = "N")
  nb <- nb[nb$scope == "subarea", , drop = FALSE]
  if (!nrow(nb)) stop("no N balance table in ", out_file, call. = FALSE)
  nsum <- tapply(nb$value, nb$var, sum)
  n <- function(v) if (v %in% names(nsum)) unname(nsum[[v]]) / area_ha / n_years else 0   # kg/ha/yr
  fert <- n("FNMN") + n("FNMA") + n("FNO")
  ratio <- function(a, b) if (is.finite(b) && b > 0) a / b else NA_real_

  w <- c(P = NA, ET = NA, Q = NA, SSF = NA, PRK = NA, CN = NA)
  if (!is.null(sad) && all(c("PRCP", "ET", "Q", "SSF", "PRK") %in% names(sad))) {
    w[c("P", "ET", "Q", "SSF", "PRK")] <- c(sum(sad$PRCP), sum(sad$ET), sum(sad$Q), sum(sad$SSF), sum(sad$PRK)) / n_years
    if ("CN" %in% names(sad)) w[["CN"]] <- mean(sad$CN[sad$CN > 0])
  }
  wyld <- w[["Q"]] + w[["SSF"]] + w[["PRK"]]
  stress <- if (!is.null(acy)) {
    s <- function(v) if (v %in% names(acy)) sum(acy[[v]]) / length(unique(acy$YR)) else NA_real_
    c(WS = s("WS"), NS = s("NS"), PS = s("PS"))
  } else c(WS = NA, NS = NA, PS = NA)
  btot <- if ("BTOT" %in% names(nsum)) nsum[["BTOT"]] else NA_real_
  ftot <- if ("FTOT" %in% names(nsum)) nsum[["FTOT"]] else NA_real_

  value <- c(
    "ET / precipitation"                              = ratio(w[["ET"]], w[["P"]]),
    "Water yield / expected (0.26 x precipitation)"   = ratio(wyld, 0.26 * w[["P"]]),
    "Surface runoff / expected from CN"               = ratio(w[["Q"]], (0.0129 * w[["CN"]] - 0.2857) * 0.26 * w[["P"]]),
    "Lateral flow / percolation"                      = ratio(w[["SSF"]], w[["PRK"]]),
    "Denitrification / fertiliser N"                  = ratio(n("DNIT"), fert),
    "Volatilisation / fertiliser N"                   = ratio(n("VOL"), fert),
    "Organic N change over the run"                   = ratio(ftot, btot) - 1,
    "N removed with yield / fertiliser N"             = ratio(n("YLD"), fert),
    "Total N losses / fertiliser N"                   = ratio(n("QO") + n("YO") + n("DPRK") + n("SSNO"), fert),
    "Nitrate in surface runoff"                       = n("QO"),
    "Organic N with sediment"                         = n("YO"),
    "Runoff N solubility ratio"                       = ratio(n("QO"), n("QO") + n("YO")),
    "Nitrate leaching"                                = n("DPRK"),
    "Nitrate leaching / fertiliser N"                 = ratio(n("DPRK"), fert),
    "Water-stress days per year"                      = stress[["WS"]],
    "N-stress days per year"                          = stress[["NS"]],
    "P-stress days per year"                          = stress[["PS"]])

  out <- dplyr::left_join(rules, tibble::tibble(indicator = names(value), value = unname(value)), by = "indicator")
  out$status <- dplyr::case_when(is.na(out$value) ~ "not checked",
                                 !is.na(out$lower) & out$value < out$lower ~ "low",
                                 !is.na(out$upper) & out$value > out$upper ~ "high",
                                 TRUE ~ "ok")
  out <- dplyr::relocate(out, "value", .after = "indicator")
  out <- dplyr::relocate(out, "status", .after = "upper")
  attr(out, "context") <- c(area_ha = area_ha, n_years = n_years, precip_mm = w[["P"]], et_mm = w[["ET"]],
                            runoff_mm = w[["Q"]], lateral_mm = w[["SSF"]], percolation_mm = w[["PRK"]],
                            mean_cn = w[["CN"]], fertiliser_n_kg_ha = fert)
  out
}
