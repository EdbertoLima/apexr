# ---- from write_DLY.R -------------------------------------------------



read_DLY <- function(project_path = NULL, apex_file = NULL){
  
  fmt_APEXDLY <- tibble(Parameter = c('YEAR', 'MONTH', 'DAY', 'SRAD', 'TMAX', 'TMIN', 'PRCP', 'RHUM', 'WIND'),
                        ColMin = c(3,7,11,15,21,27,33,39,45),
                        ColMax = c(6,10,14,20,26,32,38,44,50))
  
  APEXDLY <-  read_fwf(paste(project_path,apex_file,sep = "/"),
                       fwf_positions(fmt_APEXDLY$ColMin,
                                     fmt_APEXDLY$ColMax, fmt_APEXDLY$Parameter))
  
  return(APEXDLY)
}

write_DLY <- function(weather_df, file_name = NULL, dateformat = "%m-%d-%Y" ){
  
  
  fmt_tbl <- load_structure("file_str_DLY.R")
  
  if (!all(c('DATE','PRCP') %in% colnames(weather_df)) & 
      !all(c('YEAR','MONTH','DAY','PRCP') %in% colnames(weather_df))) {
  message("Historical daily weather data required Year, Month, Day and Precipitation")
  return(invisible(NULL))
      }
  
  if(c('DATE') %in% colnames(weather_df) & !all(c('YEAR','MONTH','DAY') %in% colnames(weather_df))){
    weather_df <-  weather_df |>
                      mutate(DATE = as.Date(DATE,dateformat),
                             YEAR = lubridate::year(DATE),
                             MONTH = lubridate::month(DATE),
                             DAY = lubridate::day(DATE)) |>
      select(any_of(fmt_tbl$Parameter))

  }else{
   
    weather_df <- weather_df |>  select(any_of(fmt_tbl$Parameter))

  }

  format_column <- function(col_data, fmt, col_min, col_max) {
    width <- col_max - col_min + 1
    formatted_col <- sprintf(fmt, col_data)
    formatted_col <- str_pad(formatted_col, width = width, side = "left")
    return(formatted_col)
  }
  
  fmt_tbl <- fmt_tbl |> filter(Parameter %in% colnames(weather_df))
  
  for (i in 1:nrow(fmt_tbl)) {
    param <- fmt_tbl$Parameter[i]
    fmt <- fmt_tbl$fortran[i]
    col_min <- fmt_tbl$ColMin[i]
    col_max <- fmt_tbl$ColMax[i]
    
    weather_df[[param]] <- format_column(weather_df[[param]], fmt, col_min, col_max)
  }
  weather_df <- weather_df %>%
    mutate(YEAR = str_pad(YEAR, width = fmt_tbl$ColMax[fmt_tbl$Parameter == "YEAR"] , side = "left"))
  
  formatted_weather <- weather_df %>%
                       unite("formatted_row", all_of(fmt_tbl$Parameter), sep = "") |>  pull(1)
  
  # return(formatted_weather)
  
  write_lines(formatted_weather, file_name)
}

