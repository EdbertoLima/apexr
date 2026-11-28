#' Load a parameter sample into an APEX project object
#'
#' Fills every field of `apex$globalInputs$sample_matrices` that the run engine
#' reads. Parameter groups that are not part of the sample are set to empty
#' tibbles, so they never break a run (and APEXCONT parameters are no longer
#' silently ignored).
#'
#' @param apex An [apexr_editor] object.
#' @param PARMS Output of [format_apex_parameter()]; one row per model run.
#' @param blocks Optional data frame with a `block` column, one row per run.
#' @param cc Optional character vector of climate-projection files (inside the
#'   zip given to `apex$set_cc_projections()`), one per run.
#' @return `apex`, invisibly.
#' @export
set_samples <- function(apex, PARMS, blocks = NULL, cc = NULL) {
  sm <- apex$globalInputs$sample_matrices
  X  <- PARMS$values
  if (!is.null(cc)) X$ccprojection <- cc
  sm$sampling_object$X <- X
  sm$definition    <- PARMS$definition
  sm$ParmcomParams <- extract_ranges(PARMS, "PARM1501")
  sm$apexcontParms <- extract_ranges(PARMS, "APEXCONT")
  sm$soilcomParms  <- extract_ranges(PARMS, "SOILCOM")
  sm$cropcomParms  <- extract_ranges(PARMS, "CROPCOM")
  sm$ccprojection  <- if (is.null(cc)) tibble::tibble() else tibble::tibble(ccprojection = cc)
  sm$block         <- if (is.null(blocks)) tibble::tibble() else dplyr::select(blocks, "block")
  apex$globalInputs$sample_matrices <- sm
  invisible(apex)
}

#' Read an APEX annual crop file (`.ACY`)
#'
#' @param file Path to an `.ACY` output file.
#' @return A tibble with one row per subarea, year and crop
#'   (`SA#`, `ID`, `YR`, `YR#`, `CPNM`, `YLDG`, `YLDF`, `BIOM`, stresses, ...).
#' @export
read_acy <- function(file) {
  lines <- readr::read_lines(file)
  hdr <- grep("^\\s*SA#", lines)[1]
  if (is.na(hdr)) stop("No ACY header found in ", file, call. = FALSE)
  readr::read_table(I(lines[hdr:length(lines)]), show_col_types = FALSE)
}

#' Run index of an output file written by `RunAPEX(save_outputs = TRUE)`
#'
#' Output files are named `<ASTN>_<run index>.<EXT>`; the run index is the row
#' of the parameter sample that produced them.
#' @param files Output file paths.
#' @export
run_index <- function(files) {
  as.integer(stringr::str_extract(basename(files), "(?<=_)\\d+(?=\\.[A-Za-z0-9]+$)"))
}

#' Benchmark efficiency (skill score against a benchmark)
#'
#' Generalisation of the Nash-Sutcliffe efficiency in which the observed mean
#' is replaced by any benchmark prediction (Schaefli & Gupta 2007; Coderre et
#' al. 2026, Water Resources Research, doi:10.1029/2026WR043517):
#' `BME = 1 - sum((obs - sim)^2) / sum((obs - bench)^2)`.
#' With `bench = mean(obs)` this is the NSE. Evaluate a model against an
#' ensemble of benchmarks and report the lowest BME; BME <= 0 means the model
#' does not beat that simple benchmark.
#'
#' @param obs,sim Observed and simulated values.
#' @param bench Benchmark predictions (same length) or a single value.
#' @param na.rm Drop pairs with missing values.
#' @return Numeric scalar.
#' @examples
#' obs <- c(4, 6, 8, 10); sim <- c(4.5, 5.5, 8.5, 9.5)
#' benchmark_efficiency(obs, sim, mean(obs))   # = NSE
#' benchmark_efficiency(obs, sim, c(5, 5, 9, 9))
#' @export
benchmark_efficiency <- function(obs, sim, bench, na.rm = TRUE) {
  if (length(bench) == 1L) bench <- rep(bench, length(obs))
  stopifnot(length(obs) == length(sim), length(obs) == length(bench))
  ok <- if (na.rm) stats::complete.cases(obs, sim, bench) else rep(TRUE, length(obs))
  den <- sum((obs[ok] - bench[ok])^2)
  if (den == 0) return(NA_real_)
  1 - sum((obs[ok] - sim[ok])^2) / den
}

