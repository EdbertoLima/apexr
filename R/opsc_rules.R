# ---- from legacy/APEXopsc.R -------------------------------------------

# Schedule management operations for LTE based on static and dynamic rules
# 
# 

schedule_operation <- function(mgt_schedule, variables, lookup, start_year, end_year,
                               project_path, project_name) {
  
  init_lbl <- 99
  
  variables <- map(variables, ~ filter(.x, year(date) >= start_year & year(date) <= end_year))
  var_yrs <- map(variables, ~ tibble(start_jdn = yday(.x$date[1]),
                                     start_yr  = year(.x$date[1]),
                                     end_jdn   = yday(.x$date[nrow(.x)]),
                                     end_yr    = year(.x$date[nrow(.x)]),
  )) %>%
    map2_df(., names(.), ~ mutate(.x, variable = .y, .before = 1)) #%>%
    #check_var_times(., start_year, end_year)
  
  t0 <- now()
  i_prg <- 1
  
  mgt_hru_i <- mgt_schedule 
  schedule_i <- list(init_crop = NULL, schedule = NULL)
  ###### Start from here ######
      if(nrow(mgt_hru_i) > 0) {

          
          j_op <- 1
          n_op <- nrow(mgt_hru_i)
          
          var_tbl <- prepare_variables(variables) ###
          date_j <- var_tbl$date[1]
          
          prev_op <- date_j
          
          repeat{
            mgt_j <- mgt_hru_i[j_op,]
            var_tbl <- filter(var_tbl, date >= prev_op)
            
            if(nchar(mgt_j$condition_schedule) > 0 &
               !is.na(mgt_j$condition_schedule) ) {
              
              str_check <- str_remove_all(mgt_j$condition_schedule, '[:space:]')
              
              if(all(str_detect(str_check, c('year\\=\\=', 'year\\(prev_op\\)\\+1'))) &
                 is.null(schedule_i$schedule)) {
                prev_op <- prev_op - years(1)
              }
              
              date_j <- schedule_date_j(var_tbl, mgt_j$condition_schedule, prev_op)
              
              # if(is.null(date_j) & mgt_j$operation == 'plnt') {
                # stop('Scheduling operation number ', j_op, ' for the HRU ', i_hru,
                     # " with the land_use '", hru_attribute$lu_mgt[i_hru], "' failed! \n",
                     # 'The date resulted in a NULL value. \n',
                     # 'There can be a few reasons for that:\n\n',
                     # '  - The date ranges of the lines ', j_op - 1, ' and ',
                     # j_op, " for the land_use '", hru_attribute$lu_mgt[i_hru], "' overlap.\n",
                     # '  - The variables (e.g. pcp) which were used for scheduling had all NA',
                     # ' values \n    in the respective time window after ',
                     # as.character(ymd(prev_op)), '.\n\n',
                     # 'Please fix and reload the management input table accordingly \n',
                     # 'and repeat the scheduling of the operations.')
               if(is.null(date_j)){
                # op_skip <- document_op_skip(op_skip, attribute_hru_i, mgt_j, prev_op, j_op, version)
                # mgt_db <- dbConnect(SQLite(), mgts_path)
                # dbWriteTable(mgt_db, 'skipped_operations', op_skip[nrow(op_skip),], append = TRUE)
                # dbDisconnect(mgt_db)
              } else if (date_j >= max(var_tbl$date)) {
                break()
              } else {
                prev_op <- date_j
              }
            }
            
            var_tbl <- compute_hu(var_tbl, mgt_j, lookup, date_j, schedule_i)
            schedule_i <- schedule_op_j(schedule_i, mgt_j, date_j, init_lbl)
            j_op <- ifelse(j_op < n_op, j_op + 1, 1)
          } ### end of repeat
          
          # schedule_i$schedule <- add_end_year_flag(schedule_i$schedule, lookup)
          # schedule_i$schedule <- add_skip_year_flag(schedule_i$schedule, variables[[1]], lookup)
          # schedule_i$schedule$date[schedule_i$schedule$operation == 0] <- NA
      }
  return(schedule_i)
      }
    



##### 

prepare_variables <- function(var_list) {
  var_tbl <- var_list %>%
    map2(., names(.), ~ set_names(.x, c('date', .y))) %>%
    reduce(., left_join, by = 'date') %>%
    mutate(year = year(date),
           month = month(date),
           day = day(date),
           jdn = yday(date),
           md = 100*month + day,
           ymd = year*1e4 + md,hu = NA, hu_fr = NA,
           .after = 1)
  return(var_tbl)
}


