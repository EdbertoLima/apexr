# ---- from tidy_read_files.R -------------------------------------------


extract_parameters <- function(fmt_tbl, parm_names) {
  result_vector <- fmt_tbl |>
    dplyr::select(any_of(c('Parameter', 'Line', 'ColMin', 'ColMax', 'fortran', 'DataType'))) |>
    dplyr::filter(Parameter %in% parm_names) |>
    dplyr::select(-Parameter) |>
    as.character()  # Convert the remaining columns to a character vector
  
  return(result_vector)
}

convert_par_val <- function(par_val, data_type) {
  data_type <- tolower(data_type)
  
  converted_val <- if (grepl("^text\\(", data_type)) {
    as.character(par_val)
  } else if (grepl("long", data_type) ||
             grepl("int", data_type)) {
    as.integer(par_val)
  } else if (grepl("double", data_type) ||
             grepl("float", data_type) ||
             grepl("exp", data_type)) {
    as.double(par_val)
  } else if (grepl("boolean", data_type)) {
    as.logical(par_val)
  } else {
    warning(paste("Unknown data type:", data_type, "- returning value as-is"))
    par_val
  }
  return(converted_val)
}

read_chunks_files <- function(project_path = NULL,
                              apex_file = NULL,
                              definition_file = NULL) {
  fmt_tbl  <- load_structure(definition_file)
  file_type <- unique(fmt_tbl$FileType)

  chunk.file <- read_lines(paste(project_path, apex_file, sep = "/"))
  chunk.file <- split(chunk.file, rep(1:ceiling(length(chunk.file) / 12), each = 12))
  
  APEXFILE <- fmt_tbl |> select(Parameter)
  for (chunk_idx in 1:length(chunk.file)) {
    # print(chunk_idx)
    chunk_lines <- chunk.file[[chunk_idx]]
    APEXFILE_temp <- NULL
    for (line_idx in unique(fmt_tbl$Line)) {
      idx_var <- fmt_tbl |>  filter(Line  == line_idx)
      idx_var <- tibble(
        'Parameter' = idx_var$Parameter,
        'PARM' = str_sub(
          chunk_lines[line_idx],
          start =  idx_var$ColMin,
          end = idx_var$ColMax
        ) |>  str_trim()
      )
      APEXFILE_temp <- rbind(APEXFILE_temp, idx_var)
      
    }
    APEXFILE[[paste0("Headwaters_", chunk_idx)]] <- APEXFILE_temp$PARM
    
  }
  return(APEXFILE)
}


read_free_format <- function(project_path = NULL,
                             apex_file = NULL) {
  APEXFILE <- read_table(paste(project_path, apex_file, sep = "/"), col_names = FALSE)
  file_ext <- APEXFILE |>  pull(2) |> tools::file_ext() |> unique() |> toupper()
  
  if (file_ext %in% c('SOL', 'OPC', 'SIT', 'SUB', 'DAT')) {
    APEXFILE <- APEXFILE |>
      select_if(~ !all(is.na(.))) |>   stats::setNames(c('ID', 'FileName', 'Description'))
    
  } else if (file_ext %in% c('WP1', 'DLY', 'WND'))
  {
    APEXFILE <-  APEXFILE |>
      select_if(~ !all(is.na(.))) |>
      stats::setNames(c(
        'ID',
        'FileName',
        'Latitude',
        'Longitude',
        'Elevation_or_Description'
      ))
  }
  return(APEXFILE)
}

read_layers <- function(project_path = NULL,
                          apex_file = NULL,
                          definition_file = NULL) {
  fmt_tbl  <- load_structure(definition_file)
  file_type <- unique(fmt_tbl$FileType)
  fmt_tbl <- fmt_tbl |> filter(Format  == 'LAYER')
  APEXFILE <- read_lines(paste(project_path, apex_file, sep = "/"),
                         skip = min(fmt_tbl$Line) - 1)
  APEXFILE_df <- NULL
  for (line_idx in 1:48) {
    APEXFILE.var <- cbind(fmt_tbl[[line_idx, 'Parameter']], unlist(strsplit(APEXFILE[[line_idx]], "(?<=.{8})", perl = TRUE)) |> trimws() |> t())
    APEXFILE_df <-  rbind(APEXFILE_df, APEXFILE.var)
  }
  column_Layer <- c('Parameter', paste0("LAYER_", 1:(ncol(APEXFILE_df) -
                                                       1)))
  APEXFILE_df <- data.frame(APEXFILE_df)
  colnames(APEXFILE_df) <- column_Layer
  APEXFILE_df <- APEXFILE_df |> select(where( ~ !all(. == "")))
  return(APEXFILE_df)
}


