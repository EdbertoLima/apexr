#' Load an APEX file-structure definition
#'
#' APEX input files are fixed-width; each format is described by a table
#' (parameter, line, column range, default, ...). The package ships the
#' definitions for the APEX1501 files (`file_str_APEXCONT.R`, `file_str_SOIL.R`, ...).
#'
#' @param definition_file Either the name of a bundled definition
#'   (e.g. `"file_str_SOIL.R"`; see [apex_structures()]) or a path to a custom
#'   R file defining a function `str_apexfile()` that returns such a table.
#' @return A tibble describing the file format.
#' @export
load_structure <- function(definition_file) {
  if (is.null(definition_file)) stop("definition_file is NULL", call. = FALSE)
  key <- basename(definition_file)
  if (key %in% names(.apex_structures) &&
      (!file.exists(definition_file) || identical(key, definition_file))) {
    return(.apex_structures[[key]]())
  }
  if (file.exists(definition_file)) {
    env <- new.env(parent = globalenv())
    sys.source(definition_file, envir = env)
    if (!exists("str_apexfile", envir = env, inherits = FALSE)) {
      stop(definition_file, " does not define str_apexfile()", call. = FALSE)
    }
    return(env$str_apexfile())
  }
  stop("Unknown structure definition: ", definition_file,
       ". Available: ", paste(names(.apex_structures), collapse = ", "), call. = FALSE)
}

#' Names of the bundled APEX file-structure definitions
#' @export
apex_structures <- function() names(.apex_structures)
