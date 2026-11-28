# Documentation for objects defined in files converted from the original code.

#' apexr: run and calibrate APEX from R
#'
#' Typical workflow:
#' ```
#' apex <- apexr_editor$new(project_path = "TxtInOut")      # read a project
#' apex$setup_apex_folder(run_path = "runs/test", overwrite = TRUE)
#' apex$update_APEXRUN(ASTN = "TEST", ISIT = "4816", ISUB = "48161")
#' apex$update_APEXCONT(NBYR = 28, IYR = 1996)
#' apex$create_sample_matrices(params, gsa_method = list(method = "SENSOBOL",
#'   arguments = list(matrices = c("A", "B", "AB"), samplesize = 100,
#'                    order = 1, type = "QRN")))
#' apex$RunAPEX(save_outputs = TRUE, output_ext = c("ACY", "OUT"))
#' ```
#'
#' @section Parameter names:
#' Parameters to change are given as columns named
#' `"<label>::<PARAM> | <FILE> | change = <type> [| <filter>]"`, e.g.
#' `"WA_WWHT::WA | CROPCOM | change = relchg | CROP == 'WWHT'"` or
#' `"BD_LAYER1::BD | SOILCOM | change = absval | LAYER == 'LAYER_1'"`.
#' `<FILE>` is one of `PARM1501`, `APEXCONT`, `SOILCOM`, `CROPCOM`;
#' `<type>` is `absval` (set), `abschg` (add), `relchg` (multiply by 1 + value)
#' or `constval` (constant across runs).
#'
#' @section Executable:
#' See [apex_command()]. A native macOS/Linux build can be made with
#' `system.file("fortran", "build_apex.sh", package = "apexr")`.
#' @keywords internal
"_PACKAGE"

#' APEX project editor (R6 class)
#'
#' Reads an APEX project (`APEXFILE.DAT` and every file it references), keeps
#' the inputs in `$APEXInput`, edits run control files and runs the model.
#'
#' @section Methods:
#' \describe{
#'   \item{`new(project_path)`}{Read the project in `project_path` (a `TxtInOut` folder).
#'     The site/subarea read are those named in `APEXRUN.DAT`.}
#'   \item{`setup_apex_folder(project_path, run_path, overwrite = FALSE)`}{Create a run
#'     folder (`TxtInOut`, `backup_files`, `modified_inputs`, `outputs`, `GSA_outputs`)
#'     and copy the inputs. The original project is never modified.}
#'   \item{`update_APEXRUN(ASTN, ISIT, IWPN, ISUB)`}{Run name, site, weather station, subarea.}
#'   \item{`update_SUBAREA(INPS, IOPS, IWTH, LUNS, BFT)`}{Soil, operation schedule, weather
#'     station, land use and BFT of the subarea.}
#'   \item{`update_APEXCONT(NBYR, IYR, NGN, IET, IPRK, IDNT, ISW, SATO, IKAT, IPAT, ...)`}{Run control; any other
#'     `APEXCONT.DAT` variable can be given by name, e.g. `ICO2 = 2`.}
#'   \item{`update_PARM(parm.tbl)`}{Set PARM1501 values, e.g. `tibble(P23 = 0.0027)`.}
#'   \item{`update_PRNT(output_ext, over_write_PRNT, save_output, ...)`}{Select output files.}
#'   \item{`create_sample_matrices(params, gsa_method, ...)`}{Build a parameter sample.
#'     `params` is a tibble with two rows (min, max) per parameter column; methods:
#'     `SENSOBOL`, `MORRIS` (`arguments$r`, `arguments$levels`), `LHS`, `SRC`, `SRRC`,
#'     `SOBOL`, `SOBOL2002`, `SOBOL2007`, `SOBOLEFF` (`arguments$samplesize`).}
#'   \item{`set_cc_projections(ccfile, update_OPC, mgtrulefile)`}{Zip of projected daily
#'     weather files (tab-separated YEAR JDAY TMIN TMAX PRCP SRAD) used per run.}
#'   \item{`RunAPEX(...)`}{Run one APEX simulation per sample row, in parallel
#'     (`ncores`), saving outputs to `outputs/<EXT>/<ASTN>_<run>.<EXT>` and a
#'     SQLite database in `outputs/sqlite`. `post_run` (optional function with arguments
#'     `run_dir`, `save_file`, `run_idx`, `save_path`) is called in the worker after each successful
#'     run, e.g. to extract a few days from a daily file with [read_dhs()]; `timeout` sets the
#'     time limit per run in seconds (default 90).}
#'   \item{`save()`}{Save the object.}
#' }
#' @seealso [set_samples()], [format_apex_parameter()], [apex_command()]
#' @export
#' @name apexr_editor
NULL

