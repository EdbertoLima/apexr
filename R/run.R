# ---- from run_APEX1501.R ----------------------------------------------

build_APEX_run <- function(input,
                           cc_projections,
                           print_daily,
                           rewrite_MGT,
                           performance_estimators,
                           copy_inputs,
                           save_outputs,
                           output_ext, 
                           date_filter,
                           filter_by_OPC,
                           obs_dataframe,
                           output_name_cc, 
                           ncores,
                           post_run = NULL,
                           timeout = 90) {
  if (!is.null(post_run) && !is.function(post_run)) stop("post_run must be a function or NULL", call. = FALSE)
  if(is.null(ncores)){
    ncores = parallelly::availableCores(omit = 1)
  }
  APEXInputs <- input
  # resolve the executable once on the master; workers receive an absolute path
  APEXInputs$APEX_exe <- apex_command(APEXInputs$APEX_exe)
  
  APEXInputs$thread_idx <- 1L
  # APEXInputs$sampleSize <- sampleSize
  APEXInputs$print_daily <- print_daily
  APEXInputs$rewrite_MGT <- rewrite_MGT
  APEXInputs$performance_estimators <- performance_estimators 
  APEXInputs$obs_dataframe <- obs_dataframe
  APEXInputs$cc_projections <- cc_projections
  
  APEXInputs$date_filter <- date_filter  
  APEXInputs$copy_inputs  <- copy_inputs 
  # APEXInputs$save_outputs  <- save_outputs
  APEXInputs$save_outputs  <- save_outputs  
  APEXInputs$output_ext  <- output_ext
  APEXInputs$filter_by_OPC <- filter_by_OPC
  APEXInputs$output_name_cc <- output_name_cc
  APEXInputs$post_run <- post_run
  APEXInputs$timeout <- timeout
  

  if(is.null(nrow(input$gsa_method$sample_matrices$sampling_object$X))){
    APEXInputs$sampleSize <- 1
    run_APEX1501(APEXInputs)
  }else{
    APEXInputs$sampleSize <-  nrow(input$gsa_method$sample_matrices$sampling_object$X)
    parallel_runer(APEXInputs, ncores)
  }
}

#### Parallel functions  ####


parallel_runer <- function(APEXInputs,
                           ncores = parallelly::availableCores(omit = 1)) {
  
  # Setups inputs for parallel computation.
  ncores <- ifelse(APEXInputs$sampleSize < ncores ,
                   APEXInputs$sampleSize ,
                   ncores)
  
  APEXParalell <- seq_to_parallel(APEXInputs, ncores)
  
  cl <- parallelly::makeClusterPSOCK(
    ncores,
    default_packages = c("datasets", "utils", "grDevices", "graphics",
                         "stats", "methods", "apexr")
  )
  
  parallel::clusterEvalQ(cl, requireNamespace("apexr", quietly = TRUE))
  
  # parallel::clusterExport(
  #   cl,
  #   list('run_APEX1501', 'read_APEXFiles', 'write_apex_files')
  # )
  
  parallel::parLapply(cl, APEXParalell, run_APEX1501)
  parallel::stopCluster(cl)

  # run_APEX1501(APEXParalell[1])
  #Removing clone folders...
  
  thread_idx = 1L
  folder_name_thread <- 1L
  while (thread_idx <= ncores) {
    folder_name_thread <- paste(APEXInputs$run_path,
                                "_thread",
                                toString(thread_idx),
                                sep = "")
    unlink(folder_name_thread, recursive = TRUE)
    thread_idx = thread_idx + 1L
  }
  
  
  
}

seq_to_parallel <- function(APEXInputs, ncores) {
  # Prepares inputs for parallel computation.
  
  batch_size_average <- ifelse(APEXInputs$sampleSize / ncores < 1L,
                               1L,
                               floor(APEXInputs$sampleSize / ncores))
  solid_length <- batch_size_average * ncores
  batch_start_idx <- seq(1L, solid_length, by = batch_size_average)
  batch_end_idx <- batch_start_idx - 1L
  batch_end_idx <- batch_end_idx[-1L]
  batch_end_idx[length(batch_end_idx) + 1L] <- APEXInputs$sampleSize
  
  APEXParalell <- list(APEXInputs)
  
  j = 1L
  while (j <= length(batch_start_idx)) {
    APEXParalell[[j]] <- APEXInputs
    APEXParalell[[j]]["thread_idx"] <- batch_start_idx[j]
    APEXParalell[[j]]["sampleSize"] <- batch_end_idx[j]
    j = j + 1L
  }
  # Creating multiple project folders for parallel computation
  folder_name_thread <- APEXInputs$run_path
  file_path_from <- paste(
    APEXInputs$run_path,
    "/",
    list.files(APEXInputs$run_path),
    sep = ""
  )
  thread_idx = 1L
  
  while (thread_idx <= ncores) {
    folder_name_thread[thread_idx] <- paste(APEXInputs$run_path,
                                            "_thread",
                                            toString(thread_idx),
                                            sep = "")
    file_path_to <- paste(
      APEXInputs$run_path,
      "_",
      "thread",
      toString(thread_idx),
      "/",
      list.files(APEXInputs$run_path),
      sep = ""
    )
    
    dir.create(folder_name_thread[thread_idx])
    
    file.copy(file_path_from, file_path_to, overwrite = TRUE)
    APEXParalell[[thread_idx]]["run_path"] <- folder_name_thread[thread_idx]
    thread_idx = thread_idx + 1L
  }
  return(APEXParalell)
}