#####

add_variable <- function(varlist, data , name){
  variables  <- varlist
  variables[[name]] <- bind_cols(variables[[1]]['date'], data)
  return(variables)
  
}


#####

read_mgt_lkp <- function(file, project_path) {
  
  lookup  <- read_apexlookup(project_path)
  mgt_code <- read_opsc_table(file) %>%
    left_join(.,lookup$tillage, by = c('TILLAGE_ID'= 'TNUM' )) |> 
    select(-TIL)
  check_opsc_table(mgt_code, lookup)
  mgt_text <- translate_opsc_table(mgt_code, lookup)
  
  return(list(mgt_text = mgt_text, mgt_code = mgt_code, lookup = lookup))
}


# mgt_tbl %>%
#   left_join(.,lookup$tillage, by = c('TILLAGE_ID'= 'TNUM' )) |> 
#   mutate(TILLAGE_ID = TIL)


###### 

read_APEXDLY <- function(project_path = NULL, apex_file = NULL){
  
  fmt_APEXDLY <- tibble(Parameter = c('YEAR', 'MONTH', 'DAY', 'SRAD', 'TMAX', 'TMIN', 'PRCP', 'RH', 'WSPD'),
                        ColMin = c(3,7,11,15,21,27,33,39,45),
                        ColMax = c(6,10,14,20,26,32,38,44,50))
  
  APEXDLY <-  read_fwf(paste(project_path,apex_file,sep = "/"),
                       fwf_positions(fmt_APEXDLY$ColMin,
                                     fmt_APEXDLY$ColMax, fmt_APEXDLY$Parameter))
  
  return(APEXDLY)
}

#####
DLY2WEATHERVAR <- function(APEXDLY){
  
  APEXDLY <- APEXDLY |> 
    select_if(~ !all(is.na(.))) |> 
    mutate(date = as.Date(paste(YEAR,MONTH ,DAY, sep = "-"))) 
  
  
  pcp <- APEXDLY[,c('date','PRCP')]  |> 
    set_names(c('date', 'pcp'))
  tmin <- select(APEXDLY, date, starts_with("tmin"))
  tmax <- select(APEXDLY, date, starts_with("tmax")) 
  tav  <- map2_df(select(tmax, -date), select(tmin, -date), ~ (.x + .y)/2) %>%
    add_column(., date = tmin$date, .before = 1)|> 
    set_names(c('date', 'tav'))
  
  return(list(pcp = pcp, tmax = tmax, tmin = tmin, tav = tav))
  
}



read_opsc_table <- function(file) {
  tbl <- read_csv(file, col_types = cols(filter_attribute = "c",
                                         condition_schedule = "c",
                                         .default = "d"), lazy = FALSE) %>%
    select( filter_attribute,condition_schedule, TILLAGE_ID,MACHINE_ID,PLANT_ID , OPV, 'OPV'%&%1:7)
  return(tbl)
}




read_apexlookup <- function(project_path) {
  
  
  lookup <- list()
  lookup$management <- Create.IHCdf()
  lookup$fertilizer <- read_APEXFERT(project_path) |> 
    select(FTID,FTNM)
  lookup$plant <- read_APEXCROP(project_path) |> 
    select(CNUM,CPNM, TBS)
  lookup$tillage <- read_APEXTILL(project_path) |> 
    select(TNUM, TIL, IHC)
  
  
  return(lookup)
}


check_opsc_table <- function(mgt_tbl, lookup) {
  
  mgt_tbl <- left_join(mgt_tbl |>  select(-IHC),lookup$tillage, by = c('TILLAGE_ID'= 'TNUM' ))
  plant_mgt <-  mgt_tbl$PLANT_ID %>% unique(.)
  plant_mgt <- left_join(tibble(PLANT_ID = c(plant_mgt)),lookup$plant, by = c('PLANT_ID'= 'CNUM' ))
  plant_lkp <- unique(lookup$plant$CPNM)
  plant_miss <- plant_mgt$CPNM[!(plant_mgt$CPNM %in% plant_lkp)]
  if(length(plant_miss) > 0) {
    stop("The following plants are not defined in the SWAT data base" %&%
           ", but were found in the management table:\n  " %&%
           paste(plant_miss, collapse = ", ") %&%
           "\n  Please check the inputs in the management table!")
  }
  fert_mgt <-  filter(mgt_tbl,  IHC == 9) %>% .$OPV %>% unique(.)
  fert_lkp <- unique(lookup$fertilizer$FTID)
  fert_miss <- fert_mgt[!(fert_mgt %in% fert_lkp)]
  if(length(fert_miss) > 0) {
    stop("The following fertilizers are not defined in the SWAT data base" %&%
           ", but were found in the management table:\n  " %&%
           paste(fert_miss, collapse = ", ") %&%
           "\n  Please check the inputs in the management table!")
  }
  till_mgt <-  filter(mgt_tbl,  IHC == 0) %>% .$TILLAGE_ID %>% unique(.)
  till_lkp <- unique(lookup$tillage$TNUM)
  till_miss <- till_mgt[!(till_mgt %in% till_lkp)]
  if(length(till_miss) > 0) {
    stop("The following tillage types are not defined in the SWAT data base" %&%
           ", but were found in the management table:\n  " %&%
           paste(fert_miss, collapse = ", ") %&%
           "\n  Please check the inputs in the management table!")
  }
  
}