#' Read an APEX annual soil carbon/nitrogen file (`.ACN`)
#'
#' The `.ACN` file prints, for each year (31 Dec), one table per subarea with
#' soil-layer rows such as `DEPTH(m)`, `BD 33KPA(t/m3)`, `WOC(kg/ha)` (organic C),
#' `WON(kg/ha)`, `WHSC`/`WHPC` (slow/passive humus C), `WBMC` (microbial C).
#'
#' @param file Path to an `.ACN` file.
#' @param years Optional integer vector: only parse these years (much faster).
#' @param variables Optional row names to keep, e.g. `c("WOC(kg/ha)", "BD 33KPA(t/m3)")`.
#' @return Long tibble: `YR`, `SA`, `layer` (1..n), `depth` (bottom, m),
#'   `variable`, `value`. Profile totals (`TOT` column) are dropped.
#' @seealso [soc_by_depth()]
#' @export
read_acn <- function(file, years = NULL, variables = NULL) {
  l <- readLines(file, warn = FALSE)
  starts <- grep("^\\s+\\d{4}\\s+12\\s+31\\s*$", l)
  if (!length(starts)) return(tibble::tibble(YR = integer(), SA = integer(), layer = integer(),
                                             depth = numeric(), variable = character(), value = numeric()))
  ends <- c(starts[-1] - 1L, length(l))
  yrs <- as.integer(sub("^\\s+(\\d{4}).*$", "\\1", l[starts]))
  keep <- if (is.null(years)) rep(TRUE, length(starts)) else yrs %in% years
  row_re <- "^\\s*([A-Z][A-Z0-9 ]*\\([^)]*\\))(.*)$"
  out <- vector("list", length(starts))
  for (k in which(keep)) {
    blk <- l[starts[k]:ends[k]]
    dl <- grep("^\\s*DEPTH\\(m\\)", blk)[1]
    if (is.na(dl)) next
    sa <- suppressWarnings(as.integer(sub(".*SA#=\\s*(\\d+).*", "\\1", blk[grep("SA#=", blk)[1]])))
    depth <- as.numeric(strsplit(trimws(sub("DEPTH\\(m\\)", "", blk[dl])), "\\s+")[[1]])
    n <- length(depth)
    rows <- blk[(dl + 1L):length(blk)]
    rows <- rows[grepl(row_re, rows)]
    nm <- trimws(sub(row_re, "\\1", rows))
    if (!is.null(variables)) { sel <- nm %in% variables; rows <- rows[sel]; nm <- nm[sel] }
    if (!length(rows)) next
    vals <- lapply(strsplit(trimws(sub(row_re, "\\2", rows)), "\\s+"), function(v) suppressWarnings(as.numeric(v)))
    ok <- lengths(vals) >= n
    if (!any(ok)) next
    m <- do.call(rbind, lapply(vals[ok], `[`, seq_len(n)))
    out[[k]] <- data.frame(YR = yrs[k], SA = sa, layer = rep(seq_len(n), each = sum(ok)),
                           depth = rep(depth, each = sum(ok)), variable = rep(nm[ok], times = n),
                           value = as.vector(m), stringsAsFactors = FALSE)
  }
  res <- do.call(rbind, out[!vapply(out, is.null, logical(1))])
  if (is.null(res)) res <- data.frame(YR = integer(), SA = integer(), layer = integer(), depth = numeric(),
                                      variable = character(), value = numeric())
  res <- res[order(res$YR, match(res$variable, unique(res$variable)), res$layer), ]
  tibble::as_tibble(res)
}

