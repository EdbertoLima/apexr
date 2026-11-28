# ---- from APEX1501_run_utils.R ----------------------------------------

##########################################################################################################
### Apex Run auxiliaries functions
###
### Edberto M Lima
### 
### March 2024
##########################################################################################################


# Clean output files ------------------------------------------------------

clean.outputfiles <- function(directory_path = NULL, file_extensions = NULL){
  if(is.null(file_extensions)){
      file_extensions <- c('OUT','MAN','SUS','ASA','SWT','DPS','MSA','DHY','WSS','SAD','RCD','DRS','OUT',
                         'MWS','DWS','AWS','DGZ','DUX','DDD','CAN','DCN','SCX','ACY','EFR','EHY','APS',
                         'MSW','DPW','SPS','ACO','SWN','FSA','RCH','SOT',"AWP", "128", "SUM", 'ASL', 'ACN', '136') 
  }
  
  all_files <- list.files(directory_path, full.names = TRUE)
  matches <- sapply(all_files, function(file) any(grepl(paste0(file_extensions, collapse = '|'), tools::file_ext(file), ignore.case = TRUE)))
  matches |>  unlist() |>  unname() -> matches
  file.remove(all_files[matches])
  if(!any(matches)){
    cat("Output Files Not Found")
  }else{
    cat("Output Files Successfully Deleted")
  }

}

# Join Data base ----------------------------------------------------------

join.apexdb <- function(db_files, new_db_name) {
  # Create a new SQLite connection
  new_db_conn <- dbConnect(SQLite(), dbname = new_db_name)
  
  for (db_file in db_files) {
    # Connect to each existing database
    conn <- dbConnect(SQLite(), dbname = db_file)
    
    # List tables in the connected database
    tables <- dbListTables(conn)
    
    # Join tables and insert into the new database
    for (table in tables) {
      data <- dbReadTable(conn, table)
      dbWriteTable(new_db_conn, table, data, append = TRUE)
    }
    
    # Close the connection to the current database
    dbDisconnect(conn)
    
    # Delete the old SQLite file
    file.remove(db_file)
  }
  
  # Close the connection to the new database
  dbDisconnect(new_db_conn)
}




# Resolve the APEX executable --------------------------------------------

#' Locate the APEX executable
#'
#' Resolution order:
#' 1. `exe_name` itself, if it is an existing file path;
#' 2. `getOption("apexr.exe")`;
#' 3. environment variable `APEX_EXE`;
#' 4. `apex1501` on the `PATH` (e.g. a native gfortran build, see
#'    `system.file("fortran", package = "apexr")`);
#' 5. on Windows, `<exe_name>.exe` in the run folder (original behaviour).
#'
#' @param exe_name Executable name without extension, as found in `TxtInOut`.
#' @return Path or command name passed to [processx::run()].
#' @export
apex_command <- function(exe_name = "APEX1501release") {
  if (length(exe_name) == 1 && nzchar(exe_name) && file.exists(exe_name) &&
      !dir.exists(exe_name)) {
    return(normalizePath(exe_name))
  }
  opt <- getOption("apexr.exe", "")
  if (nzchar(opt)) return(normalizePath(opt, mustWork = TRUE))
  env_exe <- Sys.getenv("APEX_EXE", "")
  if (nzchar(env_exe)) return(normalizePath(env_exe, mustWork = TRUE))
  on_path <- Sys.which("apex1501")
  if (nzchar(on_path)) return(unname(on_path))
  if (.Platform$OS.type == "windows") {
    return(if (grepl("\\.exe$", exe_name, ignore.case = TRUE)) exe_name else paste0(exe_name, ".exe"))
  }
  stop("No APEX executable found. Set options(apexr.exe = '/path/to/apex1501') ",
       "or Sys.setenv(APEX_EXE = ...). A native build can be made with ",
       "system.file('fortran', 'build_apex.sh', package = 'apexr').", call. = FALSE)
}
