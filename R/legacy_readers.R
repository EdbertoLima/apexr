# ---- from legacy/read_APEX1501_paramDef.R -----------------------------


# Load parm definition
#
# @description Performs a Monte Carlo simulation using the stetting in an input list or input text file generated from a call to "inputGen" function.
#
# @param input A list or a file name containing simulation and SA parameters.
# @param usingTextFile A logical variable specifying weather to read input from a list object or a text file.
# @param savingInput4SA A logical variable specifying weather to save outputs.
#
# @return A list object containing uncertainty and sensitivity analysis settings and prior parameter distributions.
# @export
#
# @examples
# @import RODBC
# @import tidyverse
# @importFrom RODBC odbcConnectAccess2007
#


load.APEX1501_deftbl <- function(filePath = NULL){
  conn <- RODBC::odbcConnectAccess2007(filePath)
  tblAPEX_Def <- lapply(c(subset(RODBC::sqlTables(conn),
                                 TABLE_TYPE == "TABLE",
                                 TABLE_NAME)[, 1][grepl("_Def$",subset(RODBC::sqlTables(conn),
                                                                       TABLE_TYPE == "TABLE",
                                                                       TABLE_NAME)[, 1])],
                          subset(RODBC::sqlTables(conn),
                                 TABLE_TYPE == "TABLE",
                                 TABLE_NAME)[, 1][grepl("Out",subset(RODBC::sqlTables(conn),TABLE_TYPE == "TABLE", TABLE_NAME)[, 1])]),
                        RODBC::sqlFetch, channel = conn)

  names(tblAPEX_Def) <- c(subset(RODBC::sqlTables(conn),
                                 TABLE_TYPE == "TABLE",
                                 TABLE_NAME)[, 1][grepl("_Def$",subset(RODBC::sqlTables(conn),
                                                                       TABLE_TYPE == "TABLE",
                                                                       TABLE_NAME)[, 1])],
                          subset(RODBC::sqlTables(conn),
                                 TABLE_TYPE == "TABLE",
                                 TABLE_NAME)[, 1][grepl("Out",subset(RODBC::sqlTables(conn),
                                                                     TABLE_TYPE == "TABLE",
                                                                     TABLE_NAME)[, 1])]) |>  str_remove("tbl") |> str_remove("_Def")

  tblAPEX_Def <- lapply(tblAPEX_Def, as_tibble)
  closeAllConnections()
  return(tblAPEX_Def)
}

Create.IHCdf <- function(){
  dfIHC <- tibble::tibble(IHC = 0:27,
                          Def = c('Plow, cultivate, other',
                                  'Kill crop',
                                  'Harvest without kill',
                                  'Harvest once during simulation without kill',
                                  'Tractor',
                                  'Plant in rows',
                                  'Plant with drill',
                                  'Apply pesticide',
                                  'Irrigate',
                                  'Fertilize',
                                  'Bagging and Ties (cotton)',
                                  'Ginning',
                                  'Hauling',
                                  'Drying',
                                  'Burn',
                                  'Puddle',
                                  'Destroy puddle',
                                  'Builds furrow dikes',
                                  'Destroys furrow dikes',
                                  'Start grazing',
                                  'Stop grazing',
                                  'Scrape manure from pens',
                                  'Auto mow','Plastic cover',
                                  'Remove plastic cover',
                                  'Stop drainage system flow',
                                  'Resume drainage flow',
                                  'Add mulch'))
  return(dfIHC)
}


# Read APEX MAIN FILE -----------------------------------------------------

read_APEXFILE <- function(project_path = NULL, apex_file = 'APEXFILE.DAT'){
  
  fmt_APEXFILE <- tibble(APEXFILE = c('File','Filename'),
                         iFieldWidth = c(10,20))

  default_APEXFILE <- tibble(FFile = c("FSITE","FSUBA","FWPM","FWIND","FCROP","FTILL","FPEST","FFERT",
                                       "FSOIL","FOPSC","FTR55","FPARM","FMLRN","FPRNT","FHERD","FWLST","FPSO","FRFD","FLWE"),
                             FileName = paste0(c('SITECOM','SUBACOM', 'WPM1US','WINDUS','CROPCOM','TILLCOM','PESTCOM',
                                                 'FERTCOM','SOILCOM','OPSCCOM','TR55COM','PARM1501','MLRN1501',
                                                 'PRNT1501','HERD0','WDLSTCOM','PSOCOM','RFDTCOM','LWEPARM'),".DAT"),
                             Line = c(1:19))

  read_fwf(paste(project_path,apex_file,sep = "/"),
           col_positions = fwf_widths(fmt_APEXFILE$iFieldWidth,
                                      fmt_APEXFILE$APEXFILE))


}



