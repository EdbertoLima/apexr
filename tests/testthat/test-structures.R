test_that("all bundled structure definitions load", {
  keys <- apex_structures()
  expect_gte(length(keys), 17)
  for (k in keys) {
    tbl <- load_structure(k)
    expect_s3_class(tbl, "data.frame")
    expect_true(all(c("Parameter", "Line") %in% names(tbl)), info = k)
  }
})

test_that("a path to a bundled name resolves to the bundled definition", {
  expect_identical(load_structure("some/dir/file_str_SOIL.R"),
                   load_structure("file_str_SOIL.R"))
})

test_that("custom definition files are supported", {
  f <- tempfile(fileext = ".R")
  writeLines("str_apexfile <- function() tibble::tibble(Parameter = 'X', Line = 1L)", f)
  expect_equal(load_structure(f)$Parameter, "X")
  expect_false(exists("str_apexfile", envir = globalenv()))
})

test_that("unknown structures fail clearly", {
  expect_error(load_structure("file_str_NOPE.R"), "Unknown structure")
})
