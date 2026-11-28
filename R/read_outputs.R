# ---- from read_APEX_output.R ------------------------------------------


read_nutrient_wate_balances <- function(filepath = NULL, 
                                  balances_APEX = "water Balance"){
  lines <- read_lines(filepath)
  balances_APEX <- tolower(balances_APEX)
  
  if(balances_APEX == "water balance"){
  position <- grep("WATER BALANCE", lines)
  endpost <- abs(grep("N BALANCE", lines)-grep("WATER BALANCE", lines))-2
  endpost[length(endpost)] <- utils::tail(abs(grep("TOTAL SEDIMENT BALANCE", lines)-grep("WATER BALANCE", lines)),1)-4
  
  sites <- tibble("id" = lines[grep("WATER BALANCE", lines)] |> str_split("ID=", simplify = T )  |> as_tibble() |> 
                    mutate_all(str_trim)  |>  pull(2),
                  "n_max"  = endpost) |>  mutate(id =  ifelse(id == "", "Total",id ))
  }else if(balances_APEX == "n balance"){
  position <- grep("N BALANCE", lines)
  endpost <- abs(utils::head(grep("N BALANCE", lines),-1)-grep("C BALANCE", lines))-2
  endpost <-  c(endpost,abs(grep("TOTAL N BALANCE", lines)-grep("TOTAL WATER BALANCE", lines))-4)
    
  sites <- tibble("id" = lines[grep("WATER BALANCE", lines)] |> str_split("ID=", simplify = T )  |> as_tibble() |> 
                      mutate_all(str_trim)  |>  pull(2),
                    "n_max"  = endpost) |>  mutate(id =  ifelse(id == "", "Total",id )) 
  }else if(balances_APEX == "c balance"){
    position <- grep("C BALANCE", lines)
    endpost <- abs(grep("P BALANCE", lines)-grep("C BALANCE", lines))-2
    sites <- tibble("id" = lines[grep("C BALANCE", lines)] |> str_split("ID=", simplify = T )  |> as_tibble() |> 
                      mutate_all(str_trim)  |>  pull(2),
                    "n_max"  = endpost) |>  mutate(id =  ifelse(id == "", "Total",id ))
    
  }else{
    message("balances_APEX must contain 'Soil Water', 'N Balance' or 'C Balance'")
    return(invisible(NULL))
    
  }
    
  idx = 1
  NWBlist = list()
  while (idx <= length(position)) {
    
    APEXOUT.NWB <-  read_fwf(filepath,
                            col_positions = fwf_widths(c(5,rep(c(4,1,13,2),6)),
                                                       c("",rep(c("var","","valeu",""),6))),
                            skip = position[idx],n_max = sites[[idx,'n_max']]) 
    
    APEXOUT.NWB <- tibble(var = unlist(APEXOUT.NWB[grep("var",names(APEXOUT.NWB))]),
                         value = unlist(APEXOUT.NWB[grep("valeu",names(APEXOUT.NWB))]))
    
    NWBlist[[idx]] <-  cbind(sites[idx,1], APEXOUT.NWB[!is.na(APEXOUT.NWB$var),]  |> 
                              column_to_rownames(var = 'var' ) |>  t() |>  data.frame())
    
    NWBlist[[idx]]  <- NWBlist[[idx]]  |> mutate(across(2:ncol(NWBlist[[idx]]), as.double)) |>  tibble()
    idx = idx +1
    
  }
  
  NWBvaleus  <- bind_rows(NWBlist)
  return(NWBvaleus)
  
}

read_output_files <- function(file_path) {

  out_type <- tools::file_ext(file_path)
  
  pos_colnames <- switch(out_type,
                       'ACY' = 8,
                       'SAD' = 9,
                       'AWP' = 9,
                       'DHS' = 8,  
                       'DWS' = 8,
                       'ASA' = 8,
                       stop("Unsupported output type."))

  col_names <- read_lines(file_path, skip = pos_colnames, n_max = 1) |> 
    str_squish() |> 
    str_split("\\s+") |>
    unlist() |>
    # magrittr::extract(., -1) |> 
    str_replace("#", "s") |>
    str_replace("/", ".")
  
  col_widths <- switch(out_type,
                       'ACY' = c(9, 8, 5, 5, 5, rep(10, length(col_names) - 5)),
                       'SAD' = c(9, 8, 5, 5, 5, rep(10, length(col_names) - 5)),
                       'AWP' = c(9, rep(12, length(col_names) - 1)),
                       'DHS' = c(5, 4, 4, rep(12, length(col_names) - 3)),
                       'DWS' = c(5, 4, 4, rep(12, length(col_names) - 3)),
                       'ASA' = c(9, 8, 5, 4, rep(12, length(col_names) - 4)),
                       stop("Unsupported output type.")
  )
  
  col_positions <- fwf_widths(col_widths)
  col_min <- col_positions$begin + 1
  col_max <- col_positions$end
  
  # Read the fixed-width file with the computed column positions
  file_out <- read_fwf(file_path, fwf_positions(col_min, col_max, col_names), skip = pos_colnames + 1)
  
  return(file_out)
}