read_APEXRUN <- function(project_path = NULL, apex_file = 'APEXRUN.DAT'){

  # def_APEXRUN <- tblAPEX_Def$APEXRUN
  def_APEXRUN <- getApexTables(tools::file_path_sans_ext(apex_file))$APEXRUN
  fmt_APEXRUN <- tibble(Parameter = c(def_APEXRUN$Parameter,'IRFT'),
                        Line = c(def_APEXRUN$Line,1),
                        ColMin = c(fwf_widths(c(10,rep(7,6)))$begin)+1,
                        ColMax = c(fwf_widths(c(10,rep(7,6)))$end))

  default_APEXRUN <-  tibble( ASTN = c(NA,'XXXXXXXXXX'),
                              ISIT = c(NA,0),IWPM = c(NA,0),
                              IWND = c(NA,0),ISUB = c(NA,0),
                              ISOL = c(NA,0), IRFT = c(NA,0))

  read_fwf(paste(project_path,apex_file,sep = "/"),
           fwf_positions(fmt_APEXRUN$ColMin,
                         fmt_APEXRUN$ColMax, fmt_APEXRUN$Parameter))

}

#### APEXCONT

read_APEXCONT <- function(project_path = NULL, apex_file = 'APEXCONT.DAT'){

  # def_APEXCONT <- tblAPEX_Def$APEXCONT
  def_APEXCONT <- getApexTables(tools::file_path_sans_ext(apex_file))$APEXCONT
  fmt_APEXCONT <- tibble((def_APEXCONT |> select(Parameter,Default,Line))[-c(1,2),],
                         FLine = c(rep(1,20),rep(2,26),rep(3,10),rep(4,10),rep(5,10),rep(6,10)),
                         iFieldWidth = c(rep(5,46),rep(8,40)))


  APEXCONT <- NULL
  for(line_idx in unique(fmt_APEXCONT$Line)){

    APEXCONT.file <- read_lines(paste(project_path,apex_file,sep = "/"))

    idx_var <- fmt_APEXCONT |>  filter(Line == line_idx) |>
              mutate(ColMin = fwf_widths(iFieldWidth, Parameter)$begin +1,
                     ColMax = fwf_widths(iFieldWidth, Parameter)$end)

    idx_var <- tibble('Parameter' = idx_var$Parameter,
                      'Var' = str_sub(APEXCONT.file[line_idx], start =  idx_var$ColMin,
                                      end = idx_var$ColMax) |>  str_trim())

    APEXCONT <- rbind(APEXCONT,idx_var)

  }
  return(APEXCONT)

}

read_PARM <- function(project_path = NULL, apex_file = "PARM1501.DAT"){

  # def_PARM <- tblAPEX_Def$APEXPARM
  def_PARM <- getApexTables(tools::file_path_sans_ext(apex_file))
  fmt_PARM1501 <- tibble(def_PARM$PARM1501 |> select(Parameter,Default,Line,ColMin,ColMax))[-1,]

  PARM1501 <- NULL
  for(line_idx in unique(fmt_PARM1501$Line)){

    PARM1501.file <- read_lines(paste(project_path,apex_file,sep = "/"))

    idx_var <- fmt_PARM1501 |>  filter(Line == line_idx)

    idx_var <- tibble('Parameter' = idx_var$Parameter,
                      'Var' = str_sub(PARM1501.file[line_idx], start =  idx_var$ColMin,
                                      end = idx_var$ColMax) |>  str_trim())

    PARM1501 <- rbind(PARM1501,idx_var)

  }
  return(PARM1501)
}

read_SITECOM <- function(project_path = NULL, apex_file = NULL){
  # fmt_SITECOM <- tibble(Parameter = c('ID','fileName'),
  #                        ColMin = c(1,7), ColMax = c(6,23))
  # 
  # read_fwf(paste(project_path,apex_file,sep = "/"),
  #          fwf_positions(fmt_SITECOM$ColMin,
  #                        fmt_SITECOM$ColMax, fmt_SITECOM$Parameter))

  read_fwf(paste(project_path, apex_file,sep = "/"),
           col_positions =fwf_positions(c(1,6,22),
                                        c(5,21,80), c("ID", 'FileName', "Note" )))
  }

read_APEXSITE <- function(project_path = NULL, apex_file = NULL){

  # def_APEXSITE <- tblAPEX_Def$APEXSITE  
  def_APEXSITE <-  getApexTables('APEXSITE')
  fmt_APEXSITE <- tibble(def_APEXSITE$APEXSITE |> select(Parameter,Default,Line,ColMin,ColMax))[-1,]

  APEXSITE <- NULL
  for(line_idx in unique(fmt_APEXSITE$Line)){

    APEXSITE.file <- read_lines(paste(project_path,apex_file,sep = "/"))

    idx_var <- fmt_APEXSITE |>  filter(Line == line_idx)

    idx_var <- tibble('Parameter' = idx_var$Parameter,
                      'Var' = str_sub(APEXSITE.file[line_idx], start =  idx_var$ColMin,
                                      end = idx_var$ColMax) |>  str_trim())

    APEXSITE <- rbind(APEXSITE,idx_var)

  }
  return(APEXSITE)
}

