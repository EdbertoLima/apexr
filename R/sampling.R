# ---- from create_sampling_design_matrix.R -----------------------------

par_to_sample_matrix <- function(params,
                                 gsa_method = NULL,
                                 path_sampling_object = NULL,
                                 save_sampling_object = FALSE) {
  
  allparameter <-  format_apex_parameter(params)
  
  uncertainParameters <- list(parmcom = par_extract(allparameter$values |>
                                                       select(c(allparameter$definition |>
                                                                  filter(file_name == "PARM1501" & change != "constval"))[["par_name"]])),
                              apexcont = par_extract( allparameter$values |>
                                                         select(c(allparameter$definition |>
                                                                    filter(file_name == "APEXCONT" & change != "constval"))[["par_name"]])),
                              soilcom = par_extract(allparameter$values |>
                                                       select(c(allparameter$definition |>
                                                                  filter(file_name == "SOILCOM" & change != "constval"))[["par_name"]])),
                              cropcom = par_extract(allparameter$values |>
                                                       select(c(allparameter$definition |>
                                                                  filter(file_name == "CROPCOM"  & change != "constval"))[["par_name"]])),
                              constat =  allparameter$values |> select(c(allparameter$definition |> filter(change == "constval" ))[["par_name"]]) |> slice(1L),
                              ccprojection = tibble(),
                              block = tibble()
  )
  
  categories <- c("parmcom", "apexcont", "soilcom", "cropcom", "ccprojection")
  selectedCategories <- categories[sapply(uncertainParameters, function(x) ncol(x) != 0)] |>  na.exclude() |>  as.character()
  
  if (length(selectedCategories) == 0) {
    stop("No uncertain parameter was found!")
  } else {
    allUncertainParameters <- do.call(cbind, lapply(selectedCategories, function(cat) uncertainParameters[[cat]]))
  }
  
  sampling_object <- create_sample_matrix(allUncertainParameters, 
                                          gsa_method)

  input_sampling_object <- list(sampling_object = sampling_object,
                                ParmcomParams = uncertainParameters$parmcom,
                                apexcontParms = uncertainParameters$apexcont,
                                soilcomParms = uncertainParameters$soilcom,
                                cropcomParms = uncertainParameters$cropcom, 
                                ccprojection = uncertainParameters$ccprojection, 
                                 block = uncertainParameters$block,
                                 definition = allparameter$definition)
  
  if (isTRUE(save_sampling_object)) {
    save(input_sampling_object,
         file = paste0(path_sampling_object, "/", toupper(gsa_method$method), "_", "GSA_WorkSpace", ".RData")) }
  return(input_sampling_object)
}

