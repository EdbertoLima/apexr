# ---- from model_performance.R -----------------------------------------

compute_model_performance <- function(simData, obsData, variable_name = NA, join_by = "DATE", aggregate_by = "daily"){
  

  sim_col <- paste0(variable_name, ".sim")
  obs_col <- paste0(variable_name, ".obs")
  
  tbl_data <- simData %>%
    select(all_of(colnames(obsData))) |> 
    right_join(obsData, by = join_by, suffix = c(".sim", ".obs"),unmatched = "drop") 
  
  if(aggregate_by == "monthly"){
    tbl_data <- tbl_data |>  mutate(Year = year(DATE),
                                    Month = month(DATE)) |> 
                                    group_by(Year,Month) |> 
                                    summarise_at(vars(sim_col,obs_col),
                                                 sum)
  }else if(aggregate_by == "yearly"){
    tbl_data <- tbl_data |>  mutate(Year = year(DATE),
                                    Month = month(DATE)) |> 
      group_by(Year) |> 
      summarise_at(vars(sim_col,obs_col), sum)
    
  }else if(aggregate_by == "all"){
    
    model_performance <- list()
    
    model_performance$daily <- tbl_data |> 
      summarise(
        # mean_obs = mean(.data[[obs_col]], na.rm = TRUE),
        mean_sim = mean(.data[[sim_col]], na.rm = TRUE),
        NSE = ifelse(sd(tbl_data[[sim_col]],na.rm = TRUE) == 0, NA, hydroGOF::NSE(.data[[sim_col]], .data[[obs_col]], na.rm = TRUE)),
        pbias = ifelse(sd(.data[[sim_col]],na.rm = TRUE) == 0, NA, hydroGOF::pbias(.data[[sim_col]], .data[[obs_col]], na.rm = TRUE)),
        KGE = ifelse(sd(.data[[sim_col]],na.rm = TRUE) == 0, NA, hydroGOF::KGE(.data[[sim_col]], .data[[obs_col]], na.rm = TRUE)),
        rmse = ifelse(sd(.data[[sim_col]],na.rm = TRUE) == 0, NA, hydroGOF::rmse(.data[[sim_col]], .data[[obs_col]], na.rm = TRUE)),
        d = ifelse(sd(.data[[sim_col]],na.rm = TRUE) == 0, NA, hydroGOF::d(.data[[sim_col]], .data[[obs_col]], na.rm = TRUE)),
        .groups = 'drop'  # Ensures no grouping is kept in the output
      ) |>   mutate(Aggregation = "daily")
    
    model_performance$monthly <- tbl_data |>  mutate(Year = year(DATE),
                                                  Month = month(DATE)) |> 
     
      group_by(Year,Month) |> 
      summarise_at(vars(sim_col,obs_col), sum) |> 
      # filter(!is.na(PET.sim)) |> 
      ungroup() |> 
      summarise(
        # mean_obs = mean(.data[[obs_col]], na.rm = TRUE),
        mean_sim = mean(.data[[sim_col]], na.rm = TRUE),
        NSE = ifelse(sd(tbl_data[[sim_col]],na.rm = TRUE) == 0, NA, hydroGOF::NSE(.data[[sim_col]], .data[[obs_col]], na.rm = TRUE)),
        pbias = ifelse(sd(.data[[sim_col]],na.rm = TRUE) == 0, NA, hydroGOF::pbias(.data[[sim_col]], .data[[obs_col]], na.rm = TRUE)),
        KGE = ifelse(sd(.data[[sim_col]],na.rm = TRUE) == 0, NA, hydroGOF::KGE(.data[[sim_col]], .data[[obs_col]], na.rm = TRUE)),
        rmse = ifelse(sd(.data[[sim_col]],na.rm = TRUE) == 0, NA, hydroGOF::rmse(.data[[sim_col]], .data[[obs_col]], na.rm = TRUE)),
        d = ifelse(sd(.data[[sim_col]],na.rm = TRUE) == 0, NA, hydroGOF::d(.data[[sim_col]], .data[[obs_col]], na.rm = TRUE)),
        .groups = 'drop'  # Ensures no grouping is kept in the output
      ) |> 
      mutate(Aggregation = "monthly")
    
    model_performance$yearly <- tbl_data |>  mutate(Year = year(DATE),
                                                     Month = month(DATE)) |> 
                                                group_by(Year) |> 
                                                summarise_at(vars(sim_col,obs_col), sum) |> 
      ungroup() |> 
      summarise(
        # mean_obs = mean(.data[[obs_col]], na.rm = TRUE),
        mean_sim = mean(.data[[sim_col]], na.rm = TRUE),
        NSE = ifelse(sd(tbl_data[[sim_col]],na.rm = TRUE) == 0, NA, hydroGOF::NSE(.data[[sim_col]], .data[[obs_col]], na.rm = TRUE)),
        pbias = ifelse(sd(.data[[sim_col]],na.rm = TRUE) == 0, NA, hydroGOF::pbias(.data[[sim_col]], .data[[obs_col]], na.rm = TRUE)),
        KGE = ifelse(sd(.data[[sim_col]],na.rm = TRUE) == 0, NA, hydroGOF::KGE(.data[[sim_col]], .data[[obs_col]], na.rm = TRUE)),
        rmse = ifelse(sd(.data[[sim_col]],na.rm = TRUE) == 0, NA, hydroGOF::rmse(.data[[sim_col]], .data[[obs_col]], na.rm = TRUE)),
        d = ifelse(sd(.data[[sim_col]],na.rm = TRUE) == 0, NA, hydroGOF::d(.data[[sim_col]], .data[[obs_col]], na.rm = TRUE)),
        .groups = 'drop'  # Ensures no grouping is kept in the output
      ) |> 
      mutate(Aggregation = "yearly")
    
    
    tbl_data <- bind_rows(
      model_performance$daily,
      model_performance$monthly,
      model_performance$yearly
    )

    
    }else{
  

  tbl_data <-  tbl_data |> 
    summarise(
      # mean_obs = mean(.data[[obs_col]], na.rm = TRUE),
      mean_sim = mean(.data[[sim_col]], na.rm = TRUE),
      NSE = ifelse(sd(tbl_data[[sim_col]],na.rm = TRUE) == 0, NA, hydroGOF::NSE(.data[[sim_col]], .data[[obs_col]], na.rm = TRUE)),
      pbias = ifelse(sd(.data[[sim_col]],na.rm = TRUE) == 0, NA, hydroGOF::pbias(.data[[sim_col]], .data[[obs_col]], na.rm = TRUE)),
      KGE = ifelse(sd(.data[[sim_col]],na.rm = TRUE) == 0, NA, hydroGOF::KGE(.data[[sim_col]], .data[[obs_col]], na.rm = TRUE)),
      rmse = ifelse(sd(.data[[sim_col]],na.rm = TRUE) == 0, NA, hydroGOF::rmse(.data[[sim_col]], .data[[obs_col]], na.rm = TRUE)),
      d = ifelse(sd(.data[[sim_col]],na.rm = TRUE) == 0, NA, hydroGOF::d(.data[[sim_col]], .data[[obs_col]], na.rm = TRUE)),
      .groups = 'drop'  # Ensures no grouping is kept in the output
    )
    }
  
  return(tbl_data)
  
}