translate_opsc_table <- function(mgt_tbl, lookup) {
  mgt_tbl %>%
    select(-IHC) %>% 
    left_join(.,lookup$tillage, by = c('TILLAGE_ID'= 'TNUM' )) |> 
    mutate(TILLAGE_ID = TIL) %>%
    select(-TIL) %>%
    left_join(., lookup$plant, by = c("PLANT_ID" = "CNUM")) %>%
    mutate(PLANT_ID = CPNM) %>%
    select(-TBS,-CPNM) %>%
    left_join(., lookup$fertilizer, by = c("OPV" = "FTID")) %>%
    mutate(OPV = ifelse(IHC == 9, FTNM, OPV)) %>%
    select(-FTNM) 
  
  
}

schedule_date_j <- function(var_tbl, eval_str, prev_op) {
  wgt_tbl <- var_tbl %>%
    mutate(wgt = !!parse_expr(eval_str))
  
  if(sum(wgt_tbl$wgt, na.rm = TRUE) > 0) {
    date_j <- wgt_tbl %>%
      # filter(wgt > 0) %>%
      # group_by(year) %>%
      sample_n(., 1, weight = wgt) %>%
      # ungroup() %>%
      # filter(year == min(year)) %>%
      .$date
  } else if (year(prev_op) == max(var_tbl$year)) {
    date_j <- ymd(99991231)
  } else {
    date_j <- NULL
  }
  # Deactivated catch function that checks if all weights 0. This is necessary
  # if no setting of operations should be a valid option.
  # else {
  #   stop("Scheduling operation ", j_op, " in HRU ", hru_attr$hru,
  #        " with the land use ", hru_attr$luse, " resulted in all zero weights!\n",
  #        "No date could be scheduled. Please use less strict rules for",
  #        " this operation and repeat the scheduling.")
  # }
  return(date_j)
}

compute_hu <- function(var_tbl, mgt_j, lookup, date_j, schedule_i) {
  
  init_lbl <- 99
  # init_lbl <- lookup$management$IHC[lookup$management$IHC == 'initial_plant']
  plnt_lbl <- lookup$management$IHC[lookup$management$IHC %in% c(5,6)]
  kill_lbls <- lookup$management$IHC[lookup$management$IHC %in% c(1)]
  harv_lbl  <- lookup$management$IHC[lookup$management$IHC %in% c(2,3)]
  op_i <- mgt_j$IHC
  
  if(op_i == init_lbl & !is.null(date_j) & is.null(schedule_i$init_crop)) {
    plant_i <- mgt_j$mgt1
    t_base <- filter(lookup$plant, value == plant_i) %>% .$t_base %>% .[1]
    phu <- mgt_j$mgt4
    var_tbl <- var_tbl %>%
      mutate(hu = ifelse(date >= date_j, tav - t_base, 0),
             hu = ifelse(hu > 0, hu, 0),
             hu = cumsum(hu),
             hu_fr = hu / phu)
  } else if (op_i %in% plnt_lbl & !is.null(date_j)) {
    plant_i <- mgt_j$PLANT_ID
    t_base <- filter(lookup$plant, CNUM == plant_i) %>% .$TBS %>% .[1]
    phu <- mgt_j$OPV1
    var_tbl <- var_tbl %>%
      mutate(hu = ifelse(date >= date_j, tav - t_base, 0),
             hu = ifelse(hu > 0, hu, 0),
             hu = cumsum(hu),
             hu_fr = hu / phu)
  } else if(op_i %in% kill_lbls & !is.null(date_j)) {
    var_tbl <- var_tbl %>%
      mutate(hu = NA,
             hu_fr = NA)
  } else if(op_i %in%  harv_lbl & !is.null(date_j)) { ### Check swat documentation 
    if(!is.na(mgt_j$OPV7) & mgt_j$OPV7!= 0) {
      var_tbl <- var_tbl %>%
        mutate(hu = hu*(1 - mgt_j$OPV7),
               hu_fr = hu_fr*(1 - mgt_j$OPV7))
    }
  }
  return(var_tbl)
}


