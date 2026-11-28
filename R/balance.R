# Mass balances printed at the end of an APEX .OUT file ---------------------------------------------------------

# Role of each balance term (input / output / storage / check). Water, N and C from the APEX1501 OUT tables;
# descriptions from the APEX1501 User's Manual where available.
.balance_terms <- tibble::tribble(
  ~balance, ~var,   ~role,    ~description,
  "water", "PER",  "check",  "relative balance error",
  "water", "DF",   "check",  "balance difference",
  "water", "BSW",  "storage",  "beginning soil water",
  "water", "BSNO", "storage",  "beginning snow water",
  "water", "BRSV", "storage",  "beginning reservoir volume",
  "water", "BGWS", "storage",  "beginning groundwater storage",
  "water", "PCP",  "input",  "precipitation",
  "water", "WYLI", "input",  "water yield inflow",
  "water", "SSTI", "input",  "subsurface inflow",
  "water", "IRG",  "input",  "irrigation",
  "water", "QIN",  "input",  "inflow from the water table",
  "water", "RBK",  "input",  "back water from a reservoir",
  "water", "GWTR", "input",  "groundwater transfer",
  "water", "WYLO", "output", "water yield outflow",
  "water", "SSTO", "output", "subsurface outflow",
  "water", "ETSA", "output", "evapotranspiration",
  "water", "EVRT", "output", "evaporation (reservoir)",
  "water", "EVRS", "output", "evaporation (reservoir surface)",
  "water", "DPRK", "output", "percolation below the root zone",
  "water", "IRDL", "output", "irrigation delivery loss",
  "water", "RSIR", "output", "reservoir irrigation",
  "water", "WLIR", "output", "well irrigation",
  "water", "FSW",  "storage", "final soil water",
  "water", "FSNO", "storage", "final snow water",
  "water", "FRSV", "storage", "final reservoir volume",
  "water", "FGWS", "storage", "final groundwater storage",
  "water", "FSWL", "storage", "final soil water (lagoon)",
  "N", "PER",  "check",  "relative balance error",
  "N", "DF",   "check",  "balance difference",
  "N", "BTOT", "storage",  "beginning total N",
  "N", "YI",   "input",  "N with sediment inflow",
  "N", "QI",   "input",  "soluble N in surface runoff inflow",
  "N", "SSNI", "input",  "subsurface N inflow",
  "N", "RFN",  "input",  "N in rainfall",
  "N", "FIX",  "input",  "N fixation by legumes",
  "N", "FNMN", "input",  "nitrate N fertiliser",
  "N", "FNMA", "input",  "ammonium N fertiliser",
  "N", "FNO",  "input",  "organic N fertiliser",
  "N", "PSON", "input",  "point-source soluble N",
  "N", "YO",   "output", "N loss with sediment",
  "N", "QO",   "output", "soluble N loss in surface runoff",
  "N", "SSNO", "output", "subsurface N outflow",
  "N", "DPRK", "output", "nitrate leaching",
  "N", "YWN",  "output", "N loss in wind erosion",
  "N", "DNIT", "output", "denitrification",
  "N", "VOL",  "output", "volatilisation",
  "N", "BURN", "output", "N loss by burning",
  "N", "YLD",  "output", "N removed with yield",
  "N", "SNOU", "output", "N removed with manure",
  "N", "GWSN", "output", "N to groundwater storage",
  "N", "FTOT", "storage", "final total N",
  "C", "PER",  "check",  "relative balance error",
  "C", "DF",   "check",  "balance difference",
  "C", "BTOT", "storage",  "beginning total C",
  "C", "QI",   "input",  "C in surface runoff inflow",
  "C", "YI",   "input",  "C with sediment inflow",
  "C", "RSDC", "input",  "C added with crop residue",
  "C", "TFOC", "input",  "C added with organic fertiliser",
  "C", "QO",   "output", "C loss in surface runoff",
  "C", "YO",   "output", "C loss with sediment",
  "C", "YWN",  "output", "C loss in wind erosion",
  "C", "PRK",  "output", "C leaching",
  "C", "RSPC", "output", "C respired from residue and soil organic matter",
  "C", "BURN", "output", "C loss by burning",
  "C", "SCOU", "output", "C removed with manure",
  "C", "FTOT", "storage", "final total C",
  "P", "PER",  "check",  "relative balance error",
  "P", "DF",   "check",  "balance difference",
  "P", "BTOT", "storage",  "beginning total P",
  "P", "YI",   "input",  "P with sediment inflow",
  "P", "QI",   "input",  "soluble P in surface runoff inflow",
  "P", "FPML", "input",  "mineral P fertiliser",
  "P", "FPO",  "input",  "organic P fertiliser",
  "P", "PSOP", "input",  "point-source soluble P",
  "P", "YO",   "output", "P loss with sediment",
  "P", "QO",   "output", "soluble P loss in surface runoff",
  "P", "PRK",  "output", "P leaching",
  "P", "YWN",  "output", "P loss in wind erosion",
  "P", "YLD",  "output", "P removed with yield",
  "P", "SPOU", "output", "P removed with manure",
  "P", "FTOT", "storage", "final total P"
)