#' Translate parameter columns into APEX change definitions
#'
#' @param parameter Tibble/data frame; one column per parameter (see the
#'   "Parameter names" section in [apexr-package]), one row per model run.
#' @return List with `values` (renamed to short parameter names) and
#'   `definition` (parameter, file, change type, filters).
#' @export
#' @name format_apex_parameter
#' @usage format_apex_parameter(parameter)
NULL

#' Ranges of the sampled parameters of one input file
#'
#' @param parm_list Output of [format_apex_parameter()].
#' @param type_parm `"PARM1501"`, `"APEXCONT"`, `"SOILCOM"` or `"CROPCOM"`.
#' @return Tibble with two rows (min, max); zero columns if none.
#' @export
#' @name extract_ranges
#' @usage extract_ranges(parm_list, type_parm)
NULL

#' Read an APEX input file
#'
#' @param project_path Folder containing the file.
#' @param apex_file File name.
#' @param definition_file Structure definition (see [load_structure()]);
#'   `NULL` for free-format list files such as `SOILCOM.DAT`.
#' @return Tibble of parameters/values.
#' @export
#' @name read_APEXFiles
#' @usage read_APEXFiles(project_path = NULL, apex_file = NULL, definition_file = NULL)
NULL

#' Write changed parameter values into an APEX input file
#'
#' @param uncertain_param List with `values` and `definition` (one row).
#' @param definition_file Structure definition (see [load_structure()]).
#' @param apex_file File to write.
#' @param backup_apex_file Pristine copy the changes are applied to (or `NULL`).
#' @param set_default Reset to defaults first.
#' @export
#' @name write_apex_files
#' @usage write_apex_files(uncertain_param, definition_file, apex_file,
#'   backup_apex_file, set_default = FALSE)
NULL

#' Read / write APEX daily weather files (`.DLY`)
#'
#' @param project_path,apex_file Folder and file name to read.
#' @param weather_df Data frame with `DATE`, `SRAD`, `TMAX`, `TMIN`, `PRCP`
#'   (and optionally `RHUM`, `WIND`).
#' @param file_name Output path.
#' @param dateformat Format of `DATE` if character.
#' @export
#' @name read_DLY
#' @aliases write_DLY
#' @usage read_DLY(project_path = NULL, apex_file = NULL)
#' write_DLY(weather_df, file_name = NULL, dateformat = "\%m-\%d-\%Y")
NULL

#' Model performance statistics
#'
#' @param simData,obsData Simulated and observed data.
#' @param variable_name Variable to compare.
#' @param join_by Join column (default `"DATE"`).
#' @param aggregate_by `"daily"`, `"monthly"` or `"yearly"`.
#' @return Tibble of goodness-of-fit statistics (via hydroGOF).
#' @export
#' @name compute_model_performance
#' @usage compute_model_performance(simData, obsData, variable_name = NA,
#'   join_by = "DATE", aggregate_by = "daily")
NULL

#' Run-folder utilities
#'
#' `clean.outputfiles()` deletes APEX output files from a folder;
#' `join.apexdb()` merges per-thread SQLite databases into one.
#' @param directory_path Folder.
#' @param file_extensions Extensions to delete (default: all APEX outputs).
#' @param db_files SQLite files to merge (deleted afterwards).
#' @param new_db_name Target database.
#' @export
#' @name clean.outputfiles
#' @aliases join.apexdb
#' @usage clean.outputfiles(directory_path = NULL, file_extensions = NULL)
#' join.apexdb(db_files, new_db_name)
NULL

#' APEX parameter definition tables
#'
#' @param tblName One of `APEXCONT`, `APEXHERD`, `APEXRUN`, `APEXSITE`, `CROP`,
#'   `FERT`, `IDC`, `IHC`, `LWE`, `OPSC`, `PARM1501`, `PEST`, `SUBAREA`, `TILL`,
#'   `WINDMO`, `WPM1MO`; `NULL` for all.
#' @return Named list of tibbles.
#' @export
#' @name getApexTables
#' @usage getApexTables(tblName = NULL)
NULL

#' String paste operators
#'
#' `a %&% b` = `paste0(a, b)`; `a %&&% b` = `paste(a, b)`;
#' `a %.% b` = `paste(a, b, sep = ".")`.
#' @param a,b Character vectors.
#' @export
#' @name paste-operators
#' @aliases %&% %&&% %.%
#' @usage a \%&\% b
#' a \%&&\% b
#' a \%.\% b
NULL