schedule_op_j <- function(schedule_i, mgt_j, date_j, init_lbl) {
  if(mgt_j$IHC == init_lbl & is.null(schedule_i$init_crop)) {
    schedule_i$init_crop <- schedule_init(mgt_j)
  } else if (mgt_j$IHC != init_lbl & !is.null(date_j)) {
    op <- mgt_j %>%
      select(-condition_schedule) %>%
      add_column(date = date_j, .before = 1)
    
    if (is.null(schedule_i$schedule)) {
      schedule_i$schedule <- op
    } else {
      schedule_i$schedule <- bind_rows(schedule_i$schedule, op)
    }
  }
  return(schedule_i)
}


# Check if all variables in the farmR project cover the entire time window
# which was defined by the start and end years.
#
# @param var_time Overview table of time windows for all variables
# @param start_year User defined start year for operation scheduling
# @param end_year   User defined end year for operation scheduling
#
# @importFrom lubridate leap_year
# @importFrom tibble tibble
#
# @keywords internal
#
check_var_times <- function(var_time, start_year, end_year) {
  
  is_leapyr <- leap_year(max(var_time$end_yr))
  
  wrong_start_jdn <- var_time$start_jdn != 1
  wrong_start_yr  <- var_time$start_yr  != min(start_year, var_time$start_yr)
  wrong_end_jdn   <- var_time$end_jdn   != ifelse(is_leapyr, 366, 365)
  wrong_end_yr    <- var_time$end_yr    != min(end_year, var_time$end_yr)
  
  if(any(wrong_start_jdn)) {
    var_wrong_start_jdn <- var_time$variable[which(wrong_start_jdn)]
    msg_wrong_start_jdn <- paste0('The variable time series do not start on the first day of the start_year:',
                                  '\n', paste(var_wrong_start_jdn, collapse = ', '), '\n\n')
  } else {
    msg_wrong_start_jdn <- ''
  }
  
  if(any(wrong_start_yr)) {
    var_wrong_start_yr <- var_time$variable[which(wrong_start_yr)]
    msg_wrong_start_yr <- paste0('The variable time series do not start in the start_year:',
                                 '\n', paste(var_wrong_start_yr, collapse = ', '), '\n\n')
  } else {
    msg_wrong_start_yr <- ''
  }
  
  if(any(wrong_end_jdn)) {
    var_wrong_end_jdn <- var_time$variable[which(wrong_end_jdn)]
    msg_wrong_end_jdn <- paste0('The variable time series do not end on the last day of the end_year:',
                                '\n', paste(var_wrong_end_jdn, collapse = ', '), '\n\n')
  } else {
    msg_wrong_end_jdn <- ''
  }
  
  if(any(wrong_end_yr)) {
    var_wrong_end_yr <- var_time$variable[which(wrong_end_yr)]
    msg_wrong_end_yr <- paste0('The variable time series do not end in the end_year:',
                               '\n', paste(var_wrong_end_yr, collapse = ', '), '\n\n')
  } else {
    msg_wrong_end_yr <- ''
  }
  
  msg_wrong_dates <- c(msg_wrong_start_jdn, msg_wrong_start_yr,
                       msg_wrong_end_jdn, msg_wrong_end_yr)
  
  if(any(nchar(msg_wrong_dates) > 0)) {
    stop('The following issues were identified for the dates of the variable time series:\n\n',
         msg_wrong_dates)
  }
  
  var_years <- tibble(start_year = var_time$start_yr[1],
                      end_year   = var_time$end_yr[1])
  
  return(var_years)
}


# schedule_init() is called by schedule_op_j() for the initial-crop operation of
# rule-based schedules (update_OPC = TRUE) but was never defined in the original
# code base. Fail loudly instead of with "could not find function".
schedule_init <- function(mgt_j) {
  stop("Rule-based OPC rewriting with an initial-crop operation (IHC == init_lbl) ",
       "is not implemented: schedule_init() was missing in the original code.",
       call. = FALSE)
}