read_OPSCCOM <- function(project_path = NULL, apex_file = NULL, INPS = NULL){
  OPSCCOM <-  read_fwf(paste(project_path, apex_file,sep = "/"),
           col_positions =fwf_positions(c(1,6,21),
                                        c(5,20,39), c("ID", 'FileName', "Note" )))
  
  if(!is.null(INPS)){
    OPSCCOM <- OPSCCOM |>  
                filter(ID %in% INPS)
  }
   return(OPSCCOM)
  
}

read_APEXCROP <- function(project_path = NULL, apex_file = 'CROPCOM.DAT'){
  
  # def_CROP <- tblAPEX_Def$CROP
  def_CROP <-  getApexTables('CROP')
  fmt_CROP <- tibble(def_CROP$CROP |> select(Parameter,Default,Line,ColMin,ColMax) |>
                       filter(ColMin > 0))[-c(1,2),]
  
  read_fwf(paste(project_path,apex_file,sep = "/"),
           fwf_positions(fmt_CROP$ColMin,
                         fmt_CROP$ColMax, fmt_CROP$Parameter), skip = unique(fmt_CROP$Line)-1 )
}


read_APEXTILL <- function(project_path = NULL, apex_file = 'TILLCOM.DAT'){
  
  # def_TILL <- tblAPEX_Def$TILL
  def_TILL <-  getApexTables('TILL')
  fmt_TILL <- tibble(def_TILL$TILL |> select(Parameter,Default,Line,ColMin,ColMax) |>
                       filter(ColMin > 0))[-c(1,2),]
  
  TILL <-  read_fwf(paste(project_path,apex_file,sep = "/"),
                    fwf_positions(fmt_TILL$ColMin,
                                  fmt_TILL$ColMax, fmt_TILL$Parameter), skip = unique(fmt_TILL$Line)-1 )
  return(TILL)
}


# CROP --------------------------------------------------------------------

read_APEXOPSC <- function(project_path = NULL, apex_file = NULL){

  def_OPSC <-  getApexTables('OPSC')$OPSC
  fmt_OPSC <- tibble(def_OPSC |> select(Parameter,Default,Line,ColMin,ColMax) |>
                       filter(ColMin > 0))[-1,]

  OPSC <- NULL
  OPSC.file <- read_lines(paste(project_path,apex_file,sep = "/"))

  for(line_idx in 3:length(OPSC.file)){

    idx_var <- fmt_OPSC |>  filter(Line == 3)
    idx_var <- as_tibble(str_sub(OPSC.file[line_idx], start =  idx_var$ColMin,
                                      end = idx_var$ColMax) |>  str_trim() |> t())

    colnames(idx_var) <-  fmt_OPSC$Parameter[which(fmt_OPSC$Line == 3)]
    OPSC <- rbind(OPSC,
                  idx_var |> mutate(across(everything(), as.double)))
  }
  return(OPSC)
}

read_APEXheadOPSC <- function(project_path = NULL, apex_file = NULL){

  def_OPSC <-  getApexTables('OPSC')$OPSC
  fmt_OPSC <- tibble(def_OPSC |> select(Parameter,Default,Line,ColMin,ColMax) |>
                       filter(ColMin > 0))[-1,]

  OPSC <- NULL
  for(line_idx in 2){

    OPSC.file <- read_lines(paste(project_path,apex_file,sep = "/"))

    idx_var <- fmt_OPSC |>  filter(Line == line_idx)

    idx_var <- tibble('Parameter' = idx_var$Parameter,
                      'Var' = str_sub(OPSC.file[line_idx], start =  idx_var$ColMin,
                                      end = idx_var$ColMax) |>  str_trim())

    OPSC <- rbind(OPSC,idx_var)
  }
  return(OPSC)
}

# SOIL_COMP ---------------------------------------------------------------


read_SOILCOMP <- function(project_path = NULL, apex_file = NULL, INPS = NULL ){

  # def_SOILCOMP <- tblAPEX_Def$SOIL_COMP
  def_SOILCOMP <-  getApexTables('SOIL_COMP')$SOIL_COMP
  fmt_SOILCOMP <-  tibble(def_SOILCOMP |>  select(Parameter,Default,Line,ColMin,ColMax) |> filter(Line >0))

  SOILCOMP <- NULL
  for(line_idx in unique(fmt_SOILCOMP$Line)){

    SOILCOMP.file <- read_lines(paste(project_path,apex_file,sep = "/"))

    idx_var <- fmt_SOILCOMP |>  filter(Line == line_idx)

    idx_var <- tibble('Parameter' = idx_var$Parameter,
                      'Var' = str_sub(SOILCOMP.file[line_idx], start =  idx_var$ColMin,
                                      end = idx_var$ColMax) |>  str_trim())

    SOILCOMP <- rbind(SOILCOMP,idx_var)

  }
  return(SOILCOMP)

}