#### run_APEX1501 ####
# APEXInputs <- APEXParalell[[1]]
run_APEX1501 <- function(APEXInputs) {
  
  thread_idx <- APEXInputs$thread_idx
  save_file <- APEXInputs$save_file
  folder_path_src <- APEXInputs$save_path 
  folder_path_project <- APEXInputs$run_path
  sampleSize <- APEXInputs$sampleSize
  print_daily <- APEXInputs$print_daily

  cc_projections <- APEXInputs$cc_projections
  # rewrite_MGT <- APEXInputs$cc_projections$mgtrulefile
  date_filter <-  APEXInputs$date_filter
  performance_estimators <-  APEXInputs$performance_estimators
  obs_dataframe <-  APEXInputs$obs_dataframe
  copy_inputs <-  APEXInputs$copy_inputs  
  output_ext <-  APEXInputs$output_ext
  filter_by_OPC <-  APEXInputs$filter_by_OPC
  output_name_cc <- APEXInputs$output_name_cc 
  
RefFiles <- APEXInputs$input_files |> pull(ID)

  for(name in RefFiles) {
    assign(name, APEXInputs$input_files[[which(APEXInputs$input_files$ID == name),2]], 
            envir = environment()
           )
  }

uncertainParameters <- list(
                            parmcom = APEXInputs$gsa_method$sample_matrices$ParmcomParams, 
                            apexcont = APEXInputs$gsa_method$sample_matrices$apexcontParms,
                            soilcom = APEXInputs$gsa_method$sample_matrices$soilcomParms,
                            cropcom = APEXInputs$gsa_method$sample_matrices$cropcomParms,
                            ccprojection = APEXInputs$gsa_method$sample_matrices$ccprojection,
                            block = APEXInputs$gsa_method$sample_matrices$block)
# a run without a parameter sample has no parameter lists: treat them as empty (ncol() == 0)
uncertainParameters <- lapply(uncertainParameters, function(x) if (is.null(x)) tibble::tibble() else x)

definition_data <- APEXInputs$gsa_method$sample_matrices$definition

while (thread_idx <= sampleSize[1]) {
    if (!is.null(definition_data)) {
      if (ncol(uncertainParameters$parmcom) != 0) {
        
        params_to_write <- list()
        params_to_write$values <- as.data.frame(APEXInputs$gsa_method$sample_matrices$sampling_object$X[thread_idx,] |>  dplyr::select(colnames(uncertainParameters$parmcom)))
        colnames(params_to_write$values) <- colnames(uncertainParameters$parmcom)
        params_to_write$definition <- as.data.frame(definition_data[which(definition_data$par_name %in% colnames(params_to_write$values)), 'change'] |> t())
        colnames(params_to_write$definition) <- colnames(uncertainParameters$parmcom)
        
        write_apex_files(
          uncertain_param = params_to_write,
          apex_file = file.path(folder_path_project,FPARM),
          backup_apex_file = file.path(folder_path_src,'backup_files',FPARM),
          definition_file = "file_str_PARM1501.R"
        )
      }
      if (ncol(uncertainParameters$apexcont) != 0) {
        params_to_write <- list()
        params_to_write$values <- as.data.frame(APEXInputs$gsa_method$sample_matrices$sampling_object$X[thread_idx,] |>  dplyr::select(colnames(uncertainParameters$apexcont)))
        colnames(params_to_write$values) <- colnames(uncertainParameters$apexcont)
        params_to_write$definition <- as.data.frame(definition_data[which(definition_data$par_name %in% colnames(params_to_write$values)), 'change'] |> t())
        colnames(params_to_write$definition) <- colnames(uncertainParameters$apexcont)
        
        write_apex_files(
          uncertain_param = params_to_write,
          apex_file = file.path(folder_path_project,APEXCONT),
          backup_apex_file = file.path(folder_path_src,'backup_files',APEXCONT),
          definition_file = "file_str_APEXCONT.R"
        )
      }
      if (ncol(uncertainParameters$soilcom) != 0) {
        params_to_write <- list()
        params_to_write$values <- as.data.frame(APEXInputs$gsa_method$sample_matrices$sampling_object$X[thread_idx,] |>  dplyr::select(colnames(uncertainParameters$soilcom)))
        colnames(params_to_write$values) <- colnames(uncertainParameters$soilcom)
        params_to_write$definition <- as.data.frame(definition_data[which(definition_data$par_name %in% colnames(params_to_write$values)), 'change'] |> t())
        colnames(params_to_write$definition) <- colnames(uncertainParameters$soilcom)

        params_to_write$Filter <- as.data.frame(definition_data[which(definition_data$par_name %in% colnames(params_to_write$values)), 'LAYER'] |>
                                                mutate(LAYER = str_remove(LAYER, "%in% ")) |> t())
        colnames(params_to_write$Filter) <- colnames(uncertainParameters$soilcom)
        params_to_write$parameter <- as.data.frame(definition_data[which(definition_data$par_name %in% colnames(params_to_write$values)), 'parameter']|> t())
        colnames(params_to_write$parameter) <- colnames(uncertainParameters$soilcom)
        
       write_apex_files(
          uncertain_param = params_to_write,
          apex_file = file.path(folder_path_project,SOL),
          backup_apex_file = file.path(folder_path_src,'backup_files',SOL),
          definition_file = "file_str_SOIL.R"
        )
      }  
      if (ncol(uncertainParameters$cropcom) != 0) {
        params_to_write <- list()
        params_to_write$values <- as.data.frame(APEXInputs$gsa_method$sample_matrices$sampling_object$X[thread_idx,] |>  dplyr::select(colnames(uncertainParameters$cropcom)))
        colnames(params_to_write$values) <- colnames(uncertainParameters$cropcom)
        params_to_write$definition <- as.data.frame(definition_data[which(definition_data$par_name %in% colnames(params_to_write$values)), 'change'] |> t())
        colnames(params_to_write$definition) <- colnames(uncertainParameters$cropcom)
        
        params_to_write$Filter <- as.data.frame(definition_data[which(definition_data$par_name %in% colnames(params_to_write$values)), 'CROP'] |>
                                                t())
        colnames(params_to_write$Filter) <- colnames(uncertainParameters$cropcom)
        params_to_write$parameter <- as.data.frame(definition_data[which(definition_data$par_name %in% colnames(params_to_write$values)), 'parameter']|> t())
        colnames(params_to_write$parameter) <- colnames(uncertainParameters$cropcom)

        write_apex_files(
          uncertain_param = params_to_write,
          apex_file = file.path(folder_path_project,FCROP),
          backup_apex_file = file.path(folder_path_src,'backup_files',FCROP),
          definition_file = "file_str_APEXPLANT.R"
        )
      }
      
      if (ncol(uncertainParameters$ccprojection) != 0) {
        
        weatherFile <- as.data.frame(APEXInputs$gsa_method$sample_matrices$sampling_object$X[thread_idx,] |>
                                    dplyr::select('ccprojection'))
        
        df.cc <-  readr::read_delim(base::unz(file.path(folder_path_project,cc_projections$ccfile),weatherFile),
                          delim = '\t',
                          col_names = c("YEAR","JDAY","TMIN","TMAX","PRCP","SRAD"),
                          col_select = 1:6) |>
        dplyr::mutate(leapyear = lubridate::leap_year(YEAR))
        
        leapyears <- df.cc |>
                      filter(leapyear == TRUE, JDAY == 365) |> 
                      mutate(JDAY = 366)
        
        df.cc <- rbind(df.cc,leapyears) |>
                    filter(YEAR %in% 1981:2090) %>% 
                    mutate(DATE =  as.Date(as.numeric(JDAY),
                                           origin =  as.Date(as.character(paste0(YEAR,'01','01')), format = "%Y%m%d")-1), 
                           MONTH = month(DATE),
                           DAY = day(DATE)) %>% 
                    select(YEAR,MONTH,DAY,SRAD,TMAX,TMIN,PRCP,DATE,JDAY) |> 
                    arrange(DATE)
        
        hist_date <- read_DLY(folder_path_project, DLY) |> 
                      mutate(DATE =  as.Date(paste(YEAR,MONTH,DAY,sep = "-"))) |> filter(DATE < min(df.cc$DATE))
        
        common_columns <- intersect(colnames(df.cc), colnames(hist_date)) 
        
  
        # Combine the data frames using rbind
        combined_data <- rbind(hist_date[, common_columns], df.cc[, common_columns]) |> 
                          select(YEAR,MONTH,DAY,SRAD,TMAX,TMIN,PRCP,DATE) |> 
                          arrange(DATE)
        # optional scenario CO2 (ICO2 = 2): written to the CO2 column of the daily weather file; humidity and
        # wind are not in the projections and are kept as zero placeholders (use NGN = 23 so APEX generates them)
        if (!is.null(cc_projections$co2)) {
          co2 <- as.data.frame(cc_projections$co2)
          hit <- names(co2)[-1][vapply(names(co2)[-1], function(n) grepl(n, weatherFile$ccprojection, fixed = TRUE), logical(1))]
          if (!length(hit)) stop("no CO2 column matches ", weatherFile$ccprojection, call. = FALSE)
          combined_data$RHUM <- 0
          combined_data$WIND <- 0
          combined_data$CO2I <- co2[[hit[1]]][match(combined_data$YEAR, co2[[1]])]
          if (anyNA(combined_data$CO2I)) stop("CO2 table does not cover all simulated years", call. = FALSE)
        }
        
        
        write_DLY(combined_data, file_name = file.path(folder_path_project,DLY))
        # con <- file(file.path(folderPathProject,labelDLY), "w")
        # writeLines(df.cc,  con)  # Writing the data to MGT
        # close(con)
      }
      if(!is.null(cc_projections)){
     
      
      if( cc_projections$update_OPC == TRUE) {

    
        
        def_OPSC <- getApexTables(tblName ='OPSC')$OPSC
        fmt_OPSC <- tibble(def_OPSC |> select(Parameter,Default,Line,ColMin,ColMax) |>
                             filter(ColMin > 0))[-1,]

        APEXDLY  <- read_APEXDLY(folder_path_project, DLY)
        
        variables <- DLY2WEATHERVAR(APEXDLY)
        var_api <- variable_decay(variable = variables$pcp, n_steps = -5, decay_rate = 0.8)
        variables <- add_variable(variables ,data = var_api, name = "api")


        mgtrule <- file.path(folder_path_project,cc_projections$OPC_rulefile)

        var_list <- variables
        mgt_lkp <- read_mgt_lkp(mgtrule,folder_path_project)

        schedule <- mgt_lkp$mgt_code
        schedule_text <- mgt_lkp$mgt_text
        parameter_lookup <- mgt_lkp$lookup

        opsc <- schedule_operation(mgt_schedule = schedule, variables = var_list,   lookup = parameter_lookup,
                                   start_year = APEXInputs$simulation_period$start_date, 
                                   end_year =  APEXInputs$simulation_period$end_date,
                                   folder_path_project, project_name = "")

        opsc <- opsc$schedule |>
          mutate(YEAR = year(date) - min(year(date))+1,
                 MONTH = month(date),
                 DAY = day(date),
                 .before =1) |>
          select(-c(date,filter_attribute))


        str_format <- c(JX1 = "%3i", JX2 = "%3i", JX3 = "%3i",
                        JX4  = "%5i",JX5  = "%5i",JX6  = "%5i",JX7  = "%5i",
                        OPV1 = "%8.2f",OPV2 = "%8.2f",OPV3 = "%8.2f",OPV4 = "%8.2f",
                        OPV5 = "%8.2f", OPV6 = "%8.2f",OPV7 = "%8.2f", OPV8 = "%8s")

        str_format_Line2 <- c(LUN = "%4i", IAUI = "%4i", IAUF  = "%4i",
                              IAMF  = "%4i",ISPF   = "%4i",ILQF  = "%4i",IAUL  = "%4i")


        schedule_txt <- map2_df(str_format, opsc, ~sprintf(.x,.y)) %>%
          apply(., 1, paste, collapse = "") %>%
          str_replace_all(., "NA", "  ")


        head <- fmt_OPSC[1:7,] |> select(1,2) |>
          t()  |>
          as.data.frame() %>%
          stats::setNames(.[1,]) |>
          slice(-1)|>
          mutate_all(as.integer)

        head[1,1] <- 3 ### should be changed in the future

        head_OPSC <- map2_df(str_format_Line2, head, ~sprintf(.x,.y)) %>%
          apply(., 1, paste, collapse = "") %>%
          str_replace_all(., "NA", "  ")

        writeLines(c("",head_OPSC,schedule_txt), file.path(folder_path_project,OPC))


      }
      }
    }

# Run APEX ----------------------------------------------------------------

    setwd(folder_path_project)
    clean.outputfiles(folder_path_project)
    system.out <- utils::capture.output(runProcess <- 
                                          run(apex_command(APEXInputs$APEX_exe),
      echo = TRUE,
      timeout = if (is.null(APEXInputs$timeout)) 90 else APEXInputs$timeout,
      error_on_status = FALSE
    ))
    
    if(copy_inputs == TRUE & !is.null(definition_data)){
       
      files_df <- tibble(inputs = c(definition_data |> pull(file_name) |>  unique())) |> 
        mutate(files = case_when(inputs == 'PARM1501' ~ FPARM,
                                 inputs == 'APEXCONT' ~ APEXCONT, 
                                 inputs == 'SOILCOM' ~ SOL, 
                                 inputs == 'CROPCOM' ~ FCROP,
                                 TRUE ~ "NA"
        ),
        folder = case_when(inputs == 'PARM1501' ~ 'PARM',
                           inputs == 'APEXCONT' ~ 'CONT', 
                           inputs == 'SOILCOM' ~ 'SOIL', 
                           inputs == 'CROPCOM' ~ 'PLANT',
                           TRUE ~ "NA"
        ),
        filename = basename(tools::file_path_sans_ext(files)),
        ext = tools::file_ext(files))

      files_df  |> 
        rowwise() |> 
        mutate(
          source_file = file.path(folder_path_project, files),
          target_folder = file.path(folder_path_src,'modified_inputs', folder),
          target_file = file.path(target_folder, paste0(filename, "_", toString(thread_idx) , ".", ext))
        ) |>
        (\(df) {
          purrr::walk2(df$source_file, df$target_file, ~{
            # Create the target folder if it doesn't exist
            fs::dir_create(dirname(.y))
            # Copy and rename the file
            file_copy(.x, .y, overwrite = TRUE)
          })
        })()
    }
   

    setwd(folder_path_src)
    
# Check and export outputs ------------------------------------------------
    add_column_to_df <- function(df, column_name, value) {
      df |> mutate(!!column_name := value)|>
        select(!!column_name, everything())
    }
    
    file_extensions <- c("OUT", "MAN", "SUS", "ASA", "SWT", "DPS", "MSA", "AWP", "DHY", "WSS", "SAD", 
                         "HYC", "DRS", "BUF", "MWS", "DWS", "AWS", "DGZ", "DUX", "DDD", "ACN", "DCN", 
                         "SCX", "ACY", "EFR", "EHY", "APS", "MSW", "DPW", "SPS", "ACO", "SWN", "SAO", 
                         "RCH", "ERX", "DMR", "STR", "MRH", "MGZ", "DNC", "DHS", "MSX", "DGN", "DPD", 
                         "ASL", "MS5", "AS5", "SUM", "SOT")

    printOutputs <- toupper(output_ext)
    file_extensions <- file_extensions[file_extensions %in% printOutputs]

    file_check <- paste(folder_path_project,"/",save_file,".",file_extensions,sep = "")
    file_check  <- file.exists(file_check)
    
      if(isTRUE(runProcess$timeout) | !identical(as.integer(runProcess$status), 0L) | all(file_check) == FALSE) { # was: tail(system.out,1) != "\r" (Windows-exe specific)
      if(all(file_check) == FALSE) {
        Errorout <- tibble::tibble(run_idx = paste0("idx_", toString(thread_idx)),
                                   ErrorLog = "One or more output files are missing")
      } else if (runProcess$timeout == TRUE) {
        Errorout <- tibble::tibble(run_idx = paste0("idx_", toString(thread_idx)),
                                   ErrorLog = "Process timed out")
      } else{
        Errorout <- tibble::tibble(
          run_idx = paste0("idx_", toString(thread_idx)),
          ErrorLog = utils::tail(system.out, 1)
        )
      }
      # cat(Errorout)

      path.sql <- paste(folder_path_src,
                        "/",'outputs',"/",  save_file,basename(folder_path_project) |>  str_remove("TxtInOut_"),".sqlite",sep = "")

      apex_db <- RSQLite::dbConnect(SQLite(), path.sql)
      RSQLite::dbClearResult(RSQLite::dbSendQuery(apex_db, "PRAGMA busy_timeout=500;"))
      dbWriteTable(
        conn = apex_db,
        name = 'ERROLOG',
        value = Errorout,
        append = TRUE
      )
      dbDisconnect(apex_db)
      thread_idx = thread_idx + 1L
      next
    }
    # optional user hook, e.g. extract a few dates from a large daily file before the run folder is reused
    if (is.function(APEXInputs$post_run)) {
      APEXInputs$post_run(run_dir = folder_path_project, save_file = save_file,
                          run_idx = thread_idx, save_path = folder_path_src)
    }
    ext_main_files <- NULL
    for (ext in unique(file_extensions)) {
      if (ext %in% c("DPS", "DHY", "SAD", "DRS",  "DWS", "DGZ", "DUX", "DDD", "DCN", "DPW", "DMR", "DNC", "DHS", "DGN", "DPD") &
          print_daily == FALSE) {
        next
      } else{
        ext_main_files <- c(ext,ext_main_files)
        files_to_copy <- paste(folder_path_project, "/", save_file, ".", ext, sep = "")
        new_file_path <- paste(folder_path_src, "/","outputs", "/", ext , "/", save_file, "_", toString(format(thread_idx, scientific = F)), ".", ext, sep = "")
        file.copy(files_to_copy,
                  new_file_path,
                  recursive = TRUE,
                  overwrite = TRUE)
      }
    }
    
    DAILY_OUTPUT <- list()

    if('SAD' %in% printOutputs & filter_by_OPC == TRUE ){
      
      SAD <- read_output_files(file.path(folder_path_project, paste(save_file, "SAD", sep = "."))) |> 
        mutate(
          DATE = as.Date(paste0(sprintf("%04d", Y),"-",sprintf("%02d", M),"-",sprintf("%02d", D))),
          jday = format(DATE, "%j"),
          .before = 1
        ) 
      
      
      tbl.CROPCOM <- read_APEXFiles(project_path = folder_path_project, 
                                     apex_file = FCROP,
                                     definition_file = "file_str_APEXPLANT.R")
      tbl.TILLCOM <- read_APEXFiles(project_path = folder_path_project, 
                                        apex_file = FTILL,
                                        definition_file = "file_str_APEXTILL.R")
      tbl.sch_OPC <- read_APEXFiles(project_path = folder_path_project, 
                                    apex_file = OPC,
                                    definition_file = "file_str_MNGT.R")
      
      IYR <- APEXInputs$simulation_period$start_date
      NBYR <- APEXInputs$simulation_period$end_date
      
      
      CROPCALENDAR <- tbl.sch_OPC |>  mutate(YYYY = JX1 + (IYR-1),
                                            DATE = as.Date(paste(YYYY, JX2, JX3, sep = "-")),
                                                                             .before = 1) |>
        left_join(tbl.TILLCOM |>  select(TNUM, TIL, IHC, EQP) |>  
                    mutate(EQP  = trimws(str_replace_all(EQP, pattern =  "\\s+", replacement = " "))
                           ),
        by =  c('JX4' = 'TNUM')) |>
        left_join(tbl.CROPCOM |>  select(CNUM, CPNM, IDC, CROPNAME),
                  by =  c('JX6' = 'CNUM')) |>
        left_join(apex_IHC) |>  dplyr::filter(IHC %in% c(6, 1)) |>  select(YYYY, DATE, JX4, JX6, IHC, EQP, CPNM, Description) |>
        dplyr::filter(YYYY >= IYR) |>
        mutate(Description = case_when(
          IHC == 6 ~ "Planting",
          IHC == 1 ~ "KILL")) |> #distinct(DATE,.keep_all = TRUE) |>
        pivot_wider(names_from = Description, values_from = c(DATE)) |>
        stats::setNames(c('YYYY', 'JX4', 'JX6', 'IHC', 'EQP', 'NAME', "Planting", "KILL")) |>
        fill(Planting, .direction = 'down') |>
        select(NAME, Planting, KILL) |>  drop_na() |>
        group_split(NAME)
        names(CROPCALENDAR) <- sapply(CROPCALENDAR, function(x) x[1, 1])


      CROPCALENDARSAD <- SAD |>
                          group_split(CPNM)

      names(CROPCALENDARSAD) <- sapply(CROPCALENDARSAD, function(x) x[1, 'CPNM'])

      CROPSAD <- list()
      for (ncrop in names(CROPCALENDAR)) {
        tempCROP <- CROPCALENDAR[[ncrop]]
        CROPSAD[[ncrop]] <- NULL
        for(idx in 1:nrow(tempCROP)){
          tempSAD <- CROPCALENDARSAD[[ncrop]] |>
            dplyr::filter(DATE >=  tempCROP$Planting[idx] &  DATE <= tempCROP$KILL[idx])
            CROPSAD[[ncrop]] <- rbind( CROPSAD[[ncrop]],tempSAD)
        }
      }

      CROPSAD <- do.call(rbind,CROPSAD) |> arrange(DATE)

      full_dates <- seq.Date(
        from = as.Date(paste0(IYR, '-01-01')),
        to = as.Date(paste0(NBYR, '-12-31')),
        by = 'day'
      )

      as.Date(setdiff(full_dates, as.Date(CROPSAD$DATE)), origin="1970-01-01")

      BARESAD <- SAD |>
                  dplyr::filter(DATE %in%  as.Date(setdiff(full_dates, as.Date(CROPSAD$DATE)), origin="1970-01-01")) |> group_by(DATE) |>
                  summarise_all(mean) |>
                  mutate(jday = format(DATE, "%j"),
                         CPNM = ifelse(is.na(CPNM), "BARE", CPNM))

      SAD <- rbind(CROPSAD, BARESAD) |>  arrange(DATE)
      CROPCALENDAR <- do.call(rbind,CROPCALENDAR)
      
      DAILY_OUTPUT$SAD <- SAD
      DAILY_OUTPUT$CROPCALENDAR <- CROPCALENDAR
      
      DAILY_OUTPUT$SAD <- SAD |> 
        select(c(Y,HUI, CPNM,BIOM, STL,PRCP,RZSW, VPD, PET, ET, EP, RSPC, EPP)) |> 
        mutate(across(c(HUI,BIOM, STL,PRCP,RZSW, VPD, PET, ET, EP, RSPC, EPP), as.numeric)) |> 
        group_by(Y) |> 
        summarise(across(c(PRCP, VPD, PET, ET, EP, RSPC, EPP), sum, na.rm = TRUE))
      
   
    }else if('SAD' %in% printOutputs){
      
      DAILY_OUTPUT$SAD <- read_output_files(file.path(folder_path_project, paste(save_file, "SAD", sep = "."))) |> 
                            mutate(
                              DATE = as.Date(paste0(sprintf("%04d", Y),"-",sprintf("%02d", M),"-",sprintf("%02d", D))),
                              jday = format(DATE, "%j"),
                              .before = 1
                            )
      
      DAILY_OUTPUT$annualgrowth <- DAILY_OUTPUT$SAD |>
        select(c(Y,HUI, CPNM,BIOM, STL,PRCP,RZSW, VPD, PET, ET, EP, RSPC, EPP)) |>
        mutate(across(c(HUI,BIOM, STL,PRCP,RZSW, VPD, PET, ET, EP, RSPC, EPP), as.numeric)) |>
        group_by(Y, CPNM) |>
        summarise(across(c(RZSW), mean, na.rm = TRUE),
                  across(c(HUI,BIOM, STL), max, na.rm = TRUE))
      
      DAILY_OUTPUT$SAD <- DAILY_OUTPUT$SAD |> 
        select(c(DATE,Y,CPNM,HUI, BIOM, STL,PRCP,RZSW, VPD, PET, ET, EP, RSPC, EPP)) |> 
        mutate(across(c(HUI,BIOM, STL,PRCP,RZSW, VPD, PET, ET, EP, RSPC, EPP), as.numeric)) |> 
        distinct(DATE, PRCP, RZSW, VPD, PET, ET, EP, RSPC, EPP, .keep_all = TRUE)  |> 
        group_by(Y) |> 
        summarise(across(c(PRCP, VPD, PET, ET, EP, RSPC, EPP), sum, na.rm = TRUE),
                  across(c(RZSW), mean, na.rm = TRUE))
      

      # # 
      # DAILY_OUTPUT$SAD <- DAILY_OUTPUT$SAD |> 
      #   select(c(Y,HUI, CPNM,BIOM, STL,PRCP,RZSW, VPD, PET, ET, EP, RSPC, EPP)) |> 
      #   mutate(across(c(HUI,BIOM, STL,PRCP,RZSW, VPD, PET, ET, EP, RSPC, EPP), as.numeric)) |> 
      #   group_by(Y, CPNM) |> 
      #   summarise(across(c(PRCP, VPD, PET, ET, EP, RSPC, EPP), sum, na.rm = TRUE))
      
      
 
    }
    if('DWS' %in% printOutputs){
      DWS <- read_output_files(file.path(folder_path_project, paste(save_file, "DWS", sep = "."))) |> 
                mutate(
                  DATE = as.Date(paste0(sprintf("%04d", Y),"-",sprintf("%02d", M),"-",sprintf("%02d", D))),
                  jday = format(DATE, "%j"),
                  .before = 1
                )
      
      DAILY_OUTPUT$DWS <- DWS 
      
    }
    if(performance_estimators == TRUE & !is.null(obs_dataframe)){
      
      file.out <- obs_dataframe |> pull(Outputfile) |>  unique()
      # join.col <- obs_dataframe |> pull(joincol) |>  unique()
      model_time <- obs_dataframe |> pull(time_step) |>  unique()
      var_name <- obs_dataframe |> pull(variable_name) |>  unique()
      obsData <- obs_dataframe |> select(any_of(c('DATE',var_name)))
      
      model_performance <- compute_model_performance(simData = DAILY_OUTPUT[[file.out]], obsData = obsData , variable_name = var_name,
                                                     aggregate_by = model_time)
      
      DAILY_OUTPUT[[file.out]] <- model_performance
      
    }  

    
    balance_types <- c("water Balance", "n balance", "c balance")
    
    file_path <- file.path(folder_path_project, paste0(save_file, ".OUT"))
    
    files_data <- balance_types |>
                    map(~ read_nutrient_wate_balances(file_path, .x))

    names(files_data) <- balance_types |> str_replace_all("\\s+", "") 
    tbl_balance <- files_data |>
      map(~ add_column_to_df(.x, 'run_idx', paste0("idx_", toString(thread_idx))))
    
    # print_files_extensions
    
 
    file_extensions <- ext_main_files[ext_main_files %in% c("ACY","AWP","ASA")] 
    
    file_path <- file_extensions |>
                 map(~ file.path(folder_path_project, paste(save_file, ., sep = ".")))
    
    files_data <-  file_path |> 
                       map(~ read_output_files(.))
    files_data <- set_names(files_data, file_extensions)
   
    main_out <- files_data |>
      map(~ add_column_to_df(.x, 'run_idx', paste0("idx_", toString(thread_idx))))
    
    path.sql <- file.path(folder_path_src, 'outputs',
                          paste0( save_file,"_",str_remove(basename(folder_path_project), "TxtInOut_"),".sqlite")
    )

# Create a sqlite ---------------------------------------------------------

    apex_db <- dbConnect(SQLite(), path.sql)
    dbClearResult(dbSendQuery(apex_db, "PRAGMA busy_timeout=5000;"))
    
    write_to_db <- function(df_list, conn) {
      walk2(.x = df_list,
            .y = names(df_list),~ {dbWriteTable(conn = conn,
                                                name = .y,  # Table name in the database
                                                value = .x, # Data frame to write
                                                append = TRUE  # Append data to the existing table
            )
            }
      )
    }
    
    if(!is.null(DAILY_OUTPUT)){
      DAILY_OUTPUT <- DAILY_OUTPUT |>
        map(~ add_column_to_df(.x, 'run_idx', paste0("idx_", toString(thread_idx))))
      
      if (ncol(uncertainParameters$ccprojection) != 0) {
        DAILY_OUTPUT <- DAILY_OUTPUT |>
          map(~ add_column_to_df(.x, 'cc_Model', weatherFile$ccprojection))
      }
      
      if (ncol(uncertainParameters$block) != 0) {
       
        DAILY_OUTPUT <- DAILY_OUTPUT |>
          map(~ add_column_to_df(.x, 'block',  uncertainParameters$block[[thread_idx,1]]))
      }
      
        write_to_db(DAILY_OUTPUT, apex_db)
    }
    
    if (ncol(uncertainParameters$ccprojection) != 0) {
      main_out <-  main_out |>
        map(~ add_column_to_df(.x, 'cc_Model', weatherFile$ccprojection))      
      

      tbl_balance <-  tbl_balance |>
        map(~ add_column_to_df(.x, 'cc_Model', weatherFile$ccprojection))
    }
    
    
    if (ncol(uncertainParameters$block) != 0) {
      
      main_out <-  main_out |>
        map(~ add_column_to_df(.x, 'block',  uncertainParameters$block[[thread_idx,1]]))
      
      
      tbl_balance <-  tbl_balance |>
        map(~ add_column_to_df(.x, 'block',  uncertainParameters$block[[thread_idx,1]]))
      
    }
    
    if (ncol(uncertainParameters$ccprojection) != 0) {
    
      Results <-list()
      
      main_outputs_path =  file.path(folder_path_src, "outputs",save_file,
                                     c("Results_crop", "Results_inc", "Results_stress", "Results_yield"),
                                     paste0(output_name_cc,'.csv'))
      
      fs::dir_create(dirname(main_outputs_path),recurse = TRUE)
      
      main_outputs_path <- dirname(main_outputs_path)
      
    for(idx_name in names(main_out)){
      if(idx_name == 'ASA'){
        
        Results[['Results_inc']] <- main_out[[idx_name]] |> select(cc_Model,block,YR,PET,ET,EP,Q,RFIC,DPRK,PRK) |> 
          filter(YR >2020) |> 
          mutate(cc_Model = tools::file_path_sans_ext(cc_Model)) |> 
          setNames(c('clim_proj_mod','block', 'year','cum_Epot', 'cum_Eact', 'cum_Tact','cum_runoff','cum_interc', 'DPRK','PRK')) |> 
          separate(clim_proj_mod, into = c("Site", "Model", "ssp", "rep"), 
                   sep = "\\.", remove = FALSE, convert =T,extra = "drop", fill = "right") |> 
          separate(Model, into = c("prefix", "suf"), 
                   sep = "\\-", remove = FALSE, convert =T, extra = "drop", fill = "right") |>  
          arrange(Model,ssp,rep) |> filter(!is.na(rep)) |> 
          write_csv(file.path(main_outputs_path[2],paste(main_out[[idx_name]][[1,'cc_Model']] |>  tools::file_path_sans_ext(),
                                                         main_out[[idx_name]][[1,'block']],
                                                         paste0(output_name_cc,'.csv'), sep= "_")))
        
       
        }
      
      if(idx_name == 'ACY'){
        Results[['Results_yield']] <- main_out[[idx_name]] |> 
            # filter(CPNM %in% c("WWHT"), YR %in% seq(2008,2090, by =2)) |>
            filter(YR >2020) |> 
            mutate(cc_Model = tools::file_path_sans_ext(cc_Model)) |> 
            select(cc_Model,block,YR,CPNM,YLDG,BIOM) |>
            setNames(c('clim_proj_mod','block', 'year','CPNM', 'YLDG', 'BIOM')) |> 
        
            separate(clim_proj_mod, into = c("Site", "Model", "ssp", "rep"), 
                     sep = "\\.", remove = FALSE, convert =T,extra = "drop", fill = "right") |> 
            separate(Model, into = c("prefix", "suf"), 
                     sep = "\\-", remove = FALSE, convert =T, extra = "drop", fill = "right") |>  
            arrange(Model,ssp,rep) |> filter(!is.na(rep)) |> 
            write_csv(file.path(main_outputs_path[4],paste(main_out[[idx_name]][[1,'cc_Model']] |>  tools::file_path_sans_ext(),
                                                           main_out[[idx_name]][[1,'block']],
                                                           paste0(output_name_cc,'.csv'), sep= "_" )))
          
          
        Results[['Results_stress']] <- main_out[[idx_name]] |> 
            # filter(CPNM %in% c("WWHT"), YR %in% seq(2008,2090, by =2)) |>
            filter(YR >2020) |> 
            mutate(cc_Model = tools::file_path_sans_ext(cc_Model)) |> 
            select(cc_Model,block,YR,CPNM,WS,NS,PS,KS,TS,AS, FN,FP) |>
            setNames(c('clim_proj_mod','block', 'year','CPNM', 'WS','NS','PS','KS','TS','AS','FN','FP')) |> 
            
            separate(clim_proj_mod, into = c("Site", "Model", "ssp", "rep"), 
                     sep = "\\.", remove = FALSE, convert =T,extra = "drop", fill = "right") |> 
            separate(Model, into = c("prefix", "suf"), 
                     sep = "\\-", remove = FALSE, convert =T, extra = "drop", fill = "right") |>  
            arrange(Model,ssp,rep) |> filter(!is.na(rep)) |> 
            write_csv(file.path(main_outputs_path[3],paste(main_out[[idx_name]][[1,'cc_Model']] |>  tools::file_path_sans_ext(),
                                                           main_out[[idx_name]][[1,'block']],
                                                           paste0(output_name_cc,'.csv'), sep= "_")))
          
          
      }
    }
    write_to_db(Results, apex_db)
    }
 
    write_to_db(tbl_balance, apex_db)
    write_to_db(main_out, apex_db)
    
    dbDisconnect(apex_db)
    thread_idx = thread_idx + 1L
    }
}