create_sample_matrix <- function(allUncertainModelParameters, gsa_method){
  
  lowerLimits <- as.vector(allUncertainModelParameters[1,], mode = "numeric")
  upperLimits <- as.vector(allUncertainModelParameters[2,], mode = "numeric")
  
  method = toupper(gsa_method$method)

  # Method settings come from gsa_method$arguments (the original code read the
  # globals `sampleSize` and `saParms`, which only existed in old scripts).
  args <- gsa_method$arguments
  sampleSize <- args$samplesize
  saParms <- list(morrisRFactor = args$r %||% args$morrisRFactor,
                  morrisLevels  = args$levels %||% args$morrisLevels,
                  sobolOrder    = args$order)
  
  if (method == "MORRIS") {
    gsaObject <- sensitivity::morris(model = NULL, 
                                     factor = names(allUncertainModelParameters),
                                     r = as.numeric(saParms$morrisRFactor) ,
                                     design = list(method = "oat", levels = as.numeric(saParms$morrisLevels), grid.jump = 1),
                                     binf = lowerLimits, bsup = upperLimits, scale = TRUE)
    gsaObject$X <- as.data.frame(gsaObject$X);
    gsaObject
  }
  
  else if (method == "LHS") {
    
    n_sample <- sampleSize
    par_cal <- allUncertainModelParameters
    n_par <- ncol(allUncertainModelParameters)
    
    X <- lhs::randomLHS(n = n_sample, k = n_par) |>
      as_tibble(.name_repair = "minimal") |>
      set_names(names(par_cal))  |>
      map2_df( par_cal, ~ (.x * (.y[2] - .y[1]) + .y[1]))
    gsaObject = list(X = X)
  }
  
  else if (method == "SENSOBOL") {
    
    matrices <- gsa_method$arguments$matrices
    n_sample <- gsa_method$arguments$samplesize
    par_cal <- allUncertainModelParameters
    # n_par <- ncol(allUncertainModelParameters)
    order <-   gsa_method$arguments$order
    type <-    gsa_method$arguments$type
 
    
    if(!is.character(order)){
      order <- switch(order, "1" = "first", "2" = "second", "3" = "third", "4" = "fourth" )
    }
    
    mat <- sensobol::sobol_matrices(matrices = matrices %||% c("A", "B", "AB"), 
                                    N = n_sample, 
                                    params = names(par_cal), 
                                    order = order, 
                                    type = type ) |>
    as_tibble() 
    X<- mat |>  map2_df(par_cal, ~ (.x * (.y[2] - .y[1]) + .y[1]))
    
    gsaObject = list(mat = mat,
                     X = X)
  }
  
  else if (method == "SRC") {
    X <- allUncertainModelParameters[-1, ]
    X[1, ] = array(NaN, dim = c(1, length(X)))
    X <- dataFrameAug(X, sampleSize)
    xSize <- dim(X)
    i = 1
    while (i <= xSize[2]) {
      X[i] <- runif(sampleSize, min = lowerLimits[i],
                    max = upperLimits[i])
      i = i + 1
    }
    gsaObject = list(X = X)
  }
  
  else if (method == "SRRC") {
    X <- allUncertainModelParameters[-1, ]
    X[1, ] = array(NaN, dim = c(1, length(X)))
    X <- dataFrameAug(X, sampleSize)
    xSize <- dim(X)
    i = 1
    while (i <= xSize[2]) {
      X[i] <- runif(sampleSize, min = lowerLimits[i],
                    max = upperLimits[i])
      i = i + 1
    }
    gsaObject = list(X = X)
  }
  else if (method == "SOBOL") {
    X1 <- allUncertainModelParameters[-1, ]
    X2 <- allUncertainModelParameters[-1, ]
    X1[1, ] = array(NaN, dim = c(1, length(X1)))
    X2[1, ] = array(NaN, dim = c(1, length(X2)))
    X1 <- dataFrameAug(X1, sampleSize)
    X2 <- dataFrameAug(X2, sampleSize)
    xSize <- dim(X1)
    i = 1
    while (i <= xSize[2]) {
      X1[i] <- runif(sampleSize, min = lowerLimits[i],
                     max = upperLimits[i])
      X2[i] <- runif(sampleSize, min = lowerLimits[i],
                     max = upperLimits[i])
      i = i + 1
    }
    gsaObject <- sensitivity::sobol(model = NULL, X1 = X1, X2 = X2,
                                    order = saParms$sobolOrder,
                                    nboot = 0, conf = 0.95)
  }
  else if (method == "SOBOL2002") {
    X1 <- allUncertainModelParameters[-1, ]
    X2 <- allUncertainModelParameters[-1, ]
    X1[1, ] = array(NaN, dim = c(1, length(X1)))
    X2[1, ] = array(NaN, dim = c(1, length(X2)))
    X1 <- dataFrameAug(X1, sampleSize)
    X2 <- dataFrameAug(X2, sampleSize)
    xSize <- dim(X1)
    i = 1
    while (i <= xSize[2]) {
      X1[i] <- runif(sampleSize, min = lowerLimits[i],
                     max = upperLimits[i])
      X2[i] <- runif(sampleSize, min = lowerLimits[i],
                     max = upperLimits[i])
      i = i + 1
    }
    gsaObject <- sensitivity::sobol2002(model = NULL, X1 = X1, X2 = X2,
                                        nboot = 0, conf = 0.95)
  }
  else if (method == "SOBOL2007") {
    X1 <- allUncertainModelParameters[-1, ]
    X2 <- allUncertainModelParameters[-1, ]
    X1[1, ] = array(NaN, dim = c(1, length(X1)))
    X2[1, ] = array(NaN, dim = c(1, length(X2)))
    X1 <- dataFrameAug(X1, sampleSize)
    X2 <- dataFrameAug(X2, sampleSize)
    xSize <- dim(X1)
    i = 1
    while (i <= xSize[2]) {
      X1[i] <- runif(sampleSize, min = lowerLimits[i],
                     max = upperLimits[i])
      X2[i] <- runif(sampleSize, min = lowerLimits[i],
                     max = upperLimits[i])
      i = i + 1
    }
    gsaObject <- sensitivity::sobol2007(model = NULL, X1 = X1, X2 = X2,
                                        nboot = 0, conf = 0.95)
  }
  else if (method == "SOBOLEFF") {
    X1 <- allUncertainModelParameters[-1, ]
    X2 <- allUncertainModelParameters[-1, ]
    X1[1, ] = array(NaN, dim = c(1, length(X1)))
    X2[1, ] = array(NaN, dim = c(1, length(X2)))
    X1 <- dataFrameAug(X1, sampleSize)
    X2 <- dataFrameAug(X2, sampleSize)
    xSize <- dim(X1)
    i = 1
    while (i <= xSize[2]) {
      X1[i] <- runif(sampleSize, min = lowerLimits[i],
                     max = upperLimits[i])
      X2[i] <- runif(sampleSize, min = lowerLimits[i],
                     max = upperLimits[i])
      i = i + 1
    }
    gsaObject <- sobolEff(model = NULL, X1 = X1, X2 = X2,
                          order = 1L, nboot = 0, conf = 0.95)
  }
  else if (method == "SOBOLJANSEN") {
    X1 <- allUncertainModelParameters[-1, ]
    X2 <- allUncertainModelParameters[-1, ]
    X1[1, ] = array(NaN, dim = c(1, length(X1)))
    X2[1, ] = array(NaN, dim = c(1, length(X2)))
    X1 <- dataFrameAug(X1, sampleSize)
    X2 <- dataFrameAug(X2, sampleSize)
    xSize <- dim(X1)
    i = 1
    while (i <= xSize[2]) {
      X1[i] <- runif(sampleSize, min = lowerLimits[i],
                     max = upperLimits[i])
      X2[i] <- runif(sampleSize, min = lowerLimits[i],
                     max = upperLimits[i])
      i = i + 1
    }
    gsaObject <- sensitivity::soboljansen(model = NULL, X1 = X1, X2 = X2,
                                          nboot = 0, conf = 0.95)
  }
  else if (method == "SOBOLMARA") {
    X <- allUncertainModelParameters[-1, ]
    X[1, ] = array(NaN, dim = c(1, length(X)))
    X <- dataFrameAug(X, sampleSize)
    xSize <- dim(X)
    i = 1
    while (i <= xSize[2]) {
      X[i] <- runif(sampleSize, min = lowerLimits[i],
                    max = upperLimits[i])
      i = i + 1
    }
    gsaObject <- sensitivity::sobolmara(model = NULL, X1 = X)
  }
  else if (method == "SOBOLMARTINEZ") {
    X1 <- allUncertainModelParameters[-1, ]
    X2 <- allUncertainModelParameters[-1, ]
    X1[1, ] = array(NaN, dim = c(1, length(X1)))
    X2[1, ] = array(NaN, dim = c(1, length(X2)))
    X1 <- dataFrameAug(X1, sampleSize)
    X2 <- dataFrameAug(X2, sampleSize)
    xSize <- dim(X1)
    i = 1
    while (i <= xSize[2]) {
      X1[i] <- runif(sampleSize, min = lowerLimits[i],
                     max = upperLimits[i])
      X2[i] <- runif(sampleSize, min = lowerLimits[i],
                     max = upperLimits[i])
      i = i + 1
    }
    gsaObject <- sensitivity::sobolmartinez(model = NULL, X1 = X1, X2 = X2,
                                            nboot = 0, conf = 0.95)
  }
  
  else if (method=="FAST99") {
    
    lowerLimits <- as.vector(allUncertainModelParameters[1,], mode = "numeric")
    upperLimits <- as.vector(allUncertainModelParameters[2,], mode = "numeric")
    limitList <- list()
    i=1
    while (i<=ncol(allUncertainModelParameters)) {
      limitList[[i]] <- list(min=lowerLimits[i],max=upperLimits[i])
      i=i+1
    }
    
    gsaObject <- sensitivity::fast99(model = NULL, factor = names(allUncertainModelParameters),
                                     n = sampleSize, M = 4,
                                     q = rep("qunif",ncol(allUncertainModelParameters)),q.arg = limitList)
    
  }
  else if (method=="KSTEST") {
    
    X <- allUncertainModelParameters[-1, ]
    X[1, ] = array(NaN, dim = c(1, length(X)))
    X <- dataFrameAug(X, sampleSize)
    xSize <- dim(X)
    i = 1
    while (i <= xSize[2]) {
      X[i] <- runif(sampleSize, min = lowerLimits[i],
                    max = upperLimits[i])
      i = i + 1
    }
    gsaObject = list(X = X)
    gsaObject$ksTestPerf <- saParms$ksTestPerf
    gsaObject$ksTestThreshold <- saParms$ksTestThreshold
    gsaObject$ksTestSigmaLevel <- saParms$ksTestSigmaLevel
  } else {
    stop("Please enter a valid method")
  }
  return(gsaObject)
}

# Helper Functions

par_extract <- function(paramRange) {
  idx_seq <- 1L:ncol(paramRange)
  paramRange <- paramRange[idx_seq[as.vector(paramRange[1,] != paramRange[2,])]]
  return(paramRange)
}


dataFrameAug <- function (dataFrame, repNumb) {
  dim_x <- dim(dataFrame)
  i = 1
  dataFrameAugment <- dataFrame
  i = 1
  while (i < repNumb) {
    dataFrameAugment <- rbind(dataFrameAugment, dataFrame,
                              make.row.names = FALSE)
    i = i + 1
  }
  dataFrameAugment
}


# list_to_vec <- function (input_file, lines_to_skip, var_method) {
#   list_of_vars <- read.table(input_file, skip = lines_to_skip,
#                              colClasses = var_method, nrows = 1)
#   vec_of_vars = NULL
#   i = 1
#   while (i <= length(list_of_vars)) {
#     vec_of_vars[i] = list_of_vars[1, i]
#     i = i + 1
#   }
#   return(vec_of_vars)
# }
# 
# 
# 