#' Read the water, N, C and P balances of an APEX `.OUT` file
#'
#' At the end of a run APEX prints, for every subarea and for the whole run, mass balances over the
#' simulation period: soil water (m3), N (kg), C (t) and P (kg). `read_balance()` reads them into one long
#' table and labels every term as input, output, storage or check value.
#'
#' The values are totals over the whole simulation period and the whole subarea area. Divide by the area
#' (`area_ha`) for per-hectare values (water: mm) and by the number of years for annual values.
#'
#' @param file Path to an `.OUT` file.
#' @param balance Balances to return: any of `"water"`, `"N"`, `"C"`, `"P"`.
#' @param area_ha Optional subarea area in ha (from the `.SUB` file). Adds `value_per_ha`:
#'   water in mm, N and P in kg/ha, C in t/ha.
#' @return Tibble with `balance`, `scope` (`"subarea"` or `"total"`), `subarea` (SA#), `id`, `var`, `value`,
#'   `unit`, `role` (`input`, `output`, `storage` for the beginning and final stocks, `check`, or `other`
#'   for further state variables such as pool sizes) and
#'   `description`; plus `value_per_ha` if `area_ha` is given.
#' @seealso [plot_balance()]
#' @examples
#' \dontrun{
#' wb <- read_balance("runs/site1/outputs/OUT/SITE1_1.OUT", balance = "water", area_ha = 1.5)
#' plot_balance(wb)
#' }
#' @export
read_balance <- function(file, balance = c("water", "N", "C", "P"), area_ha = NULL) {
  balance <- match.arg(balance, several.ok = TRUE)
  l <- readLines(file, warn = FALSE)
  hdr_re <- "^\\s+((TOTAL |SOIL )?(WATER|N|C|P)) BALANCE\\s*\\(?([A-Za-z0-9]*)\\)?"
  heads <- grep(hdr_re, l)
  if (!length(heads)) return(tibble::tibble())
  pair_re <- "([A-Z][A-Z0-9]*)\\s*=\\s*([-+]?[0-9]*\\.?[0-9]+(?:[Ee][-+]?[0-9]+)?)"
  out <- lapply(heads, function(h) {
    m <- regmatches(l[h], regexec(hdr_re, l[h]))[[1]]
    bal <- c(WATER = "water", N = "N", C = "C", P = "P")[[m[4]]]
    if (!bal %in% balance) return(NULL)
    scope <- if (startsWith(m[2], "TOTAL")) "total" else "subarea"
    sa <- suppressWarnings(as.integer(sub(".*SA#=\\s*(\\d+).*", "\\1", l[h])))
    id <- suppressWarnings(as.integer(sub(".*ID=\\s*(\\d+).*", "\\1", l[h])))
    if (!grepl("SA#=", l[h])) sa <- id <- NA_integer_
    body <- character()
    i <- h + 1
    while (i <= length(l) && nzchar(trimws(l[i])) && grepl("=", l[i]) && !grepl(hdr_re, l[i]) && !grepl("BALANCE", l[i])) {
      body <- c(body, l[i]); i <- i + 1
    }
    pm <- regmatches(body, gregexpr(pair_re, body, perl = TRUE))
    pairs <- unlist(pm)
    if (!length(pairs)) return(NULL)
    tibble::tibble(balance = bal, scope = scope, subarea = sa, id = id,
                   var = sub("\\s*=.*", "", pairs), value = as.numeric(sub(".*=\\s*", "", pairs)),
                   unit = if (nzchar(m[5])) m[5] else c(water = "m3", N = "kg", C = "t", P = "kg")[[bal]])
  })
  res <- dplyr::bind_rows(out)
  if (!nrow(res)) return(res)
  res <- dplyr::left_join(res, .balance_terms, by = c("balance", "var")) |>
    dplyr::mutate(role = dplyr::coalesce(.data$role, "other"))
  if (!is.null(area_ha)) {
    res$value_per_ha <- ifelse(res$balance == "water", res$value / (10 * area_ha), res$value / area_ha)
  }
  res
}