#' Organic-carbon concentration (\%) of depth intervals from an `.ACN` table
#'
#' Mass-weighted SOC (\%) per year for the requested depth intervals, using the
#' simulated layer organic C (`WOC(kg/ha)`) and bulk density (`BD 33KPA(t/m3)`).
#' Layers are assigned to an interval by overlap (fractional).
#' @param acn Output of [read_acn()].
#' @param breaks Interval boundaries in metres, e.g. `c(0, 0.125, 0.325, 0.525)`.
#' @return Tibble `YR`, `top`, `bottom`, `SOC_pct`, `SOC_t_ha`.
#' @export
soc_by_depth <- function(acn, breaks) {
  w <- acn |>
    dplyr::filter(.data$variable %in% c("WOC(kg/ha)", "BD 33KPA(t/m3)")) |>
    dplyr::select("YR", "layer", "depth", "variable", "value") |>
    tidyr::pivot_wider(names_from = "variable", values_from = "value") |>
    dplyr::rename(WOC = "WOC(kg/ha)", BD = "BD 33KPA(t/m3)") |>
    dplyr::group_by(.data$YR) |> dplyr::arrange(.data$layer, .by_group = TRUE) |>
    dplyr::mutate(top = dplyr::lag(.data$depth, default = 0)) |> dplyr::ungroup()
  purrr::map_dfr(seq_len(length(breaks) - 1), function(i) {
    a <- breaks[i]; b <- breaks[i + 1]
    w |> dplyr::mutate(f = pmax(0, pmin(.data$depth, b) - pmax(.data$top, a)) / (.data$depth - .data$top)) |>
      dplyr::group_by(.data$YR) |>
      dplyr::summarise(C_kg = sum(.data$WOC * .data$f),
                       soil_kg = sum(.data$BD * (.data$depth - .data$top) * .data$f * 1e7), .groups = "drop") |>
      dplyr::mutate(top = a, bottom = b,          # after summarise: `top` must not shadow the layer tops
                    SOC_pct = 100 * .data$C_kg / .data$soil_kg, SOC_t_ha = .data$C_kg / 1000) |>
      dplyr::select("YR", "top", "bottom", "SOC_pct", "SOC_t_ha")
  })
}

#' Read an APEX daily soil hydrology file (`.DHS`)
#'
#' The `.DHS` file (print code 42) has one row per day with water-balance terms and, per soil
#' sublayer `k`, the bottom depth `Zk` (m), stored water `SWk` (mm) and temperature `Tk` (C),
#' among other per-layer arrays. Daily files are large; use `dates` to keep only the days needed.
#'
#' @param file Path to a `.DHS` file.
#' @param dates Optional `Date` vector: only these days are parsed.
#' @param layers Logical; if `TRUE` (default) return one row per day and layer with
#'   `z_top`, `z_bottom` (m), `sw_mm`, `theta` (m3/m3) and `tsoil` (C). If `FALSE`, return the
#'   wide daily table as printed (plus `date`).
#' @return A tibble.
#' @export
read_dhs <- function(file, dates = NULL, layers = TRUE) {
  l <- readLines(file, warn = FALSE)
  h <- grep("^\\s+Y\\s+M\\s+D\\s", l)[1]
  if (is.na(h)) stop("no header line found in ", file, call. = FALSE)
  nm <- strsplit(trimws(l[h]), "\\s+")[[1]]
  body <- l[(h + 1L):length(l)]
  body <- body[nchar(trimws(body)) > 0]
  if (!is.null(dates)) {
    keys <- sprintf("%4d%4d%4d", as.integer(format(dates, "%Y")), as.integer(format(dates, "%m")),
                    as.integer(format(dates, "%d")))
    body <- body[substr(body, 2, 13) %in% keys]
  }
  if (!length(body)) {
    return(if (layers) tibble::tibble(date = as.Date(character()), layer = integer(), z_top = numeric(),
                                      z_bottom = numeric(), sw_mm = numeric(), theta = numeric(), tsoil = numeric())
           else tibble::tibble())
  }
  w <- c(5L, 4L, 4L, rep(12L, length(nm) - 3L))
  ends <- cumsum(w); starts <- ends - w + 1L
  m <- vapply(seq_along(nm), function(j) as.numeric(substr(body, starts[j], ends[j])), numeric(length(body)))
  if (is.null(dim(m))) m <- matrix(m, nrow = 1L)
  colnames(m) <- nm
  d <- tibble::as_tibble(m)
  d$date <- as.Date(sprintf("%04d-%02d-%02d", as.integer(d$Y), as.integer(d$M), as.integer(d$D)))
  if (!layers) return(d)
  nl <- sum(grepl("^Z\\d+$", nm))
  Z <- as.matrix(d[, paste0("Z", seq_len(nl))]); SW <- as.matrix(d[, paste0("SW", seq_len(nl))])
  TT <- if (all(paste0("T", seq_len(nl)) %in% nm)) as.matrix(d[, paste0("T", seq_len(nl))]) else Z * NA_real_
  top <- cbind(0, Z[, -nl, drop = FALSE])
  tibble::tibble(date = rep(d$date, times = nl), layer = rep(seq_len(nl), each = nrow(d)),
                 z_top = as.vector(top), z_bottom = as.vector(Z), sw_mm = as.vector(SW),
                 theta = as.vector(SW) / (as.vector(Z - top) * 1000), tsoil = as.vector(TT)) |>
    dplyr::arrange(.data$date, .data$layer)
}
