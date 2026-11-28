# ---- from parameter_constrain.R ---------------------------------------


# Translate the parameter inputs and the set constraints into lookup table
# 
#  
# @import pasta
# 
# 

translate_parm_constraints <- function(par) {
  
  has_par_name <- str_detect(par, "\\:\\:")
  par_list <- str_split(par, '\\:\\:|\\|')
  has_change   <- map2_lgl(par_list, has_par_name, ~ str_detect(.x[3+.y], "change"))
  
  par_name <- map(par_list, ~.x[1])  |> 
              map_if( !has_par_name, ~ str_remove(.x, '\\..*'))  |> 
              unlist() |> 
              trimws() |>  toupper()
  
  parameter <- map2_chr(par_list, has_par_name, ~.x[1 + .y])  |> 
               map_chr( ~ str_remove(.x, '\\..*'))  |> 
               trimws() |>  toupper()
  
  change <- par_list  |> 
            map2_chr(has_par_name, ~ str_remove_all(.x[3+.y], 'change|\\='))  |> 
            trimws()
          
  file_name <- map2_chr(par_list, has_par_name, ~.x[2 + .y])  |> 
               map_chr( ~ str_remove(.x, '.*\\.'))  |> 
               trimws()|>  toupper()
  
  model_par <- tibble(par_name, parameter, file_name, change, full_name = par)
  
  if(any(!(change %in% c("relchg", "pctchg", "abschg", "absval", "constval")))) {
    stop("Wrong input for change type. Must be either"%&&%
           "'relchg', 'pctchg', 'abschg', 'absval' or 'constval'.")
  }
  
  if(any(!(file_name %in% c('PARM1501','APEXCONT','SOILCOM','CROPCOM')))) {
    stop(paste(file_name[!(file_name %in% c('PARM1501','APEXCONT','SOILCOM','CROPCOM'))], collapse = ", ")%&&%
           "files are no valid file type!")
  }
  
  bool_op <- c("\\=\\=", "\\!\\=", "\\<\\=", "\\>\\=", "\\=", "\\<", "\\>", "\\%in\\%")
  
  cons_list <- map2(par_list, has_par_name, ~.x[-(1:(3+.y))])
  
  constraints <- cons_list |> 
                  map_df( ~ build_constraint_tbl(.x, bool_op)) |> 
                  remove_dummy() |> 
                  map_df(~map_chr(.x, ~ tidy_constraint(.x, bool_op)))
  
  
  if(ncol(constraints) > 0) {
    
    cons_var <- c("CROP", "LAYER")
    
    if(any(!(names(constraints) %in% cons_var))) {
      stop('The parameter constraints: ', paste(names(constraints)[!(names(constraints) %in% cons_var)], collapse = ", "),
           " are not valid!")
    }
    model_par <- bind_cols(model_par, constraints)  |> 
                 relocate( full_name, .after = last_col())
  }
  
  return(model_par)
  
}

# Build the parameter constraint from the rules in the parameter names
#
# @param cons_i Text string that defines the constraint i
# @param bool_op Vector of strings that define the different possible boolean operations
#
# @importFrom dplyr %>%
# @importFrom purrr map_df set_names
# @importFrom stringr str_extract str_remove
# @keywords internal
#

build_constraint_tbl <- function(cons_i, bool_op){
  if(all(is.na(cons_i))) {
    tibble(dummy = NA)
  } else {
    rex <- paste(bool_op%.%"*", collapse = "|")
    cons_names <- str_remove(cons_i, rex) |> 
      trimws()
    
    str_extract(cons_i, rex)  |> 
      set_names( cons_names)  |> 
      map_df(~.x)
  }
}

# Apply a set of operations to the rule strings to check and clean the defined operations
#
# @param chr Text string that defines the constraint i
# @param bool_op Vector of strings that define the different possible boolean operations
#
# @importFrom dplyr %>%
# @importFrom purrr map map_chr map_lgl map_if
# @importFrom stringr str_extract str_remove str_remove_all str_split
# @keywords internal
#
#

