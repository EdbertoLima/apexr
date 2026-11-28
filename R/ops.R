# ---- from utils_ops.R -------------------------------------------------

# Paste operators previously provided by the GitHub package 'pasta'
# (chrisschuerz/pasta). Defined locally so the project only needs CRAN.
`%&%`  <- function(a, b) paste0(a, b)
`%&&%` <- function(a, b) paste(a, b)
`%.%`  <- function(a, b) paste(a, b, sep = ".")
`%_%`  <- function(a, b) paste(a, b, sep = "_")
`%//%` <- function(a, b) paste(a, b, sep = "/")
