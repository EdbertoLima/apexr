# ---- from read_APEXfiles.R --------------------------------------------


read_APEXFiles <- function(project_path = NULL,
                           apex_file = NULL,
                           definition_file = NULL) {
  
  
  if (is.null(definition_file)) {
    APEXFILE <- read_free_format(project_path, apex_file)
    
  } else{
    fmt_tbl  <- load_structure(definition_file)
    file_type <- unique(fmt_tbl$FileType)
    
    if (file_type %in% c('FWPM', 'FWIND')) {
      APEXFILE_temp <- read_lines(paste(project_path, apex_file, sep = "/"))
      fmt_APEXFILE  <- fmt_tbl |>
        filter(Format == "FORMAT")
      
      APEXFILE_df <- NULL
      nlines <- unique(fmt_APEXFILE$Line)
      for (line_idx in 1:length(nlines)) {
        col_max <- fmt_APEXFILE[[line_idx, 'ColMax']]
        
        APEXFILE.var <- cbind(
          fmt_APEXFILE[[line_idx, 'Parameter']],
          strsplit(APEXFILE_temp[fmt_APEXFILE[[line_idx, 'Line']]], paste0("(?<=.{", col_max, "})"), perl = TRUE) |>
            unlist() |>
            trimws() |>
            t()
        ) |> tibble::as_tibble(.name_repair = "minimal")
        
        colnames(APEXFILE.var) <- c('Variable', month.abb)
        APEXFILE_df <- rbind(APEXFILE_df, APEXFILE.var)
      }
      APEXFILE <- APEXFILE_df
    }
    if (file_type %in% c('FFERT', 'FPEST', 'FOPSC')) {
      fmt_APEXFILE  <- fmt_tbl |>
        filter(Format == "FORMAT")
      
      skiplines <- min(fmt_APEXFILE$Line) - 1
      
      APEXFILE <- read_fwf(
        paste(project_path, apex_file, sep = "/"),
        skip = skiplines,
        fwf_positions(
          fmt_APEXFILE$ColMin,
          fmt_APEXFILE$ColMax,
          fmt_APEXFILE$Parameter
        )
      )
    }
    
    if (file_type %in% c('FCROP')) {
      fileColNames <- read_lines(paste(project_path, apex_file, sep = "/"),
                                 skip = 1,
                                 n_max = 1)
      
      fileColNames <- unlist(strsplit(gsub('#', "", fileColNames), "\\s+"))
      fileColNames <- fileColNames[fileColNames != ""  &
                                     fileColNames != "NAME"]
      
      fmt_APEXFILE <- fmt_tbl |>
        filter(
          Format == "FORMAT",
          Parameter %in% fileColNames |
            Parameter %in% c('CNUM', 'CPNM', 'CROPNAME')
        )
      
      fmt_APEXFILE  <-  fmt_APEXFILE |>
        mutate(
          cwidht = ColMax - ColMin,
          ColMin = ifelse(
            ColMin - 1 != 0 &
              (is.na(ColMin) |
                 ColMin != lag(ColMax) + 1),
            lag(ColMax) + 1,
            ColMin
          ),
          ColMax = ifelse(
            is.na(ColMax) | ColMax != ColMin + cwidht,
            ColMin + cwidht,
            ColMax
          )
        ) |>
        mutate(
          cwidht = ColMax - ColMin,
          ColMin = ifelse(
            ColMin - 1 != 0 &
              (is.na(ColMin) |
                 ColMin != lag(ColMax) + 1),
            lag(ColMax) + 1,
            ColMin
          ),
          ColMax = ifelse(
            is.na(ColMax) | ColMax != ColMin + cwidht,
            ColMin + cwidht,
            ColMax
          )
        )
      
      skiplines <- min(fmt_APEXFILE$Line) - 1
      
      APEXFILE <- read_fwf(
        paste(project_path, apex_file, sep = "/"),
        skip = skiplines,
        fwf_positions(
          fmt_APEXFILE$ColMin,
          fmt_APEXFILE$ColMax,
          fmt_APEXFILE$Parameter
        ),
        trim_ws = TRUE
      )
      APEXFILE <-  APEXFILE |>
        filter(!is.na(CNUM))
    }
    
    if (file_type %in% c('FPARM', 'APEXCONT', 'APEXRUN', 'SIT', 'FLWE', 'FHERD')) {
      APEXFILE <- NULL
      
      for (line_idx in unique(fmt_tbl$Line)) {
        APEXFILE.file <- read_lines(paste(project_path, apex_file, sep = "/"))
        
        idx_var <- fmt_tbl |>  filter(Format == "FORMAT", Line == line_idx)
        
        idx_var <- tibble(
          'Parameter' = idx_var$Parameter,
          'Var' = str_sub(
            APEXFILE.file[line_idx],
            start =  idx_var$ColMin,
            end = idx_var$ColMax
          ) |>  str_trim()
        )
        APEXFILE <- rbind(APEXFILE, idx_var)
      }
    }
    if (file_type %in% c('OPC')) {
      fmt_APEXFILE  <- fmt_tbl |>
        filter(Format == "FORMAT", Line > 2)
      
      skiplines <- min(fmt_APEXFILE$Line) - 1
      
      APEXFILE <- read_fwf(
        paste(project_path, apex_file, sep = "/"),
        skip = skiplines,
        fwf_positions(
          fmt_APEXFILE$ColMin,
          fmt_APEXFILE$ColMax,
          fmt_APEXFILE$Parameter
        )
      )
    }
    
    if (file_type %in% c('PRINT')) {
      fmt_APEXFILE  <- fmt_tbl |>
        filter(Format == "FORMAT", Line > 11)
      
      APEXFILE <- NULL
      
      for (line_idx in  unique(fmt_APEXFILE$Line)) {
        APEXFILE.file <- read_lines(
          paste(project_path, apex_file, sep = "/"),
          skip = line_idx - 1,
          n_max = 1
        )
        
        idx_var <- fmt_APEXFILE |>  filter(Line == line_idx)
        
        idx_var <- tibble(
          'Parameter' = idx_var$Parameter,
          'Var' = str_sub(
            APEXFILE.file,
            start =  idx_var$ColMin,
            end = idx_var$ColMax
          ) |>  str_trim()
        )
        APEXFILE <- rbind(APEXFILE, idx_var)
      }
    }
    
    if (file_type %in% c('FSUBA')) {
      APEXFILE <- read_chunks_files(project_path, apex_file, definition_file)
    }
    
    if (file_type %in% c('FSOIL')) {
      APEXFILE <- read_layers(project_path, apex_file, definition_file)
    }
  }
  
  
  return(APEXFILE)
}