tidy_constraint <- function(chr, bool_op) {
  rex <- paste(bool_op, collapse = "|")
  op <- str_extract(chr, rex) %>%
            ifelse(. == '=', '==', .)
  
  chr_sep <- str_remove(chr, rex) |>  trimws()
  num_eval <- try(eval(parse(text = chr_sep)), silent = T)
  is_num <- is.numeric(num_eval)
  
  if(is.na(chr)){
    cons_tidy <- NA
  } else if(is_num) {
    op_is_eq <- op %in% c('%in%', '==')
    if(length(num_eval) == 1) {
       cons_tidy <- paste0(op,chr_sep)
      # cons_tidy <- paste0('%in% ', "c('", paste(chr_sep, collapse = "','"), "')")
    } else if (length(num_eval) > 1 & op_is_eq) {
      cons_tidy <- paste0('%in%',chr_sep)
    } else {
      stop("The parameter constraint '", chr, "' is not well defined.")
    }
  } else {
    is_op_chr <- op %in% c('%in%', '==', '!=')
    if(!is_op_chr) {
      stop("Selected boolean operation '", op, "' in '", chr, "' is not applicable to characters.")
    }
    
    chr_sep <- chr_sep  |> 
      str_remove(rex) |> 
      str_remove_all( 'c\\(|\\)') |> 
      trimws() |> 
      str_split( '[:space:]*,+[:space:]*| [:space:]+', simplify = T)  |> 
      str_remove_all( "\'|\"")
    
    if(length(chr_sep) == 1) {
      cons_tidy <- paste0(chr_sep)
      cons_tidy <- paste0('%in% ', "c('", paste(chr_sep, collapse = "','"), "')")
    } else {
      cons_tidy <- paste0('%in% ', "c('", paste(chr_sep, collapse = "','"), "')")
    }
  }
  
  return(cons_tidy)
}

# Remove the generated dummy column that was required for the col bind
#
# @param tbl Tibble
# @importFrom dplyr select
# @keywords internal
#
remove_dummy <- function(tbl) {
  if('dummy' %in% names(tbl)) {
    select(tbl, -dummy)
  } else {
    tbl
  }
}



format_apex_parameter <- function(parameter) {
  par_names <- names(parameter)
  if(!any(par_names %in% c("values", "definition"))) {
    par_constrain <- translate_parm_constraints(par_names)
    names(parameter) <- par_constrain$par_name
    if(!is.data.frame(parameter)) parameter <- map_dfc(parameter, ~.x)
    return(list(values = parameter, definition = par_constrain))
  } else {
    return(parameter)
  }
}


update_par <- function(par, par_up, change){
  if(change == "relchg") return(par * (1 + par_up))
  if(change == "pctchg") return(par * (1 + par_up/100))
  if(change == "abschg") return(par + par_up)
  if(change == "absval") return(par_up)
  if(change == "constval") return(par_up)
}



# ---- from range_.R ----------------------------------------------------

extract_ranges <- function(parm_list,type_parm) {
  # Extract parameter names from the definition where change is not 'constval'
  param_names <- parm_list$definition |>
    filter(file_name == type_parm & change != "constval") |>
    pull(par_name)
  
  # Extract the range for each selected parameter from values
  ranges <- parm_list$values |>
    select(all_of(param_names)) |>
    map_df(~ range(.))
  
  return(ranges)
}

#   
# uncertainParameters <- list(
#   parmcom = extract_ranges(PARMS, "PARM1501"),
#   apexcont = extract_ranges(PARMS, "APEXCONT"),
#   soilcom = extract_ranges(PARMS, "SOILCOM"),
#   cropcom = extract_ranges(PARMS, "CROPCOM"),
#   
#   # Extract the first constant value from all matrices
#   constat =  map(PARMS, function(file_matrix) {
#     if (!is.null(file_matrix$values)) {
#       file_matrix$values |>
#         select(all_of(
#           file_matrix$definition |>
#             filter(change == "constval") |>
#             pull(par_name)
#         )) |>
#         slice(1L)
#     } else {
#       # Return an empty tibble if values is NULL
#       tibble()
#     }
#   }) |> bind_cols(),
#   
#   # Initialize empty tibbles for ccprojection and block
#   ccprojection = tibble(),
#   block = tibble()
# )
