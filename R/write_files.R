# ---- from write_APEX1501_files.R --------------------------------------


# Format a value so that it fills exactly the fixed-width field [start, stop].
# The original code used the definition's sprintf format as is; where the
# format was narrower than the field (e.g. "%8.3f" in a 10-column SUB field)
# substr<- only overwrote part of the field and old trailing digits survived
# (0.0022 -> 0.064 was written as 0.06422). Floats use the spare width for
# extra decimals and drop decimals only if the number would not fit.
fit_field <- function(value, fmt, start, stop) {
  w <- stop - start + 1
  out <- sprintf(fmt, value)
  m <- regmatches(fmt, regexec("^%([0-9]+)\\.([0-9]+)f$", fmt))[[1]]
  if (length(m) == 3) {
    a <- as.integer(m[2]); b <- as.integer(m[3])
    d <- max(0L, b + (w - a))
    repeat {
      out <- sprintf(paste0("%", w, ".", d, "f"), value)
      if (nchar(out) <= w || d == 0L) break
      d <- d - 1L
    }
  }
  if (nchar(out) > w) stop("value ", value, " does not fit in ", w, " columns", call. = FALSE)
  formatC(out, width = w)                      # right-justify (Fortran style)
}

write_apex_files <- function(uncertain_param,
                             definition_file,
                             apex_file,
                             backup_apex_file,
                             set_default = FALSE) {
  
  
  # Read the source lines (the file itself, or a pristine backup copy). The
  # target is rewritten from scratch at the end: the original code wrote into
  # an "r+" connection without truncating, which left trailing bytes of the old
  # file behind whenever the new content was shorter (e.g. CRLF -> LF).
  if(is.null(backup_apex_file)){
    
    file_lines <- readLines(con = apex_file, n = -1, warn = FALSE)

  }else{
  
  connsource <- file(description = backup_apex_file,
                     open = "r+",
                     blocking = TRUE)
 
  file_lines <- readLines(con = connsource, n = -1, warn = FALSE)
  close(connsource)
  } 

  fmt_tbl  <- load_structure(definition_file)
  file_type <- unique(fmt_tbl$FileType)
  
  replace_parameters <- function(file_lines,
                                 fmt_tbl,
                                 thread_valeu,
                                 thread_change,
                                 filter_pos) {
    
    if (!is.null(filter_pos)) {
      if (file_type == 'FSOIL') {
        layerposdf <- tibble(
          'LAYER_1' = c(1, 8),
          'LAYER_2' = c(9, 16),
          'LAYER_3' = c(17, 24),
          'LAYER_4' = c(25, 32),
          'LAYER_5' = c(33, 40),
          'LAYER_6' = c(41, 48),
          'LAYER_7' = c(49, 56),
          'LAYER_8' = c(57, 64),
          'LAYER_9' = c(65, 72),
          'LAYER_10' = c(73, 80),
          'LAYER_11' = c(81, 88),
          'LAYER_12' = c(89, 96)
        )
        
        layer_pos <- layerposdf[colnames(layerposdf) %in% eval(rlang::parse_expr(paste0(filter_pos)))]
        
        for (idxCol in 1:ncol(layer_pos)) {
          start_pos <- layer_pos[[1, idxCol]]
          end_pos <- layer_pos[[2, idxCol]]
          
          loc_vec <- extract_parameters(fmt_tbl, parm_names = names(thread_valeu) |> str_remove("_.+"))
          
          par_update <- thread_valeu[[1]]
          par_val <- substr(x = file_lines[strtoi(loc_vec[1])],
                            start = start_pos,
                            stop = end_pos)
          
          par_val <- convert_par_val(par_val, loc_vec[5])
          
          substr(x = file_lines[strtoi(loc_vec[1])],
                 start = start_pos,
                 stop = end_pos) <- fit_field(fmt = loc_vec[4], start = start_pos, stop = end_pos, value =
                                            update_par(par_val, par_update, thread_change))
        }
        return(file_lines)
      }
      if (file_type == 'FCROP') {
        CROP  <- file_lines |> str_sub(6, 11) |> trimws()
        crop_line <- which(eval(rlang::parse_expr(paste0(
          "CROP ", filter_pos
        ))))
        
        for (line_pos in crop_line) {
          loc_vec <- extract_parameters(fmt_tbl, parm_names = names(thread_valeu)|> str_remove("_.+"))
          
          par_update <- thread_valeu[[1]]
          par_val <- substr(
            x = file_lines[strtoi(line_pos)],
            start = strtoi(loc_vec[2]),
            stop = strtoi(loc_vec[3])
          )
          
          par_val <- convert_par_val(par_val, loc_vec[5])
          
          substr(
            x = file_lines[strtoi(line_pos)],
            start = strtoi(loc_vec[2]),
            stop = strtoi(loc_vec[3])
          ) <- fit_field(fmt = loc_vec[4], start = strtoi(loc_vec[2]), stop = strtoi(loc_vec[3]),
                       value = update_par(par_val, par_update, thread_change))
        }
      
      }
      return(file_lines)
    }else{
      # print("erro esta aqui")
      # parm_names <- names(thread_valeu)
      loc_vec <- extract_parameters(fmt_tbl, 
                                    parm_names = names(thread_valeu))
      
      par_update <- thread_valeu[[1]]
      par_val <- substr(
        x = file_lines[strtoi(loc_vec[1])],
        start = strtoi(loc_vec[2]),
        stop = strtoi(loc_vec[3])
      )
      
      par_val <- convert_par_val(par_val, loc_vec[5])
      par_update <- convert_par_val(par_update, loc_vec[5])
      
      substr(
        x = file_lines[strtoi(loc_vec[1])],
        start = strtoi(loc_vec[2]),
        stop = strtoi(loc_vec[3])
      ) <- fit_field(fmt = loc_vec[4], start = strtoi(loc_vec[2]), stop = strtoi(loc_vec[3]),
                       value = update_par(par_val, par_update, thread_change))
      
      return(file_lines)
    }
    
    
  }
  
  i = 1
  
  values = uncertain_param$values
  typchange = uncertain_param$definition
  if(!is.null(uncertain_param$Filter)){
    filterpos <- uncertain_param$Filter
  }else{
  filterpos <- NULL
  }

  # parameter = uncertain_param$parameter
  
  col_numbers <- ncol(values)
  while (i <= col_numbers) {
    if (is.na(values[i])) {
      i = i + 1
      next
    }
    file_lines <- replace_parameters(file_lines = file_lines, 
                                     fmt_tbl = fmt_tbl, 
                                     thread_valeu = values[i], thread_change = typchange[i],
                                     filter_pos = filterpos[i])
    i = i + 1
  }
  
  
  writeLines(text = file_lines, con = apex_file)   # "w": truncates the target
  
}