read_SOILLAYER <- function(project_path = NULL, apex_file = NULL, INPS = NULL ){

  # def_SOILLAYER <- tblAPEX_Def$SOIL_LAYER 
  def_SOILLAYER <-  getApexTables('SOIL_LAYER')$SOIL_LAYER
  fmt_SOILLAYER <-  tibble(def_SOILLAYER |>  select(Parameter,Default,Line,ColMin,ColMax) |> filter(Line >0))


  SOILLAYER.file <- read_lines(paste(project_path,apex_file,sep = "/"))
  SOILLAYER_df <- NULL

  for(line_idx in 1:48){

    SOILLAYER.var <- cbind(fmt_SOILLAYER[[line_idx,'Parameter']], unlist(strsplit(SOILLAYER.file[fmt_SOILLAYER[[line_idx,'Line']]], "(?<=.{8})", perl = TRUE)) |> trimws() |> t())
    SOILLAYER_df <- rbind(SOILLAYER_df,SOILLAYER.var)
  }

  column_Layer <- c('Parameter', paste0("LAYER_",1:(ncol(SOILLAYER_df)-1)))
  SOILLAYER_df <- data.frame(SOILLAYER_df)
  colnames(SOILLAYER_df) <- column_Layer
  SOILLAYER_df <- SOILLAYER_df |> select(where(~ !all(. == "")))

  return(SOILLAYER_df)

}

read_SOILCOM <- function(project_path = NULL, apex_file = NULL, INPS = NULL){
 
  read_fwf(paste(project_path, apex_file,sep = "/"),
           col_positions =fwf_positions(c(1,6,21),
                                        c(5,20,80), c("ID", 'FileName', "Note" ))) |> 
  
   # read_fwf(paste(project_path, apex_file,sep = "/"),
   #         col_positions =fwf_positions(c(1,6,23),
   #                                      c(5,21,39), c("ID", 'FileName', "Note" ))) |>
    filter(ID %in% INPS)
  
}

# SUBAREA -----------------------------------------------------------------

read_SUBAREA <- function(project_path = NULL, apex_file = NULL ){

  # def_SUBAREA <- tblAPEX_Def$SUBAREA  
  def_SUBAREA <-  getApexTables('SUBAREA')$SUBAREA
  fmt_SUBAREA <-  tibble(Parameter = c('SNUM','TITLE','INPS','IOPS','IOW','II','IAPL','Notused','NVCN','IWTH','IPTS',
                                'ISAO','LUNS','IMW','SNO','STDO','YCT','XCT','AZM','SAEL','FL','FW','ANGL','WSA','CHL','CHD','CHS','CHN',
                                'SLP','SPLG','UPN','FFPQ','URBF','RCHL','RCHD','RCBW','RCTW','RCHS','RCHN','RCHC','RCHK','RFPW','RFPL','SAT1',
                                'FPS1','RSEE','RSAE','RVE0','RSEP','RSAP','RVP0','RSV','RSRR','RSYS','RSYN','RSHC','RSDP','RSBD','PCOF','BCOF',
                                'BFFL','WTMN','WTMX','WTBL','GWST','GWMX','RFTT','RFPK','NIRR','IRR','IRI','IFA','LM','IFD','IDR','IDF1','IDF2',
                                'IDF3','IDF4','IDF5','IDF6','IRRS','IRRW','BIR','EFI','VIMX','ARMN','ARMX','BFT','FNP4','FMX','DRT','FDSF','PEC',
                                'DALG','VLGN','COWW','DDLG','SOLQ','SFLG','FNP2','FNP5','FIRG','NY (1)','NY (2)','NY (3)','NY (4)','NY (5)','NY (6)',
                                'NY (7)','NY (8)','NY (9)','NY(10)','XTP (1)','XTP (2)','XTP (3)','XTP (4)','XTP (5)','XTP (6)','XTP (7)','XTP (8)','XTP (9)','XTP(10)'),
                         FLine = c(rep(1,2), rep(2,12),rep(3,9),rep(4,10),rep(5,12),rep(6,10),rep(7,13),
                                   rep(8,15),rep(9,10),rep(10,10),rep(11,10),rep(12,10)),
                         iFieldWidth = c(8,8, rep(10,66),
                                         4,1, rep(5,13),
                                         rep(10,40)))

  SUBAREA.file <- read_lines(paste(project_path,apex_file,sep = "/"))
  SUBAREA_chunks <- split(SUBAREA.file, rep(1:ceiling(length(SUBAREA.file) / 12), each = 12))
  SUBAREA_df <- data.frame(Parameter = fmt_SUBAREA |>
                             select(Parameter))


  for(chunk_idx in 1:length(SUBAREA_chunks)){

    # print(chunk_idx)
    chunk_lines <- SUBAREA_chunks[[chunk_idx]]
    SUBAREA <- NULL
    for(line_idx in unique(fmt_SUBAREA$FLine)){
      # print(chunk_lines)
      # SUBAREA.file <- read_lines(paste(project_path,apex_file,sep = "/"))

      idx_var <- fmt_SUBAREA |>  filter(FLine == line_idx) |>
        mutate(begin = fwf_widths(iFieldWidth,Parameter)$begin,
               end = fwf_widths(iFieldWidth,Parameter)$end)

      idx_var <- tibble('Parameter' = idx_var$Parameter,
                        'PARM' = str_sub(chunk_lines[line_idx], start =  idx_var$begin+1,
                                         end = idx_var$end) |>  str_trim())

      SUBAREA <- rbind(SUBAREA,idx_var)

    }
    # return(SUBAREA)

    SUBAREA_df[[paste0("Headwaters_", chunk_idx)]] <- SUBAREA$PARM

  }
  return(SUBAREA_df)

}


