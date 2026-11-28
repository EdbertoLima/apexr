# ---- from apexr_editor.R ----------------------------------------------

# Create an object-oriented R6 --------------------------------------------

apexr_editor <- R6Class("APEXR",
                        # class=FALSE
                        cloneable = FALSE,
                        lock_objects = FALSE,
                        public = list(APEXInput = NULL,
                                      project_path = NULL,
                                      run_path = NULL,
                                      globalInputs = NULL,
                                      cc_projections = NULL,
                                      initialize = function(project_path)  {
                                        
                                        self$load_apex_files(project_path)
                                        
                                      },
                                      
                                      load_apex_files = function(project_path){
                                        
                                        
                                        self$project_path <- project_path
                                        self$APEXInput$APEXFILE <- read_APEXFiles(project_path = project_path, 
                                                                                  apex_file = 'APEXFILE.DAT',
                                                                                  definition_file = NULL )
                                        #### File Names list Names ####
                                        ### APEXFILE.DAT 
                                        
                                        RefFiles <- self$APEXInput$APEXFILE |> pull(ID)
                                        
                                        for(name in RefFiles) {
                                          assign(name, self$APEXInput$APEXFILE[[which(self$APEXInput$APEXFILE$ID == name),2]], 
                                                 envir = environment())
                                        }
                                        #APEXDIM.DAT
                                        #### Read APEX files
                                        # APEXRUN.DAT
                                        self$APEXInput$APEXRUN <- read_APEXFiles(project_path = project_path, 
                                                                                 apex_file = 'APEXRUN.DAT',
                                                                                 definition_file = "file_str_APEXRUN.R") 
                                        
                                        # APEXCONT.DAT
                                        self$APEXInput$APEXCONT <- read_APEXFiles(project_path = project_path, 
                                                                                  apex_file = 'APEXCONT.DAT',
                                                                                  definition_file = "file_str_APEXCONT.R")
                                        
                                        self$APEXInput$IYR <- as.integer(self$APEXInput$APEXCONT$Var[which(self$APEXInput$APEXCONT$Parameter == 'IYR')])
                                        self$APEXInput$NBYR <- as.integer(self$APEXInput$APEXCONT$Var[which(self$APEXInput$APEXCONT$Parameter == 'NBYR')]) + self$APEXInput$IYR
                                        
                                        # APEXPARM.DAT
                                        self$APEXInput$APEXPARAM <- read_APEXFiles(project_path = project_path, 
                                                                                   apex_file = FPARM,
                                                                                   definition_file = "file_str_PARM1501.R") 
                                        
                                        # APEXPRINT.DAT
                                        self$APEXInput$APEXPRNT <- read_APEXFiles(project_path = project_path,
                                                                                  apex_file = FPRNT,
                                                                                  definition_file = "file_str_APEXPRINT.R")
                                        
                                        # SITE.LIST
                                        self$APEXInput$SITECOM <- read_APEXFiles(project_path = project_path, 
                                                                                 apex_file = FSITE,
                                                                                 definition_file = NULL )
                                        
                                        ISIT <- self$APEXInput$SITECOM[[which(self$APEXInput$SITECOM$ID == self$APEXInput$APEXRUN[[which(self$APEXInput$APEXRUN$Parameter =='ISIT'),2]]),2]] #### ISIT Site file number (SITE*.SIT); must be one of the sites listed in the SITELIST.DAT file.
                                        
                                        self$APEXInput$ISIT <- ISIT
                                        
                                        # SITE.SIT
                                        self$APEXInput$APEXSITE <- read_APEXFiles(project_path = project_path,
                                                                                  apex_file = ISIT,
                                                                                  definition_file = "file_str_SITE.R")
                                        
                                        # SUBA.LIST
                                        self$APEXInput$SUBACOM <- read_APEXFiles(project_path = project_path, 
                                                                                 apex_file = FSUBA,
                                                                                 definition_file = NULL)
                                        
                                        ISUB <- self$APEXInput$SUBACOM[[which(self$APEXInput$SUBACOM$ID == self$APEXInput$APEXRUN[[which(self$APEXInput$APEXRUN$Parameter =='ISUB'),2]]),2]] #### Subarea file number (SUB*.SUB); must be one of the subarea files listed in the SUBALIST.DAT file.
                                        self$APEXInput$ISUB <- ISUB
                                        
                                        # SUBS.SUB
                                        self$APEXInput$SUBAREA <- read_APEXFiles(project_path = project_path, 
                                                                                 apex_file = ISUB,
                                                                                 definition_file = "file_str_SUBS.R" )
                                        
                                        INPS <- as.integer(self$APEXInput$SUBAREA[[which(self$APEXInput$SUBAREA$Parameter == 'INPS'),2]])
                                        IOPS <- as.integer(self$APEXInput$SUBAREA[[which(self$APEXInput$SUBAREA$Parameter == 'IOPS'),2]])
                                        IWTH <- as.integer(self$APEXInput$SUBAREA[[which(self$APEXInput$SUBAREA$Parameter == 'IWTH'),2]])
                                        
                                        # WDLY.LIST
                                        self$APEXInput$WDLST <- read_APEXFiles(project_path = project_path,
                                                                               apex_file = FWLST,
                                                                               definition_file = NULL)
                                        
                                        #SOLC.LIST
                                        self$APEXInput$SOILCOM <- read_APEXFiles(project_path = project_path, 
                                                                                 apex_file = FSOIL,
                                                                                 definition_file = NULL)
                                        
                                        #SOIL.SOL
                                        self$APEXInput$SOIL <- list(
                                          # SOILCOMP = read_SOILCOMP(project_path, self$APEXInput$SOILCOM$FileName),
                                          SOILLAYER = read_APEXFiles(project_path = project_path, 
                                                                     apex_file = self$APEXInput$SOILCOM[[which(self$APEXInput$SOILCOM$ID == INPS),2]],
                                                                     definition_file = "file_str_SOIL.R")
                                        )
                                        
                                        # MNGT.LIST
                                        self$APEXInput$OPSCCOM <- read_APEXFiles(project_path = project_path, 
                                                                                 apex_file = FOPSC,
                                                                                 definition_file = NULL)
                                        
                                        # MNGT.MNG
                                        self$APEXInput$MNGT <- list(
                                          #HEAD = read_APEXheadOPSC(project_path, self$APEXInput$OPSCCOM$FileName),
                                          SCHEDULE =  read_APEXFiles(project_path = project_path, 
                                                                     apex_file = self$APEXInput$OPSCCOM[[which(self$APEXInput$OPSCCOM$ID == IOPS),2]],
                                                                     definition_file = "file_str_MNGT.R")
                                        )
                                        
                                        self$APEXInput$inputfiles <- 
                                          rbind(self$APEXInput$APEXFILE,
                                                tibble(ID= c('APEXRUN','APEXCONT', 'SIT','SUB','SOL','OPC','DLY'),
                                                       FileName = c(
                                                         'APEXRUN.DAT',
                                                         'APEXCONT.DAT',
                                                         self$APEXInput$SITECOM[[which(self$APEXInput$SITECOM$ID == self$APEXInput$APEXRUN[[which(self$APEXInput$APEXRUN$Parameter =='ISIT'),2]]),2]],
                                                         self$APEXInput$SUBACOM[[which(self$APEXInput$SUBACOM$ID == self$APEXInput$APEXRUN[[which(self$APEXInput$APEXRUN$Parameter =='ISUB'),2]]),2]],
                                                         self$APEXInput$SOILCOM[[which(self$APEXInput$SOILCOM$ID == INPS),2]],
                                                         self$APEXInput$OPSCCOM[[which(self$APEXInput$OPSCCOM$ID == IOPS),2]],
                                                         self$APEXInput$WDLST[[which(self$APEXInput$WDLST$ID == IWTH),2]]
                                                       )
                                                ))
                                        
                                      }, 
                                      ### Create folders structure and copy files
                                      setup_apex_folder = function(project_path = self$project_path, 
                                                                   run_path = NULL, 
                                                                   overwrite = FALSE){
                                        if(overwrite == TRUE){
                                          closeAllConnections()
                                          unlink(run_path, recursive = TRUE)
                                          cat("Folder", run_path, "deleted successfully.\n")
                                        }
                                        
                                        ISIT <- self$APEXInput$ISIT |>
                                                    str_remove('.SIT')
                                        
                                        if(is.null(run_path)){
                                          run_path <- paste(getwd(),ISIT, sep = "/")
                                        }
                                        
                                        if(dir.exists(run_path)){
                                          stop("APEX project allready exists in"%&&%run_path)
                                        }
                                        
                                        dir.create(run_path, recursive = TRUE )
                                        
                                        folder_structure <- list(TxtInOut = NULL,
                                                                 backup_files = NULL,
                                                                 GSA_outputs = NULL,
                                                                 modified_inputs = c('PARM','CONT','SOIL','PLANT','MNGT', 'WDLY'),
                                                                 outputs = NULL)
                                        
                                        create_folders <- function(base_path, folders) {
                                          for (folder_name in folders) {
                                            folder_path <- file.path(base_path, folder_name)
                                            dir.create(folder_path)
                                          }
                                        }
                                        
                                        for(folder_name in names(folder_structure)) {
                                          folder_path <- file.path(run_path, folder_name)
                                          dir.create(folder_path)
                                          
                                          if (!is.null(folder_structure[[folder_name]])) {
                                            create_folders(folder_path, folder_structure[[folder_name]])
                                          }
                                        }
                                        
                                        self$run_path  <- run_path
                                        
                                        all_files <-  list.files(project_path, full.names = TRUE)
                                        all_files_to_uppercase <-  toupper(list.files(project_path, full.names = TRUE))
                                        
                                        copy_files_to_TxtInOut <- toupper(c(self$APEXInput$APEXFILE$FileName,
                                                                            c("APEXCONT.DAT", "APEXDIM.DAT", "APEXFILE.DAT", "APEXRUN.DAT"),
                                                                            basename(grep(c("(?i)\\.(SUB|OPC|SOL|SIT|DLY|WND|WP1|exe)$"), all_files, value = TRUE))))
                                        
                                        copy_files_to_backup <- toupper(c(self$APEXInput$APEXFILE$FileName[which(self$APEXInput$APEXFILE$ID %in% c('FCROP','FPARM','FPRNT'))],
                                                                          "APEXCONT.DAT",
                                                                          self$APEXInput$SOILCOM$FileName,
                                                                          self$APEXInput$OPSCCOM$FileName,
                                                                          self$APEXInput$SUBACOM$FileName))
                                        
                                        file.copy(all_files[which(basename(all_files_to_uppercase) %in% copy_files_to_TxtInOut)],
                                                  file.path(run_path,'TxtInOut'), overwrite = T)
                                        
                                        file.copy(all_files[which(basename(all_files_to_uppercase) %in% copy_files_to_backup)],
                                                  file.path(run_path,'backup_files'), overwrite = T )
                                        
                                        
                                      },
                                      
                                      update_APEXRUN = function(ASTN = NULL, 
                                                                ISIT = NULL, 
                                                                IWPN = NULL, 
                                                                ISUB = NULL, force = TRUE){
                                        
                                        
                                        self$APEXInput$APEXRUN[[which(self$APEXInput$APEXRUN$Parameter == 'ASTN'),2]] <- if (!is.null(ASTN)) ASTN else self$APEXInput$APEXRUN[[which(self$APEXInput$APEXRUN$Parameter == 'ASTN'),2]]
                                        self$APEXInput$APEXRUN[[which(self$APEXInput$APEXRUN$Parameter == 'ISIT'),2]] <- if (!is.null(ISIT)) ISIT else self$APEXInput$APEXRUN[[which(self$APEXInput$APEXRUN$Parameter == 'ISIT'),2]]
                                        self$APEXInput$APEXRUN[[which(self$APEXInput$APEXRUN$Parameter == 'IWPN'),2]] <- if (!is.null(IWPN)) IWPN else self$APEXInput$APEXRUN[[which(self$APEXInput$APEXRUN$Parameter == 'IWPN'),2]]
                                        self$APEXInput$APEXRUN[[which(self$APEXInput$APEXRUN$Parameter == 'ISUB'),2]] <- if (!is.null(ISUB)) ISUB else self$APEXInput$APEXRUN[[which(self$APEXInput$APEXRUN$Parameter == 'ISUB'),2]]
                                        
                                        
                                        tbl_APEXRUN <- t(self$APEXInput$APEXRUN) |> as.matrix()
                                        colnames(tbl_APEXRUN) <- tbl_APEXRUN[1, ]
                                        tbl_APEXRUN <- tbl_APEXRUN[-1, , drop = FALSE]
                                        rownames(tbl_APEXRUN) <- NULL
                                        tbl_APEXRUN <- as_tibble(tbl_APEXRUN)
                                        
                                        list_APEXRUN <- list()
                                        list_APEXRUN$values <- tbl_APEXRUN
                                        list_APEXRUN$definition <- tbl_APEXRUN |> mutate_all(~ "absval")
                                        list_APEXRUN$Filter <-NULL
                                        
                                        self$run_path -> project_path
                                        
                                        project_path <- paste(project_path,'TxtInOut',sep = "/")
                                        APEXRUN.DAT <-  paste(project_path,'APEXRUN.DAT',sep = "/")
                                        
                                        write_apex_files(uncertain_param = list_APEXRUN,
                                                         apex_file = APEXRUN.DAT, 
                                                         backup_apex_file = NULL,
                                                         definition_file = "file_str_APEXRUN.R"
                                        )
                                        
                                        self$load_apex_files(project_path = project_path)
                                        
                                        all_files <-  list.files(project_path, full.names = TRUE)
                                        all_files_to_uppercase <-  toupper(list.files(project_path, full.names = TRUE))
                                        
                                        copy_files_to_backup <- toupper(c(self$APEXInput$APEXFILE$FileName[which(self$APEXInput$APEXFILE$ID %in% c('FCROP','FPARM','FPRNT'))],
                                                                          "APEXCONT.DAT",
                                                                          self$APEXInput$SOILCOM$FileName,
                                                                          self$APEXInput$OPSCCOM$FileName,
                                                                          self$APEXInput$SUBACOM$FileName))
                                        
                                        file.copy(all_files[which(basename(all_files_to_uppercase) %in% copy_files_to_backup)],
                                                  file.path(self$run_path,'backup_files'), overwrite = T )
                                        
                                      },
                                      
                                      update_SUBAREA  = function(INPS = NULL,
                                                                 IOPS = NULL,
                                                                 IWTH = NULL,
                                                                 LUNS = NULL,
                                                                 BFT = NULL, force = TRUE){
                                        
                                        self$APEXInput$SUBAREA[[which(self$APEXInput$SUBAREA$Parameter == 'INPS'),2]] <- if (!is.null(INPS)) INPS else self$APEXInput$SUBAREA[[which(self$APEXInput$SUBAREA$Parameter == 'INPS'),2]]
                                        self$APEXInput$SUBAREA[[which(self$APEXInput$SUBAREA$Parameter == 'IOPS'),2]] <- if (!is.null(IOPS)) IOPS else self$APEXInput$SUBAREA[[which(self$APEXInput$SUBAREA$Parameter == 'IOPS'),2]]
                                        self$APEXInput$SUBAREA[[which(self$APEXInput$SUBAREA$Parameter == 'IWTH'),2]] <- if (!is.null(IWTH)) IWTH else self$APEXInput$SUBAREA[[which(self$APEXInput$SUBAREA$Parameter == 'IWTH'),2]]
                                        self$APEXInput$SUBAREA[[which(self$APEXInput$SUBAREA$Parameter == 'LUNS'),2]] <- if (!is.null(LUNS)) LUNS else self$APEXInput$SUBAREA[[which(self$APEXInput$SUBAREA$Parameter == 'LUNS'),2]]
                                        self$APEXInput$SUBAREA[[which(self$APEXInput$SUBAREA$Parameter == 'BFT'),2]] <- if (!is.null(BFT)) BFT else self$APEXInput$SUBAREA[[which(self$APEXInput$SUBAREA$Parameter == 'BFT'),2]]
                                        
                                        tbl_SUBAREA <- self$APEXInput$SUBAREA |> dplyr::filter(Parameter %in% c('INPS','IOPS','IWTH','LUNS', 'BFT') )
                                        tbl_SUBAREA <- t(tbl_SUBAREA) |> as.matrix()
                                        colnames(tbl_SUBAREA) <- tbl_SUBAREA[1, ]
                                        tbl_SUBAREA <- tbl_SUBAREA[-1, , drop = FALSE]
                                        rownames(tbl_SUBAREA) <- NULL
                                        tbl_SUBAREA <- as_tibble(tbl_SUBAREA)
                                        
                                        list_SUBAREA <- list()
                                        list_SUBAREA$values <- tbl_SUBAREA
                                        list_SUBAREA$definition <- tbl_SUBAREA |> mutate_all(~ "absval")
                                        list_SUBAREA$Filter <-NULL
                                        
                                        self$run_path -> project_path
                                        
                                        project_path <- paste(project_path,'TxtInOut',sep = "/")
                                        SUBAREA.SUB <- paste(project_path, self$APEXInput$ISUB,sep = "/")
                                        
                                        write_apex_files(uncertain_param = list_SUBAREA,
                                                         apex_file = SUBAREA.SUB, 
                                                         backup_apex_file = NULL,
                                                         definition_file = "file_str_SUBS.R"
                                        )
                                        
                                        self$load_apex_files(project_path = project_path)
                                        
                                        all_files <-  list.files(project_path, full.names = TRUE)
                                        all_files_to_uppercase <-  toupper(list.files(project_path, full.names = TRUE))
                                        
                                        copy_files_to_backup <- toupper(c(self$APEXInput$APEXFILE$FileName[which(self$APEXInput$APEXFILE$ID %in% c('FCROP','FPARM','FPRNT'))],
                                                                          "APEXCONT.DAT",
                                                                          self$APEXInput$SOILCOM$FileName,
                                                                          self$APEXInput$OPSCCOM$FileName,
                                                                          self$APEXInput$SUBACOM$FileName))
                                        
                                        file.copy(all_files[which(basename(all_files_to_uppercase) %in% copy_files_to_backup)],
                                                  file.path(self$run_path,'backup_files'), overwrite = T )
                                      },
                                      
                                      update_APEXCONT  = function(NBYR = NULL, IYR = NULL, NGN = NULL, IET = NULL, 
                                                                  IPRK = NULL, IDNT = NULL, ISW = NULL, SATO = NULL,
                                                                  IKAT = NULL, IPAT = NULL, ..., force = TRUE){
                                        params <- list(
                                          NBYR = NBYR,
                                          IYR = IYR,
                                          NGN = NGN,
                                          IET = IET,
                                          IPRK = IPRK,
                                          IDNT = IDNT,
                                          ISW = ISW,
                                          SATO = SATO,
                                          IKAT = IKAT,
                                          IPAT = IPAT
                                        )
                                        # any other APEXCONT variable by name, e.g. ICO2 = 2
                                        extra <- list(...)
                                        if (length(extra)) {
                                          bad <- setdiff(names(extra), self$APEXInput$APEXCONT$Parameter)
                                          if (length(bad) || any(!nzchar(names(extra)))) stop("unknown APEXCONT variable(s): ", paste(bad, collapse = ", "), call. = FALSE)
                                          params <- c(params, extra)
                                        }
                                        
                                        for (param in names(params)) {
                                          if (!is.null(params[[param]])) {
                                            self$APEXInput$APEXCONT$Var[self$APEXInput$APEXCONT$Parameter == param] <- params[[param]]
                                          }
                                        }
                                        
                                        tbl_APEXCONT <- self$APEXInput$APEXCONT |> dplyr::filter(Parameter %in% names(params) )
                                        tbl_APEXCONT <- t(tbl_APEXCONT) |> as.matrix()
                                        colnames(tbl_APEXCONT) <- tbl_APEXCONT[1, ]
                                        tbl_APEXCONT <- tbl_APEXCONT[-1, , drop = FALSE]
                                        rownames(tbl_APEXCONT) <- NULL
                                        tbl_APEXCONT <- as_tibble(tbl_APEXCONT)
                                        
                                        list_APEXCONT <- list()
                                        list_APEXCONT$values <- tbl_APEXCONT
                                        list_APEXCONT$definition <- tbl_APEXCONT |> mutate_all(~ "absval")
                                        list_APEXCONT$Filter <-NULL
                                        
                                        self$run_path -> project_path
                                        
                                        project_path <- paste(project_path,'TxtInOut',sep = "/")
                                        APEXCONT.DAT <- paste(project_path, 'APEXCONT.DAT' ,sep = "/")
                                        
                                        write_apex_files(uncertain_param = list_APEXCONT,
                                                         apex_file = APEXCONT.DAT, 
                                                         backup_apex_file = NULL,
                                                         definition_file = "file_str_APEXCONT.R"
                                        )
                                        
                                        self$load_apex_files(project_path = project_path)
                                        
                                        all_files <-  list.files(project_path, full.names = TRUE)
                                        all_files_to_uppercase <-  toupper(list.files(project_path, full.names = TRUE))
                                        
                                        copy_files_to_backup <- toupper(c(self$APEXInput$APEXFILE$FileName[which(self$APEXInput$APEXFILE$ID %in% c('FCROP','FPARM','FPRNT'))],
                                                                          "APEXCONT.DAT",
                                                                          self$APEXInput$SOILCOM$FileName,
                                                                          self$APEXInput$OPSCCOM$FileName,
                                                                          self$APEXInput$SUBACOM$FileName))
                                        
                                        file.copy(all_files[which(basename(all_files_to_uppercase) %in% copy_files_to_backup)],
                                                  file.path(self$run_path,'backup_files'), overwrite = T )
                                        
                                      },
                                      
                create_sample_matrices = function(params,
                                                  gsa_method = list(method = 'SENSOBOL',
                                                                    arguments = list(matrices = c("A", "B", "AB"),
                                                                                     samplesize = 100,
                                                                                     order= "first",
                                                                                     type = "QRN")),
                                                  path_sampling_object = file.path(self$run_path, "GSA_outputs"),
                                                  save_sampling_object = TRUE) {
                  
                  
                  self$globalInputs$gsa_method <- gsa_method

                  if (is.null(gsa_method$arguments$samplesize)) {
                    self$globalInputs$gsa_method$arguments$samplesize <- ceiling(2 ^ ncol(params) / (2 + ncol(params)))
                  } else{
                    self$globalInputs$gsa_method$arguments$samplesize <- gsa_method$arguments$samplesize
                  }
                  
                  path_sampling_object <- file.path(self$run_path, "GSA_outputs")                 
                  save_sampling_object <- save_sampling_object
            
                  self$globalInputs$sample_matrices <- par_to_sample_matrix(
                    params = params,
                    gsa_method = self$globalInputs$gsa_method,
                    path_sampling_object = path_sampling_object,  
                    save_sampling_object = save_sampling_object
                  )
              },
                
                # joinssdMatrix = function(ssdMatrix = NULL,
                #                          Filter.coll = NULL,
                #                          Filter.attr = NULL,
                #                          colselect = NULL) {
                #   if(!is.null(Filter.attr)){
                #                           self$ssdMatrix <- ssdMatrix |>
                #                             filter(LTE_treat %in% Filter.attr) |> 
                #                             select(-c('LTE_treat','ID','block'))
                #                           
                #                           block <- ssdMatrix |>
                #                             filter(LTE_treat %in% Filter.attr) |> 
                #                             pull(block)
                #                           # select(c('block'))
                #                         }else{
                #                           self$ssdMatrix <- ssdMatrix |>
                #                             select(-c('LTE_treat','ID','block'))
                #                           
                #                         }
                #                         
                #                         self$ssdMatrix <- format_apex_parameter(self$ssdMatrix)
                #                         
                #                         uncertainParameters <- list(parmcom = paramExtract(self$ssdMatrix$values |>
                #                                                                              select(c(self$ssdMatrix$definition |>
                #                                                                                         filter(file_name == "PARM1501" & change != "constval"))[["par_name"]])|> map_df(~ range(.))),
                #                                                     apexcont = paramExtract( self$ssdMatrix$values |>
                #                                                                                select(c(self$ssdMatrix$definition |>
                #                                                                                           filter(file_name == "APEXCONT" & change != "constval"))[["par_name"]])|> map_df(~ range(.))),
                #                                                     soilcom = paramExtract(self$ssdMatrix$values |>
                #                                                                              select(c(self$ssdMatrix$definition |>
                #                                                                                         filter(file_name == "SOILCOM" & change != "constval"))[["par_name"]]) |> map_df(~ range(.))),
                #                                                     cropcom = paramExtract(self$ssdMatrix$values |>
                #                                                                              select(c(self$ssdMatrix$definition |>
                #                                                                                         filter(file_name == "CROPCOM"  & change != "constval"))[["par_name"]])|> map_df(~ range(.))),
                #                                                     constat =  self$ssdMatrix$values |>
                #                                                       select(c(self$ssdMatrix$definition |> filter(change == "constval" ))[["par_name"]]) |> slice(1L),
                #                                                     ccprojection = tibble(),
                #                                                     block = tibble()
                #                         )
                #                         
                #                         
                #                         if(is.null(self$globalInputs$sdMatrix$gsaObject$X)){
                #                           gsaObject <- list()
                #                           gsaObject$X <- self$ssdMatrix$values
                #                           self$globalInputs$sdMatrix <- list(gsaObject = gsaObject,
                #                                                              ParmcomParams = uncertainParameters$parmcom,
                #                                                              apexcontParms = uncertainParameters$apexcont,
                #                                                              soilcomParms = uncertainParameters$soilcom,
                #                                                              cropcomParms = uncertainParameters$cropcom, 
                #                                                              ccprojection = uncertainParameters$ccprojection,
                #                                                              block = tibble(),
                #                                                              definition = self$ssdMatrix$definition)
                #                         }else{
                #                           
                #                           self$globalInputs$sdMatrix$gsaObject$X <- tidyr::expand_grid(self$globalInputs$sdMatrix$gsaObject$X,
                #                                                                                        self$ssdMatrix$values)
                #                           
                #                           self$globalInputs$sdMatrix$definition <- bind_rows(self$globalInputs$sdMatrix$definition,
                #                                                                              self$ssdMatrix$definition)
                #                           
                #                           uncertainParameters <- list(parmcom = paramExtract(self$globalInputs$sdMatrix$gsaObject$X |>
                #                                                                                select(c(self$globalInputs$sdMatrix$definition  |>
                #                                                                                           filter(file_name == "PARM1501" & change != "constval"))[["par_name"]])|> map_df(~ range(.))),
                #                                                       apexcont = paramExtract( self$globalInputs$sdMatrix$gsaObject$X |>
                #                                                                                  select(c(self$globalInputs$sdMatrix$definition  |>
                #                                                                                             filter(file_name == "APEXCONT" & change != "constval"))[["par_name"]])|> map_df(~ range(.))),
                #                                                       soilcom = paramExtract(self$globalInputs$sdMatrix$gsaObject$X |>
                #                                                                                select(c(self$globalInputs$sdMatrix$definition  |>
                #                                                                                           filter(file_name == "SOILCOM" & change != "constval"))[["par_name"]]) |> map_df(~ range(.))),
                #                                                       cropcom = paramExtract(self$globalInputs$sdMatrix$gsaObject$X |>
                #                                                                                select(c(self$globalInputs$sdMatrix$definition  |>
                #                                                                                           filter(file_name == "CROPCOM"  & change != "constval"))[["par_name"]])|> map_df(~ range(.))),
                #                                                       constat =  self$globalInputs$sdMatrix$gsaObject$X |>
                #                                                         select(c(self$globalInputs$sdMatrix$definition  |> filter(change == "constval" ))[["par_name"]]) |> slice(1L),
                #                                                       ccprojection = tibble(),
                #                                                       block = tibble()
                #                           )
                #                           
                #                           self$globalInputs$sdMatrix$ParmcomParams = uncertainParameters$parmcom
                #                           self$globalInputs$sdMatrix$apexcontParms = uncertainParameters$apexcont
                #                           self$globalInputs$sdMatrix$soilcomParms = uncertainParameters$soilcom
                #                           self$globalInputs$sdMatrix$cropcomParms = uncertainParameters$cropcom
                #                           self$globalInputs$sdMatrix$ccprojection = uncertainParameters$ccprojection
                #                           self$globalInputs$sdMatrix$block = uncertainParameters$block
                #                         }
                #                       },
                                      
                update_PARM = function(parm.tbl){
                  
                  for (parm.names in colnames(parm.tbl)) {
                    if (!is.null(parm.tbl)) {
                      self$APEXInput$APEXPARAM[self$APEXInput$APEXPARAM$Parameter == parm.names,2] <- as.character(parm.tbl[[parm.names]])
                      # self$APEXInput$APEXCONT$Var[self$APEXInput$APEXCONT$Parameter == param] <- params[[param]]
                    }
                  }
                  
                  tbl_APEXPARM <- self$APEXInput$APEXPARAM|> dplyr::filter(Parameter %in% colnames(parm.tbl) )
                  tbl_APEXPARM <- t(tbl_APEXPARM) |> as.matrix()
                  colnames(tbl_APEXPARM) <- tbl_APEXPARM[1, ]
                  tbl_APEXPARM <- tbl_APEXPARM[-1, , drop = FALSE]
                  rownames(tbl_APEXPARM) <- NULL
                  tbl_APEXPARM <- as_tibble(tbl_APEXPARM)
          
                  list_APEXPARM <- list()
                  list_APEXPARM$values <- tbl_APEXPARM
                  list_APEXPARM$definition <- tbl_APEXPARM |> mutate_all(~ "absval")
                  list_APEXPARM$Filter <-NULL
                  
                  self$run_path -> project_path
                  
                  project_path <- paste(project_path,'TxtInOut',sep = "/")
                  APEXPARM.DAT <- paste(project_path, self$APEXInput$APEXFILE$FileName[which(self$APEXInput$APEXFILE$ID %in% c('FPARM'))] ,sep = "/")
  
                  write_apex_files(uncertain_param = list_APEXPARM,
                                   apex_file = APEXPARM.DAT, 
                                   backup_apex_file = NULL,
                                   definition_file = "file_str_PARM1501.R"
                  )
                  
                  self$load_apex_files(project_path = project_path)
                  
                  all_files <-  list.files(project_path, full.names = TRUE)
                  all_files_to_uppercase <-  toupper(list.files(project_path, full.names = TRUE))
                  
                  copy_files_to_backup <- toupper(c(self$APEXInput$APEXFILE$FileName[which(self$APEXInput$APEXFILE$ID %in% c('FCROP','FPARM','FPRNT'))],
                                                    "APEXCONT.DAT",
                                                    self$APEXInput$SOILCOM$FileName,
                                                    self$APEXInput$OPSCCOM$FileName,
                                                    self$APEXInput$SUBACOM$FileName))
                  
                  file.copy(all_files[which(basename(all_files_to_uppercase) %in% copy_files_to_backup)],
                            file.path(self$run_path,'backup_files'), overwrite = T )
                  
                  
                  
                },                 
                update_PRNT = function(output_ext = NULL,
                                       over_write_PRNT = TRUE, 
                                       save_output = FALSE, 
                                       performance_estimators = NULL,
                                       date_filter = NULL){
                                      
                  
                                       tbl_APEXPRNT <- load_structure("file_str_APEXPRINT.R") |>  
                                                        filter(Format == "FORMAT", Line > 11, Parameter != "Not enabled") |> 
                                                        select(Parameter,Default)
                                       
                                        OutputDir <-  file.path(self$run_path,"outputs")
                                        
                                        file_extensions <- unique(tbl_APEXPRNT |> pull(Parameter))
                                        
                                        if(!is.null(output_ext)){
                                          
                                          file_extensions <- file_extensions[file_extensions %in% toupper(output_ext)]
                                          self$APEXInput$APEXPRNT <- self$APEXInput$APEXPRNT  |> 
                                                                     mutate(Var = as.integer(Var),
                                                                            Var = if_else(Parameter %in% file_extensions, 1, Var))
                                          
                                        if(save_output == TRUE){
                                          
                                          folder_name <- paste(OutputDir, "/", "sqlite", sep = "")
                                          
                                          if (!dir.exists(folder_name)) {
                                            dir.create(folder_name)
                                          }
                                          
                                          for (ext in unique(file_extensions)) {
                                            # Create a folder for the extension if it doesn't exist
                                            folder_name <- paste(OutputDir, "/", ext, sep = "")
                                            if (!dir.exists(folder_name)) {
                                              dir.create(folder_name)
                                            }
                                          }
                                          
                                        }
                                        }else{
                                          
                                          self$APEXInput$APEXPRNT <- tbl_APEXPRNT |> stats::setNames(c('Parameter','Var'))
                                          
                                          }
                                        
                                        if(over_write_PRNT == TRUE){
                                          
                                          # self$APEXInput$APEXPRNT <- self$APEXInput$APEXPRNT  |> 
                                          #                            mutate(Var = if_else(Parameter %in% file_extensions, "1", Var))
                                          # 
                                          tbl_APEXPRNT <- self$APEXInput$APEXPRNT |> dplyr::filter(Parameter %in% file_extensions)
                                          tbl_APEXPRNT <- t(tbl_APEXPRNT) |> as.matrix()
                                          colnames(tbl_APEXPRNT) <- tbl_APEXPRNT[1, ]
                                          tbl_APEXPRNT <- tbl_APEXPRNT[-1, , drop = FALSE]
                                          rownames(tbl_APEXPRNT) <- NULL
                                          tbl_APEXPRNT <- as_tibble(tbl_APEXPRNT)
                                          
                                          list_APEXPRNT <- list()
                                          list_APEXPRNT$values <- tbl_APEXPRNT
                                          list_APEXPRNT$definition <- tbl_APEXPRNT |> mutate_all(~ "absval")
                                          list_APEXPRNT$Filter <- NULL
                                          
                                          self$run_path -> project_path
                                          
                                          project_path <- paste(project_path,'TxtInOut',sep = "/")
                                          APEXPRNT.DAT <- paste(project_path, self$APEXInput$APEXFILE[[which(self$APEXInput$APEXFILE$ID == 'FPRNT'),2]] ,sep = "/")
                                          
                                          write_apex_files(uncertain_param = list_APEXPRNT,
                                                           apex_file = APEXPRNT.DAT, 
                                                           backup_apex_file = NULL,
                                                           definition_file = "file_str_APEXPRINT.R"
                                          )
                                        }
                                        
                                      },
                                      
                                      set_cc_projections = function(ccfile = NULL,
                                                                    update_OPC = FALSE,
                                                                    mgtrulefile = NULL,
                                                                    co2 = NULL){

                                        # co2: optional data frame, first column year, then one column of annual CO2 (ppm) per
                                        # scenario; a run uses the column whose name occurs in its projection file name
                                        # (e.g. "ssp245"). Needs ICO2 = 2 in APEXCONT (CO2 read from the daily weather file).
                                        self$cc_projections$co2 <- co2
                                        self$cc_projections$ccfile <- basename(ccfile)
                                        self$cc_projections$OPC_rulefile <- if (is.null(mgtrulefile)) NULL else basename(mgtrulefile)
                                        self$cc_projections$update_OPC <- update_OPC

                                        file.copy(c(ccfile,mgtrulefile),
                                                  file.path(self$run_path,'TxtInOut'), overwrite = T)
                                        
                                      },

              
                                      
                                      RunAPEX = function(input = list(run_path = file.path(self$run_path,"TxtInOut"),
                                                                      save_file = self$APEXInput$APEXRUN[[which(self$APEXInput$APEXRUN$Parameter == 'ASTN'),2]],
                                                                      save_path = self$run_path,
                                                                      APEX_exe = list.files(file.path(self$run_path,"TxtInOut"), pattern = "exe$",
                                                                                                ignore.case = TRUE, full.names = FALSE) |>  tools::file_path_sans_ext(),
                                                                      gsa_method = self$globalInputs,
                                                                      input_files = self$APEXInput$inputfiles,
                                                                      simulation_period = tibble(start_date = self$APEXInput$IYR,
                                                                                                 end_date = self$APEXInput$NBYR)
                                                                       ),
                                                         cc_projections = self$cc_projections,
                                                         print_daily = FALSE,
                                                         rewrite_MGT = FALSE,
                                                         performance_estimators = FALSE,
                                                         obs_dataframe = NULL,
                                                         copy_inputs = FALSE,
                                                         save_outputs = FALSE,
                                                         output_ext = c('ACY','OUT'), 
                                                         date_filter = NULL, 
                                                         filter_by_OPC = TRUE,
                                                         output_name_cc = NULL,
                                                         ncores = NULL,
                                                         post_run = NULL,
                                                         timeout = 90)
                {
                                        
                                        system_Logs <- tibble(start = NA, end = NA)
                                        system_Logs$start <- Sys.time()
                                        
                                        build_APEX_run(input = input,
                                                       cc_projections = cc_projections,
                                                       print_daily = print_daily,
                                                       rewrite_MGT = rewrite_MGT,
                                                       performance_estimators = performance_estimators,
                                                       obs_dataframe = obs_dataframe,
                                                       copy_inputs = copy_inputs,
                                                       save_outputs = save_outputs,
                                                       output_ext = output_ext, 
                                                       date_filter = date_filter, 
                                                       filter_by_OPC = filter_by_OPC,
                                                       output_name_cc = output_name_cc,
                                                       ncores = ncores,
                                                       post_run = post_run,
                                                       timeout = timeout)
                                        
                                        system_Logs$end <- Sys.time()
                                        
                                        db_files <- list.files(file.path(self$run_path,"outputs"), pattern = ".sqlite", full.names = T)
                                        new_db_name <- paste0(file.path(self$run_path,"outputs"), "/sqlite/" , self$APEXInput$APEXRUN[[which(self$APEXInput$APEXRUN$Parameter == 'ASTN'),2]], ".sqlite")

                                        join.apexdb(db_files, new_db_name)

                                        # a single run without a parameter sample has no sample tables to store
                                        if (is.null(self$globalInputs$sample_matrices)) return(invisible(NULL))
                                        inputs_db <- dbConnect(SQLite(), new_db_name)
                                        table_names <- dbListTables(inputs_db)

                                        infoSA <- tibble(ASTN = self$APEXInput$APEXRUN[[which(self$APEXInput$APEXRUN$Parameter == 'ASTN'),2]],
                                                         ISUB = self$APEXInput$APEXRUN[[which(self$APEXInput$APEXRUN$Parameter == 'ISUB'),2]],
                                                         gsa_method = self$globalInputs$gsa_method$method,
                                                         samplesize = self$globalInputs$gsa_method$arguments$samplesize,
                                                         Order = self$globalInputs$gsa_method$arguments$order,
                                                         type =  self$globalInputs$gsa_method$arguments$type,
                                                         matrices = paste(as.character(self$globalInputs$gsa_method$arguments$matrices), collapse = ", "),
                                                         nruns = nrow(self[["globalInputs"]][["sample_matrices"]][["sampling_object"]][["X"]]),
                                                         startrunTime =  system_Logs$start,
                                                         endrunTime =  system_Logs$end)
                                        # 
                                        # 
                                        Paramrange <- rbind(rownames_to_column(data.frame(t(self$globalInputs$sample_matrices$ParmcomParams))),
                                                            rownames_to_column(data.frame(t(self$globalInputs$sample_matrices$apexcontParms))),
                                                            rownames_to_column(data.frame(t(self$globalInputs$sample_matrices$soilcomParms))),
                                                            rownames_to_column(data.frame(t(self$globalInputs$sample_matrices$cropcomParms)))#,
                                                            #rownames_to_column(data.frame(t(self$globalInputs$sample_matrices$constatParams)))
                                        ) |>  set_names("Paramenter", 'min', 'max')
                                        # self$globalInputs$sample_matrices$definition
                                        # schOPC <- self$APEXInput$MNGT$SCHEDULE
                                        # 
                                        dbWriteTable(inputs_db,  "parameter_values", self$globalInputs$sample_matrices$sampling_object$X)
                                        dbWriteTable(inputs_db,  "parameter_definition", self$globalInputs$sample_matrices$definition)
                                        dbWriteTable(inputs_db,  "parameter_range", Paramrange)
                                        
                                        # dbWriteTable(inputs_db,  "operation_schedule", schOPC)
                                        dbWriteTable(inputs_db,  "info_SA", infoSA)
                                        dbDisconnect(inputs_db)
                                        # # return(input4SA$gsaObject$X)
                                        # return(input4SA)
                                        
                                      },
                                      save = function(){
                                        obj_save <- get(x = self$.data$meta$project_name, envir = sys.frame(-1))
                                        saveRDS(object = obj_save,
                                                file = file.path(self$run_path,"GSA_outputs",
                                                                 self$.data$meta$project_name%.%"rds"))
                                      }
                        )
)

