# Plotting helpers: theme, daily subarea output, yields, Pareto front, dotty plots ------------------------------

#' ggplot2 theme used by the apexr plotting functions
#'
#' A minimal theme with a white background, light grid and the legend on top. Add it to your own plots for a
#' consistent look.
#' @param base_size Base font size.
#' @return A ggplot2 theme.
#' @export
apexr_theme <- function(base_size = 11) {
  ggplot2::theme_minimal(base_size = base_size) +
    ggplot2::theme(plot.background = ggplot2::element_rect(fill = "white", colour = NA),
                   panel.grid.minor = ggplot2::element_blank(),
                   panel.grid.major = ggplot2::element_line(colour = "#e9e9e6", linewidth = 0.3),
                   axis.text = ggplot2::element_text(colour = "#666666"),
                   plot.title = ggplot2::element_text(face = "bold", colour = "#191919"),
                   plot.subtitle = ggplot2::element_text(colour = "#666666"),
                   plot.caption = ggplot2::element_text(colour = "#666666", hjust = 0),
                   strip.text = ggplot2::element_text(face = "bold", colour = "#191919"),
                   legend.position = "top")
}

.apexr_pal <- c("#257de0", "#f47230", "#00b894", "#f2a600", "#ee7fac", "#008a17", "#6a4ce2", "#ec4647")

#' Read the daily subarea output of APEX (`.SAD`)
#'
#' The `.SAD` file (print code 11 in `PRNT1501.DAT`) has one row per day and crop in the rotation, with crop
#' state (`HUI`, `LAI`, `RD` root depth, `BIOM`, `STL`, ...), the daily stress factors (`WS` water, `NS`
#' nitrogen, `PS` phosphorus, `KS` potassium, `TS` temperature, `AS` aeration, `SALT`, and `REG`, the
#' minimum of all, which scales daily growth) and the weather. Stress factors are 1 without stress and 0 when
#' the crop is not growing.
#'
#' @param file Path to a `.SAD` file.
#' @param growing_only Keep only the rows of crops that are growing (`HUI > 0`).
#' @return Tibble with `date`, `SA`, `ID`, `CPNM` and the numeric columns of the file.
#' @seealso [plot_stress()]
#' @examples
#' \dontrun{
#' sad <- read_sad("runs/site1/outputs/SAD/SITE1_1.SAD")
#' plot_stress(sad)
#' }
#' @export
read_sad <- function(file, growing_only = TRUE) {
  l <- readLines(file, warn = FALSE)
  h <- grep("^\\s+#\\s+ID\\s+Y\\s+M\\s+D\\s", l)[1]
  if (is.na(h)) stop("no .SAD header found in ", file, call. = FALSE)
  nm <- strsplit(trimws(l[h]), "\\s+")[[1]]
  nm[1] <- "SA"
  body <- l[(h + 1):length(l)]
  body <- body[nzchar(trimws(body))]
  m <- do.call(rbind, strsplit(trimws(body), "\\s+"))
  m <- m[, seq_along(nm), drop = FALSE]
  colnames(m) <- nm
  d <- tibble::as_tibble(as.data.frame(m, stringsAsFactors = FALSE))
  num <- setdiff(nm, "CPNM")
  d[num] <- lapply(d[num], as.numeric)
  d$date <- as.Date(sprintf("%04d-%02d-%02d", as.integer(d$Y), as.integer(d$M), as.integer(d$D)))
  d <- dplyr::relocate(d, "date")
  if (growing_only && "HUI" %in% names(d)) d <- d[d$HUI > 0, , drop = FALSE]
  d
}