#### READ FERT ####

read_APEXFERT <- function(project_path = NULL, apex_file = 'FERTCOM.DAT'){

  # def_FERT <- tblAPEX_Def$FERT  
  def_FERT <- getApexTables('FERT')$FERT
  fmt_FERT <- tibble(def_FERT |> select(Parameter,Default,Line,ColMin,ColMax) |>
                       filter(ColMin > 0))

  FERT <-  read_fwf(paste(project_path,apex_file,sep = "/"),
                    fwf_positions(fmt_FERT$ColMin,
                                  fmt_FERT$ColMax, fmt_FERT$Parameter), skip = 2 )
  return(FERT)
}


#### SUBACOM.DAT #####

read_SUBACOM <- function(project_path = NULL, apex_file = NULL  ){
  
  read_fwf(paste(project_path, apex_file,sep = "/"),
           col_positions =fwf_positions(c(1,6,22),
                                        c(5,21,80), c("ID", 'FileName', "Note" )))
  # read_fwf(paste(project_path, apex_file,sep = "/"),
  #          col_positions =fwf_positions(c(1,6,23),
  #                                       c(5,22,39), c("ID", 'FileName', "Note" ))) #|>
    # filter(ID == ISUB)

}


#### PRNT1501.DAT #####

read_PRNT1501 <- function(project_path = NULL, apex_file = NULL  ){

  fmt_APEXPRNT <- tibble(ID = c(1:60),
                       Parameter = c('OUT','MAN','SUS','ASA','SWT','DPS','MSA','AWP','DHY','WSS','SAD','HYC','DRS',
                       'BUF','MWS','DWS','AWS','DGZ','DUX','DDD','ACN','DCN','SCX','ACY','EFR','EHY','APS','MSW','DPW','SPS','ACO','SWN','Not enabled','SAO','RCH','ERX','DMR','STR','MRH','MGZ',
                       'DNC','DHS','MSX','DGN','DPD','ASL','MS5','AS5','SUM','SOT',rep("Not enabled",10)),
         Line = rep(12:14, each = 20),
         ColMin = rep(fwf_widths(c(rep(4,20)))$begin+1,3),
         ColMax = rep(fwf_widths(c(rep(4,20)))$end,3))

  #
  APEXPRNT <- NULL
  for(line_idx in unique(fmt_APEXPRNT$Line)){

    APEXPRNT.file <- read_lines(paste(project_path,apex_file,sep = "/"))

    idx_var <- fmt_APEXPRNT |>  filter(Line == line_idx)

    idx_var <- tibble('ID' = idx_var$ID,
                      'Parameter' = idx_var$Parameter,
                      'Var' = str_sub(APEXPRNT.file[line_idx], start =  idx_var$ColMin,
                                      end = idx_var$ColMax) |>  str_trim())

    APEXPRNT <- rbind(APEXPRNT,idx_var)

  }
  APEXPRNT <- left_join(APEXPRNT,  getApexTables('OUTPUT_FILES')$OUTPUT_FILES , by = c( "ID" ="ID" )) |>
              select("ID", 'Parameter', 'Var','FileDesc' ) |>  mutate(Var = as.integer(Var))
  return(APEXPRNT)

}

read_WDLST <- function(project_path = NULL, apex_file = NULL, IWTH = NULL){
    
    read_fwf(paste(project_path, apex_file ,sep = "/")) |> 
    stats::setNames(c("ID", "FileName", "Latitude", "Longitude", "ElevationComment")) |> 
             # col_positions =fwf_positions(c(1,6,21),
             #                              c(5,20,80), c("ID", 'FileName', "Note" ))) |> 
      
      # read_fwf(paste(project_path, apex_file,sep = "/"),
      #         col_positions =fwf_positions(c(1,6,23),
      #                                      c(5,21,39), c("ID", 'FileName', "Note" ))) |>
      filter(ID %in% IWTH)
}
  


# Read outputs ------------------------------------------------------------