#' Plot an APEX mass balance as input and output bars
#'
#' Draws, for each subarea (or other group), one bar with the inputs and one with the outputs of a balance
#' from [read_balance()], as shares of the total input. By default only fluxes are shown; the beginning and
#' final stocks (soil water, total soil N or C), which are often much larger than the fluxes, are added with
#' `storage = TRUE`. Terms below `min_share`, and any beyond the eight largest, are combined into "other
#' terms". The balance error printed by APEX (`DF`, `PER`) is shown above the output bar.
#'
#' @param bal Output of [read_balance()] (one balance, or use `balance` to choose).
#' @param balance Which balance to plot when `bal` holds several.
#' @param group Column that identifies the bars to compare (default `id`, the subarea ID). Any extra column
#'   you add, such as a site or treatment name, can be used.
#' @param min_share Terms below this share of the total input are combined into "other terms".
#' @param storage Include the beginning stocks as inputs and the final stocks as outputs.
#' @return A ggplot object.
#' @seealso [read_balance()]
#' @examples
#' \dontrun{
#' bal <- read_balance("SITE1_1.OUT", balance = "water")
#' plot_balance(bal)
#' }
#' @export
plot_balance <- function(bal, balance = NULL, group = "id", min_share = 0.01, storage = FALSE) {
  if (is.null(balance)) balance <- unique(bal$balance)[1]
  b <- bal[bal$balance == balance & bal$scope == "subarea", , drop = FALSE]
  if (!nrow(b)) stop("no subarea rows for balance '", balance, "'", call. = FALSE)
  b$grp <- as.character(b[[group]])
  chk <- b[b$role == "check", c("grp", "var", "value")] |>
    tidyr::pivot_wider(names_from = "var", values_from = "value")
  if (storage) b$role[b$role == "storage"] <- ifelse(substr(b$var[b$role == "storage"], 1, 1) == "B", "input", "output")
  io <- b[b$role %in% c("input", "output") & b$value > 0, , drop = FALSE] |>
    dplyr::group_by(.data$grp) |>
    dplyr::mutate(share = .data$value / sum(.data$value[.data$role == "input"])) |>
    dplyr::ungroup() |>
    dplyr::mutate(term = ifelse(.data$share < min_share, "other terms", paste0(.data$var, ": ", .data$description))) |>
    dplyr::group_by(.data$grp, .data$role, .data$term) |>
    dplyr::summarise(share = sum(.data$share), .groups = "drop") |>
    dplyr::mutate(side = factor(ifelse(.data$role == "input", "Inputs", "Outputs"), c("Inputs", "Outputs")))
  rk <- io[io$term != "other terms", ] |> dplyr::group_by(.data$term) |> dplyr::summarise(s = max(.data$share)) |> dplyr::arrange(dplyr::desc(.data$s))
  terms <- utils::head(rk$term, 8)
  io$term[!io$term %in% terms] <- "other terms"
  io <- io |> dplyr::group_by(.data$grp, .data$role, .data$side, .data$term) |> dplyr::summarise(share = sum(.data$share), .groups = "drop")
  cols <- c(stats::setNames(.apexr_pal[seq_along(terms)], terms), "other terms" = "#b9b9b5")
  io$term <- factor(io$term, c(terms, "other terms"))
  lab <- if (nrow(chk)) dplyr::mutate(chk, txt = sprintf("DF = %.3g, PER = %.2g", .data$DF, .data$PER), side = factor("Outputs", c("Inputs", "Outputs"))) else NULL
  p <- ggplot2::ggplot(io, ggplot2::aes(.data$side, .data$share, fill = .data$term)) +
    ggplot2::geom_col(width = 0.7, colour = "white", linewidth = 0.5) +
    ggplot2::geom_text(ggplot2::aes(label = ifelse(.data$share >= 0.05, sprintf("%.0f%%", 100 * .data$share), "")),
                       position = ggplot2::position_stack(vjust = 0.5), colour = "white", size = 3.2) +
    ggplot2::facet_wrap(ggplot2::vars(.data$grp)) +
    ggplot2::scale_fill_manual(values = cols, name = NULL) +
    ggplot2::scale_y_continuous(labels = function(x) paste0(round(100 * x), "%"), expand = ggplot2::expansion(mult = c(0, 0.08))) +
    ggplot2::labs(x = NULL, y = "Share of total input",
                  title = paste(c(water = "Soil water", N = "Nitrogen", C = "Carbon", P = "Phosphorus")[[balance]], "balance over the simulation")) +
    apexr_theme()
  if (!is.null(lab)) p <- p + ggplot2::geom_text(data = lab, ggplot2::aes(.data$side, 1.04, label = .data$txt), inherit.aes = FALSE, size = 3, colour = "#666666")
  p
}
