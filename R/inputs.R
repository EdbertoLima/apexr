# Helpers for preparing inputs: soil matrices and operation-schedule lines -----------------------------------------

#' Build a soil parameter matrix from measured layer values (and back)
#'
#' Measured soil profiles differ between plots, and each plot should keep its own values. apexr sets them
#' per run as fixed `SOILCOM` changes: one column per variable and layer, named
#' `"<VAR>_LAYER<k>::<VAR> | SOILCOM | change = absval | LAYER == 'LAYER_<k>'"`, one row per plot. Bind
#' this matrix to a parameter sample and load it with [set_samples()].
#'
#' `soil_matrix()` turns a long table (one row per plot, layer and variable) into that matrix;
#' `soil_profile()` turns a matrix back into a long table, for checks and plots.
#'
#' @param data Long table with an ID column (`id`), `layer` (1 = top), `variable` (APEX `.SOL` names such as
#'   `Z` depth to the layer bottom in m, `BD`, `UW` wilting point, `FC` field capacity, `SAN`, `SIL`, `WOC`,
#'   `PH`, `SATC`) and `value`.
#' @param id Name of the column that identifies a plot (one row per plot in the result).
#' @return `soil_matrix()`: wide tibble, `id` column plus one column per variable and layer.
#' @seealso [set_samples()], [format_apex_parameter()]
#' @examples
#' long <- data.frame(block = rep(c("A", "B"), each = 4), layer = rep(1:2, 4),
#'                    variable = rep(c("FC", "FC", "WOC", "WOC"), 2),
#'                    value = c(0.30, 0.28, 1.4, 0.9, 0.31, 0.29, 1.5, 1.0))
#' m <- soil_matrix(long, id = "block")
#' names(m)
#' soil_profile(m, id = "block")
#' @export
soil_matrix <- function(data, id = "block") {
  d <- as.data.frame(data)
  d$col <- sprintf("%s_LAYER%d::%s | SOILCOM | change = absval | LAYER == 'LAYER_%d'",
                   d$variable, as.integer(d$layer), d$variable, as.integer(d$layer))
  ord <- unique(d$col[order(match(d$variable, unique(d$variable)), d$layer)])
  w <- tidyr::pivot_wider(d[, c(id, "col", "value")], names_from = "col", values_from = "value")
  w[, c(id, ord)]
}

#' @rdname soil_matrix
#' @param matrix A soil matrix as built by `soil_matrix()` (other columns are kept as identifiers).
#' @return `soil_profile()`: long tibble with the identifier columns, `variable`, `layer` and `value`.
#' @export
soil_profile <- function(matrix, id = "block") {
  m <- as.data.frame(matrix, check.names = FALSE)
  soil_cols <- grep("_LAYER[0-9]+::", names(m), value = TRUE)
  long <- tidyr::pivot_longer(m, dplyr::all_of(soil_cols), names_to = "col", values_to = "value")
  long$variable <- sub("_LAYER.*", "", long$col)
  long$layer <- as.integer(sub(".*_LAYER([0-9]+)::.*", "\\1", long$col))
  long$col <- NULL
  long
}

#' Format one operation line of an APEX `.OPC` schedule
#'
#' `.OPC` files are fixed-width. Each operation line holds the year of the rotation (1 = first simulated
#' year), month and day, the operation code (from `TILLCOM.DAT`), the machine, crop and fertiliser IDs, and
#' seven operation values `OPV1`–`OPV7`. Their meaning depends on the operation: for planting, `OPV1` is the
#' heat units to maturity (PHU) and `OPV5` the plant population; for fertilising, `OPV1` is the rate in
#' kg/ha.
#'
#' @param year Rotation year (1, 2, ...).
#' @param month,day Date of the operation.
#' @param op Operation (tillage) code.
#' @param machine,crop,fert Machine, crop and fertiliser IDs (0 if not used).
#' @param opv Numeric vector of up to seven operation values.
#' @param comment Text after the numbers (APEX ignores it).
#' @return A character string in the column layout of APEX1501 `.OPC` files.
#' @examples
#' # winter wheat sown on 22 October of rotation year 3 with PHU 2200 and 350 plants/m2
#' format_opc_line(3, 10, 22, op = 132, machine = 54, crop = 10, opv = c(2200, 0, 0, 0, 350),
#'                 comment = "Planting")
#' @export
format_opc_line <- function(year, month, day, op, machine = 0, crop = 0, fert = 0, opv = numeric(7), comment = "") {
  opv <- c(opv, numeric(7))[1:7]
  core <- do.call(sprintf, c(list("%3d%3d%3d%5d%5d%5d%5d%8.2f%8.2f%8.2f%8.2f%8.2f%8.2f%8.2f",
                                  as.integer(year), as.integer(month), as.integer(day), as.integer(op),
                                  as.integer(machine), as.integer(crop), as.integer(fert)), as.list(opv)))
  if (nzchar(comment)) paste0(core, "   ", comment) else core
}