read_AWP<- function(file.path){
  
fmt_AWPOUT <- tibble::tibble(Parameter = read_fwf(file.path, skip =9, n_max = 1,trim_ws = TRUE,) |> 
                                            transpose() |>  unlist() |>  unname() |>  str_replace("/",".")) |>  
  mutate(ColMin = fwf_widths(c(9,rep(12,length(Parameter)-1)))$begin+1,
         ColMax = fwf_widths(c(9,rep(12,length(Parameter)-1)))$end)

AWPOUT <- read_fwf(file.path, fwf_positions(fmt_AWPOUT$ColMin,
                                            fmt_AWPOUT$ColMax, fmt_AWPOUT$Parameter), skip = 10 )
return(AWPOUT)

}


read_ACY <- function(file.path){
  fmt_ACYOUT <- tibble::tibble(Parameter = c(read_lines(file.path, skip =8, n_max = 1) |> strsplit( "[ ]+") |>  unlist())[-1] |> 
                                              str_replace("#","s")) |>  
    mutate(ColMin = fwf_widths(c(9,8,5,5,5,rep(10,length(Parameter)-5)))$begin+1,
           ColMax = fwf_widths(c(9,8,5,5,5,rep(10,length(Parameter)-5)))$end)
  
  
  ACYOUT <- read_fwf(file.path, fwf_positions(fmt_ACYOUT$ColMin,
                                              fmt_ACYOUT$ColMax, fmt_ACYOUT$Parameter), skip = 9 )
  return(ACYOUT)
}


read_SAD <- function(file.path){
   fmt_SADOUT <- tibble::tibble(Parameter =c("SA", read_fwf(file.path, skip =9, n_max = 1,trim_ws = TRUE,)[,-1] |> transpose() |> unlist() |>  unname())) |>  
                  mutate(ColMin = fwf_widths(c(9,8,5,5,5,rep(10,length(Parameter)-5)))$begin+1,
                         ColMax = fwf_widths(c(9,8,5,5,5,rep(10,length(Parameter)-5)))$end)
  
  
  SADOUT <- read_fwf(file.path, 
                   skip =10, fwf_positions(fmt_SADOUT$ColMin, fmt_SADOUT$ColMax,
                                           col_names = fmt_SADOUT$Parameter)) # |> 
                    # mutate(DATE = as.Date(paste0(sprintf("%04d", Y), "-", sprintf("%02d", M), "-", sprintf("%02d", D))),
                    #        jday = format(DATE, "%j"),
                    #        .before = 1) 
                  
  return(SADOUT)
  
}


read_outSoilData <- function(filepath = NULL){
  read_lines(filepath) |>  grep("WATERSHED SUMMARY TABLE",x = _)
  read_lines(filepath) |>  grep("BALANCE",x = _)
  
  line2skip <-  read_lines(filepath) |>  grep("FINAL SOIL",x = _)+4
  endsoil <-  read_lines(filepath) |>  grep("ERODED SOIL THICKNESS",x = _)
  lineMax <- read_lines(filepath) |>  grep("TOTAL",x = _)
  linetotal <- lineMax[lineMax > line2skip[1] & lineMax < endsoil] -1
  lineMax <- lineMax[lineMax > line2skip[1] & lineMax < endsoil] -line2skip
  
  
  soil.df <- cbind(  read_fwf(filepath,
                              col_positions =fwf_positions(c(15,23,31,39,111),c(23,31,39,47,119),
                                                           c("WCPOR", "WCFC", "WCWP", "WCCURNT","CRORSD")),skip = linetotal[1] , n_max = 1),
                     
                     read_fwf(filepath,
                              col_positions =fwf_positions(c(63,71,79,87,95,103,111,119,127,135,143),c(71,79,87,95,103,111,119,127,135,143,151),
                                                           c( "MINPLAB", "MINPACT", "MINPSTB", "ORGP", "NO3N", "ORGN","SOLK","EXCK","FIXK", "ORGC", "SALT")),skip = linetotal[2] , n_max = 1))
  
  return(soil.df)
}