#' Plot daily crop stress factors with the growing seasons
#'
#' One panel per stress factor; each crop's growing period is shaded. Use it to see when and why a crop was
#' limited: a low yield with no stress points to phenology or potential growth instead of water or nitrogen.
#' APEX writes 0 on days without growth (for example winter dormancy); these days are not drawn.
#'
#' @param sad Output of [read_sad()].
#' @param vars Stress factors to show (columns of `sad`).
#' @param from,to Optional date limits.
#' @param group Optional column to compare (e.g. treatment or site) by line colour.
#' @return A ggplot object.
#' @seealso [read_sad()]
#' @export
plot_stress <- function(sad, vars = c("WS", "NS", "TS", "REG"), from = NULL, to = NULL, group = NULL) {
  d <- sad
  if (!is.null(from)) d <- d[d$date >= as.Date(from), , drop = FALSE]
  if (!is.null(to)) d <- d[d$date <= as.Date(to), , drop = FALSE]
  d$grp <- if (is.null(group)) "all" else as.character(d[[group]])
  d <- d |>
    dplyr::arrange(.data$grp, .data$CPNM, .data$date) |>
    dplyr::group_by(.data$grp, .data$CPNM) |>
    dplyr::mutate(season = cumsum(c(1, diff(.data$date) > 1))) |>
    dplyr::ungroup()
  seasons <- d |>
    dplyr::group_by(.data$CPNM, .data$season) |>
    dplyr::summarise(start = min(.data$date), end = max(.data$date), .groups = "drop")
  long <- tidyr::pivot_longer(d[, c("date", "CPNM", "grp", "season", vars)], dplyr::all_of(vars), names_to = "factor", values_to = "value")
  long$value[long$value <= 0] <- NA
  long$factor <- factor(long$factor, vars)
  labs_f <- c(WS = "WS water", NS = "NS nitrogen", PS = "PS phosphorus", KS = "KS potassium", TS = "TS temperature",
              AS = "AS aeration", SALT = "SALT salinity", REG = "REG growth regulator (minimum)")
  crops <- sort(unique(seasons$CPNM))
  p <- ggplot2::ggplot() +
    ggplot2::geom_rect(data = seasons, ggplot2::aes(xmin = .data$start, xmax = .data$end, ymin = -Inf, ymax = Inf, fill = .data$CPNM), alpha = 0.18) +
    ggplot2::geom_line(data = long, ggplot2::aes(.data$date, .data$value, colour = .data$grp,
                                                 group = interaction(.data$grp, .data$CPNM, .data$season)), linewidth = 0.4, na.rm = TRUE) +
    ggplot2::facet_wrap(ggplot2::vars(.data$factor), ncol = 1, labeller = ggplot2::as_labeller(function(x) ifelse(x %in% names(labs_f), labs_f[x], x))) +
    ggplot2::scale_fill_manual(values = stats::setNames(rep_len(.apexr_pal, length(crops)), crops), name = "Crop") +
    ggplot2::scale_y_continuous(limits = c(0, 1), breaks = c(0, 0.5, 1)) +
    ggplot2::labs(x = NULL, y = "Stress factor (1 = no stress)") + apexr_theme()
  if (is.null(group)) p + ggplot2::scale_colour_manual(values = c(all = "#191919"), guide = "none")
  else p + ggplot2::scale_colour_manual(values = .apexr_pal, name = NULL)
}

#' Plot simulated against observed crop yields
#'
#' @param data A data frame with one row per crop-year (and group), columns `obs` and `sim` plus the crop
#'   column. Join [read_acy()] output (`YLDG`) to your observations to build it.
#' @param crop Name of the crop column.
#' @param group Optional column for panels (e.g. treatment or site).
#' @param type `"scatter"` (simulated vs observed with the 1:1 line) or `"time"` (both against `year`).
#' @param year Name of the year column, for `type = "time"`.
#' @return A ggplot object.
#' @export
plot_yields <- function(data, crop = "CPNM", group = NULL, type = c("scatter", "time"), year = "YR") {
  type <- match.arg(type)
  d <- data
  d$crop <- as.character(d[[crop]])
  crops <- sort(unique(d$crop))
  cols <- stats::setNames(rep_len(.apexr_pal, length(crops)), crops)
  if (type == "scatter") {
    lim <- range(c(d$obs, d$sim), na.rm = TRUE)
    p <- ggplot2::ggplot(d, ggplot2::aes(.data$obs, .data$sim, colour = .data$crop)) +
      ggplot2::geom_abline(colour = "#666666", linetype = 2) +
      ggplot2::geom_point(size = 2.4) +
      ggplot2::coord_equal(xlim = c(0, lim[2]), ylim = c(0, lim[2])) +
      ggplot2::scale_colour_manual(values = cols, name = NULL) +
      ggplot2::labs(x = "Observed yield (t/ha)", y = "Simulated yield (t/ha)") + apexr_theme()
  } else {
    d$year <- d[[year]]
    long <- tidyr::pivot_longer(d, c("obs", "sim"), names_to = "source", values_to = "yield")
    long$source <- factor(long$source, c("obs", "sim"), c("Observed", "Simulated"))
    p <- ggplot2::ggplot(long, ggplot2::aes(.data$year, .data$yield, shape = .data$source, colour = .data$crop)) +
      ggplot2::geom_point(size = 2.4) +
      ggplot2::scale_shape_manual(values = c(Observed = 16, Simulated = 1), name = NULL) +
      ggplot2::scale_colour_manual(values = cols, name = NULL) +
      ggplot2::labs(x = NULL, y = "Yield (t/ha)") + apexr_theme()
  }
  if (!is.null(group)) p <- p + ggplot2::facet_wrap(ggplot2::vars(.data[[group]]))
  p
}