read_soilwaterbalance <- function(filepath = NULL){
  lines <- read_lines(filepath)
  position <- grep("WATER BALANCE", lines)
  endpost <- abs(grep("N BALANCE", lines)-grep("WATER BALANCE", lines))-2
  endpost[length(endpost)] <- utils::tail(abs(grep("TOTAL SEDIMENT BALANCE", lines)-grep("WATER BALANCE", lines)),1)-4

  sites <- tibble("id" = lines[grep("WATER BALANCE", lines)] |> str_split("ID=", simplify = T )  |> as_tibble() |> 
                           mutate_all(str_trim)  |>  pull(2),
                  "n_max"  = endpost) |>  mutate(id =  ifelse(id == "", "Total",id ))
  
  idx = 1
  WBlist = list()
  while (idx <= length(position)) {
    
    APEXOUT.WB <-  read_fwf(filepath,
                            col_positions = fwf_widths(c(5,rep(c(4,1,13,2),6)),
                                                       c("",rep(c("var","","valeu",""),6))),
                            skip = position[idx],n_max = sites[[idx,'n_max']]) 
    
    APEXOUT.WB <- tibble(var = unlist(APEXOUT.WB[grep("var",names(APEXOUT.WB))]),
                        value = unlist(APEXOUT.WB[grep("valeu",names(APEXOUT.WB))]))
    
    WBlist[[idx]] <-  cbind(sites[idx,1], APEXOUT.WB[!is.na(APEXOUT.WB$var),]  |> 
                              column_to_rownames(var = 'var' ) |>  t() |>  data.frame())
    
    WBlist[[idx]]  <- WBlist[[idx]]  |> mutate(across(2:ncol(WBlist[[idx]]), as.double)) |>  tibble()
    idx = idx +1
    
  }
  
  WBvaleus  <- bind_rows(WBlist)
  return(WBvaleus)
  
}


read_soilCarbonbalance <- function(filepath = NULL){
  lines <- read_lines(filepath)
  position <- grep("C BALANCE", lines)
  endpost <- abs(grep("P BALANCE", lines)-grep("C BALANCE", lines))-2
  # endpost[length(endpost)] <- utils::tail(abs(grep("TOTAL SEDIMENT BALANCE", lines)-grep("WATER BALANCE", lines)),1)-4

  sites <- tibble("id" = lines[grep("C BALANCE", lines)] |> str_split("ID=", simplify = T )  |> as_tibble() |> 
                           mutate_all(str_trim)  |>  pull(2),
                  "n_max"  = endpost) |>  mutate(id =  ifelse(id == "", "Total",id ))
  
  idx = 1
  CBlist = list()
  while (idx <= length(position)) {
    
    APEXOUT.CB <-  read_fwf(filepath,
                            col_positions = fwf_widths(c(5,rep(c(4,1,13,2),6)),
                                                       c("",rep(c("var","","valeu",""),6))),
                            skip = position[idx],n_max = sites[[idx,'n_max']]) 
    
    APEXOUT.CB <- tibble(var = unlist(APEXOUT.CB[grep("var",names(APEXOUT.CB))]),
                        value = unlist(APEXOUT.CB[grep("valeu",names(APEXOUT.CB))]))
    
    CBlist[[idx]] <-  cbind(sites[idx,1], APEXOUT.CB[!is.na(APEXOUT.CB$var),]  |> 
                              column_to_rownames(var = 'var' ) |>  t() |>  data.frame())
    
    CBlist[[idx]]  <- CBlist[[idx]]  |> mutate(across(2:ncol(CBlist[[idx]]), as.double)) |>  tibble()
    idx = idx +1
    
  }
  
  CBvaleus  <- bind_rows(CBlist)
  return(CBvaleus)
  
}

read_totalwaterbalance <- function(filepath = NULL){
  lines <- read_lines(filepath)
  position <- grep("TOTAL WATER BALANCE", lines)
  
  APEXOUT.TWB <-  read_fwf(filepath,
                           col_positions = fwf_widths(c(5,rep(c(4,1,13,2),6)),
                                                      c("",rep(c("var","","valeu",""),6))),
                           skip = position,n_max = 4) 
  
  APEXOUT.TWB <- tibble(var = unlist(APEXOUT.TWB[grep("var",names(APEXOUT.TWB))]),
                        value = unlist(APEXOUT.TWB[grep("valeu",names(APEXOUT.TWB))])) |>  stats::na.omit() |> 
    column_to_rownames(var = 'var' ) |>  t() |>  data.frame()
  return(APEXOUT.TWB)
  
}



read_soilNbalance <- function(filepath = NULL){
  lines <- read_lines(filepath)
  position <- grep("N BALANCE", lines)
  endpost <- abs(utils::head(grep("N BALANCE", lines),-1)-grep("C BALANCE", lines))-2
  endpost <-  c(endpost,abs(grep("TOTAL N BALANCE", lines)-grep("TOTAL WATER BALANCE", lines))-4)
  
  sites <- tibble("id" = lines[grep("WATER BALANCE", lines)] |> str_split("ID=", simplify = T )  |> as_tibble() |> 
                    mutate_all(str_trim)  |>  pull(2),
                  "n_max"  = endpost) |>  mutate(id =  ifelse(id == "", "Total",id ))
  
  idx = 1
NBlist = list()
while (idx <= length(position)) {
  
  APEXOUT.NB <-  read_fwf(filepath,
                          col_positions = fwf_widths(c(5,rep(c(4,1,13,2),6)),
                                                     c("",rep(c("var","","valeu",""),6))),
                          skip = position[idx],n_max = sites[[idx,'n_max']]) 
  
  
  APEXOUT.NB <- tibble(var = unlist(APEXOUT.NB[grep("var",names(APEXOUT.NB))]),
                       value = unlist(APEXOUT.NB[grep("valeu",names(APEXOUT.NB))]))
  
  
  
  NBlist[[idx]] <-  cbind(sites[idx,1], APEXOUT.NB[!is.na(APEXOUT.NB$var),] |> 
                            column_to_rownames(var = 'var' ) |>  t() |>  data.frame())
  

  NBlist[[idx]] <- NBlist[[idx]] |> mutate(across(2:ncol(NBlist[[idx]]), as.double)) |>  tibble()
  idx = idx +1
}

NBvaleus  <- bind_rows(NBlist)
return(NBvaleus)
  
}


read_totalNbalance <- function(filepath = NULL){
  lines <- read_lines(filepath)
  position <- grep("N BALANCE", lines)[2]
  
  APEXOUT.TNB <-  read_fwf(filepath,
                           col_positions = fwf_widths(c(5,rep(c(4,1,13,2),6)),
                                                      c("",rep(c("var","","valeu",""),6))),
                           skip = position,n_max = 4) 
  
  APEXOUT.TNB <- tibble(var = unlist(APEXOUT.TNB[grep("var",names(APEXOUT.TNB))]),
                        value = unlist(APEXOUT.TNB[grep("valeu",names(APEXOUT.TNB))])) |>  
    stats::na.omit() |> 
    column_to_rownames(var = 'var' ) |>  t() |>  data.frame()
  
  
  return(APEXOUT.TNB)
  
}


read_AvgAnnual <- function(filepath = NULL){
  lines <- read_lines(filepath)
position <- grep("AVE ANNUAL VALUES", lines)+2


lidx = 1
checkln <- all(lines[position+1] == c("",""))
while(all(checkln) != TRUE) {
  lines[position+lidx]
  lidx = 1+lidx
  checkln <- all(lines[position+lidx] == c("",""))
}

sites <- tibble("id" = lines[grep("WATER BALANCE", lines)] |> str_split("ID=", simplify = T )  |> as_tibble() |> 
                  mutate_all(str_trim)  |>  pull(2) |>  utils::head(-1),
                "n_max"  = lidx)

idx = 1
APEXOUTlist = list()
while (idx <= length(position)) {
  
APEXOUT.AVG <-  read_fwf(filepath,
                         col_positions = fwf_widths(c(6,rep(c(6,12),6)),
                                                    c("",rep(c("var","valeu"),6))),
                         skip = position[idx],n_max =  sites[[idx,'n_max']]) 

APEXOUT.AVG <-     tibble(var = unlist(APEXOUT.AVG[grep("var",names(APEXOUT.AVG))]),
                      value = unlist(APEXOUT.AVG[grep("valeu",names(APEXOUT.AVG))])) |>  stats::na.omit()

APEXOUTlist[[idx]]  <- cbind(sites[idx,1], APEXOUT.AVG[!APEXOUT.AVG |>  pull(1) |> unname() |> 
                    duplicated(),] |>  tibble::column_to_rownames(var = 'var' ) |>  t() |>  data.frame()) |>  tibble()
  
APEXOUTlist[[idx]]  <- APEXOUTlist[[idx]]  |> mutate(across(2:ncol(APEXOUTlist[[idx]]), as.double)) |>  tibble()

idx =idx+1
}


APEXOUT  <- bind_rows(APEXOUTlist)
return(APEXOUT)
 
}



read_MSX  <- function(file.path) {
  MSXOUT <- read_fwf(file.path,
                     skip = 15) |>
    stats::setNames(
      c(
        "SUBAREA",
        "ID",
        "YYYY",
        "YR",
        "MO",
        "LAYNO",
        "DEPTH",
        "WATERCONTENT_POR",
        "WATERCONTENT_FC",
        "WATERCONTENT_WP",
        "WATERCONTENT_CURNT",
        "SATCOND_VERT",
        "SATCOND_HORZ",
        "BULKDEN_33KPA",
        "BULKDEN_OVDRY",
        "TEXTURE_SAND",
        "TEXTURE_SILT",
        "TEXTURE_CLAY",
        "TEXTURE_ROCK",
        "CROP_RSD",
        "PH",
        "SUM_BASE",
        "CEC",
        "AL_SAT",
        "CACO3",
        "PSORP_RTO",
        "MINP_LAB",
        "MINP_ACT",
        "MINP_STB",
        "ORG_P",
        "NO3_N",
        "ORG_N",
        "ORG_C"
      )
    )
  
  return(MSXOUT)
  
}


read_DHS <- function(file.path) {
  
  DHScollNames <-  read_lines(file.path,
                              skip = 8, n_max = 1)  |> 
    trimws() |>  str_split("\\s+", simplify = TRUE) 
  DHSOUT <- read_fwf(file.path, skip = 9,
           col_positions =  fwf_widths(c(5,4,4,rep(12,length(DHScollNames)-3)))) |>  
    stats::setNames(DHScollNames)
  
  return(DHSOUT)
  
}