#' Pareto front of a multi-objective calibration
#'
#' `pareto_front()` marks the parameter sets that no other set beats on every objective (all objectives are
#' minimised). `compromise_set()` picks the front member closest to the ideal point after scaling each
#' objective to 0–1 over the front.
#'
#' @param data Data frame with one row per parameter set and one column per objective.
#' @param objectives Names of the objective columns (lower is better).
#' @return `pareto_front()`: logical vector, `TRUE` for front members. `compromise_set()`: row index of the
#'   compromise set in `data`.
#' @seealso [plot_pareto()]
#' @examples
#' d <- data.frame(a = c(1, 2, 3, 2.5), b = c(3, 2, 1, 2.5))
#' pareto_front(d, c("a", "b"))      # TRUE TRUE TRUE FALSE
#' compromise_set(d, c("a", "b"))    # 2
#' @export
pareto_front <- function(data, objectives) {
  M <- as.matrix(data[, objectives, drop = FALSE])
  vapply(seq_len(nrow(M)), function(i) {
    if (anyNA(M[i, ])) return(FALSE)
    dominated <- colSums(t(M) <= M[i, ], na.rm = TRUE) == ncol(M) &
      rowSums(M < rep(M[i, ], each = nrow(M)), na.rm = TRUE) > 0
    !any(dominated)
  }, logical(1))
}

#' @rdname pareto_front
#' @export
compromise_set <- function(data, objectives) {
  front <- which(pareto_front(data, objectives))
  M <- as.matrix(data[front, objectives, drop = FALSE])
  sc <- apply(M, 2, function(x) if (diff(range(x)) > 0) (x - min(x)) / diff(range(x)) else x * 0)
  front[which.min(sqrt(rowSums(matrix(sc, nrow = length(front))^2)))]
}

#' Plot two objectives of a calibration with the Pareto front
#'
#' @param data Data frame with one row per parameter set.
#' @param x,y Objective columns for the axes (lower is better).
#' @param objectives All objectives used to define the front (default `c(x, y)`).
#' @param highlight Optional row index to mark, e.g. from [compromise_set()].
#' @return A ggplot object.
#' @export
plot_pareto <- function(data, x, y, objectives = c(x, y), highlight = NULL) {
  d <- data
  d$front <- pareto_front(d, objectives)
  p <- ggplot2::ggplot(d, ggplot2::aes(.data[[x]], .data[[y]])) +
    ggplot2::geom_point(data = d[!d$front, ], colour = "#c9c9c5", size = 0.6, alpha = 0.6) +
    ggplot2::geom_point(data = d[d$front, ], colour = "#257de0", size = 1.8) +
    ggplot2::labs(subtitle = sprintf("Grey: %d parameter sets; blue: %d on the Pareto front of %s",
                                     nrow(d), sum(d$front), paste(objectives, collapse = ", "))) + apexr_theme()
  if (!is.null(highlight)) p <- p + ggplot2::geom_point(data = d[highlight, ], shape = 21, fill = "#f47230", colour = "white", size = 3.5, stroke = 0.8)
  p
}

#' Dotty plots: objective against parameter values
#'
#' One panel per parameter, each point one run. A clear lower envelope means the data constrain the
#' parameter; a flat cloud means they do not. For Sobol samples from `create_sample_matrices()` you can
#' also use `sensobol::plot_scatter()`.
#'
#' @param X Data frame of parameter values (one row per run), e.g. the sample
#'   `apex$globalInputs$sample_matrices$sampling_object$X`.
#' @param y Objective value per run (same order as `X`; lower is better).
#' @param params Columns of `X` to show (default all). Long apexr names are shortened to the label before `::`.
#' @param best Optional number of best runs to highlight.
#' @return A ggplot object.
#' @export
plot_dotty <- function(X, y, params = names(X), best = NULL) {
  X <- as.data.frame(X)
  d <- X[, params, drop = FALSE]
  names(d) <- sub("::.*", "", names(d))
  d$y <- y
  d$best <- if (is.null(best)) FALSE else rank(y, ties.method = "first", na.last = "keep") <= best
  long <- tidyr::pivot_longer(d, -c("y", "best"), names_to = "parameter", values_to = "value")
  ggplot2::ggplot(long, ggplot2::aes(.data$value, .data$y)) +
    ggplot2::geom_point(ggplot2::aes(colour = .data$best), size = 0.8, alpha = 0.6) +
    ggplot2::scale_colour_manual(values = c(`FALSE` = "#8a8a86", `TRUE` = "#f47230"),
                                 labels = c(`FALSE` = "runs", `TRUE` = "best runs"), name = NULL) +
    ggplot2::facet_wrap(ggplot2::vars(.data$parameter), scales = "free_x") +
    ggplot2::labs(x = "Parameter value", y = "Objective (lower is better)") + apexr_theme()
}
